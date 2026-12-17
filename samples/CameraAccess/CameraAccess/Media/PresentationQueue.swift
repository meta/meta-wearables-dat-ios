/*
 * Copyright (c) Meta Platforms, Inc. and affiliates.
 * All rights reserved.
 *
 * This source code is licensed under the license found in the
 * LICENSE file in the root directory of this source tree.
 */

import CoreMedia
import Darwin
import MWDATCamera
import UIKit

// MARK: - PresentationQueue

/// Holds decoded preview frames and presents each at `pts + floor + delayMs`, where the floor is
/// the best-case arrival latency seen recently (``ArrivalFloor``).
///
/// Frames reach the phone with uneven delay, so showing each one as soon as it decodes turns that
/// jitter into visible stutter.
@MainActor
final class PresentationQueue {
  private struct Frame {
    let image: UIImage
    let presentationTimeUs: Int64
  }

  /// Delay beyond the best-case arrival. A little above the worst arrival the link produces, so
  /// late frames are rare.
  private static let delayMs: Int64 = 100
  // Half a second at 30 fps.
  private static let maxQueueSize = 15
  // A frame this far from the floor means the timestamps jumped, not that the link slowed.
  private static let maxDriftMs: Int64 = 2000

  /// Milliseconds on the monotonic clock frames are timed against. Read arrival times from this.
  nonisolated static func nowMs() -> Int64 {
    Int64(clock_gettime_nsec_np(CLOCK_UPTIME_RAW) / 1_000_000)
  }

  private let onFrameReady: (UIImage) -> Void
  private let clock: () -> Int64
  private var frames: [Frame] = []
  private var arrivalFloor = ArrivalFloor()
  private var stopped = false
  private var timer: Task<Void, Never>?

  /// - Parameters:
  ///   - onFrameReady: Called with each frame to display, at its slot.
  ///   - clock: Milliseconds on the clock arrivals are timed against (injectable for testing).
  init(
    onFrameReady: @escaping (UIImage) -> Void,
    clock: @escaping () -> Int64 = PresentationQueue.nowMs
  ) {
    self.onFrameReady = onFrameReady
    self.clock = clock
  }

  /// Queues a frame that arrived at `arrivedAtMs` on ``nowMs()``.
  func enqueue(_ image: UIImage, presentationTimeUs: Int64, arrivedAtMs: Int64) {
    guard !stopped else { return }
    let latencyMs = arrivedAtMs - presentationTimeUs / 1000
    if let floorMs = arrivalFloor.latencyMs, abs(latencyMs - floorMs) > Self.maxDriftMs {
      arrivalFloor.reset()
      // Their slots were on the old timeline. After a backward jump they would sort behind every
      // new frame with slots as far off as the jump, never shown and holding queue space.
      frames.removeAll()
    }
    arrivalFloor.add(latencyMs: latencyMs, atMs: arrivedAtMs)
    let frame = Frame(image: image, presentationTimeUs: presentationTimeUs)
    let index = frames.firstIndex { $0.presentationTimeUs > presentationTimeUs } ?? frames.endIndex
    frames.insert(frame, at: index)
    if frames.count > Self.maxQueueSize {
      frames.removeFirst()
    }
    schedule()
  }

  /// Stops presenting and drops every frame still waiting.
  func stop() {
    stopped = true
    timer?.cancel()
    timer = nil
    frames.removeAll()
  }

  /// Presents the newest frame whose slot has come and skips the older due ones.
  ///
  /// - Returns: milliseconds until the next waiting frame is due, or nil if none is waiting.
  private func presentDue() -> Int64? {
    guard !stopped, let floorMs = arrivalFloor.latencyMs else { return nil }
    let now = clock()
    func slotMs(_ frame: Frame) -> Int64 { frame.presentationTimeUs / 1000 + floorMs + Self.delayMs }

    var due: Frame?
    while let head = frames.first, slotMs(head) <= now {
      due = frames.removeFirst()
    }
    if let due {
      onFrameReady(due.image)
    }
    return frames.first.map { max(slotMs($0) - now, 0) }
  }

  // Replaces the pending wait with one that presents whatever is due now, then sleeps until the
  // next slot.
  private func schedule() {
    timer?.cancel()
    timer = Task { @MainActor [weak self] in
      while !Task.isCancelled {
        guard let waitMs = self?.presentDue() else { return }
        try? await Task.sleep(nanoseconds: UInt64(waitMs) * NSEC_PER_MSEC)
      }
    }
  }
}

// MARK: - ArrivalFloor

/// Running estimate of the best-case wire-to-here latency, which is what maps a device timestamp
/// onto this phone's clock.
///
/// The minimum rather than the mean: the floor is the frame that waited for nothing, so it is the
/// only arrival that measures the clock offset instead of the clock offset plus a queue. Applied
/// through a slew limit so it tracks the clocks drifting apart without passing its own steps on to
/// the presentation schedule.
private struct ArrivalFloor {
  /// How far back the floor is measured. Long enough to have seen a best-case arrival, short
  /// enough to follow the clocks apart.
  private static let windowMs: Int64 = 10_000
  /// Largest upward correction to the applied floor per sample. A floor that jumps injects that
  /// jump into every slot after it, which is the jitter pacing exists to remove.
  private static let slewMs: Int64 = 1

  private var samples: [(atMs: Int64, latencyMs: Int64)] = []
  private(set) var latencyMs: Int64?

  mutating func add(latencyMs latency: Int64, atMs: Int64) {
    samples.append((atMs, latency))
    samples.removeAll { $0.atMs < atMs - Self.windowMs }
    let measured = samples.map(\.latencyMs).min() ?? latency
    // Asymmetric on purpose. A lower arrival proves the floor is at least that low, so it is taken
    // at once; a rising floor only means the old minimum aged out, which is soft evidence and gets
    // slewed.
    if let current = latencyMs, measured > current {
      latencyMs = current + min(Self.slewMs, measured - current)
    } else {
      latencyMs = measured
    }
  }

  mutating func reset() {
    samples.removeAll()
    latencyMs = nil
  }
}

extension VideoFrame {
  /// The capture timestamp in microseconds, which the presentation slot is derived from.
  var presentationTimeUs: Int64 {
    CMTimeConvertScale(sampleBuffer.presentationTimeStamp, timescale: 1_000_000, method: .roundHalfAwayFromZero).value
  }
}

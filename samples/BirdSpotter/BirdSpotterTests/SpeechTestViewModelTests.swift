/*
 * Copyright (c) Meta Platforms, Inc. and affiliates.
 * All rights reserved.
 *
 * This source code is licensed under the license found in the
 * LICENSE file in the root directory of this source tree.
 */

@testable import BirdSpotter
import Foundation
import Testing

/// The ASR test screen's one piece of policy: **what an arriving transcript does to what is on
/// screen**.
///
/// The recogniser delivers the same utterance several times as it develops and once when it is
/// over, so a screen that treated every arrival alike would print a sentence a word at a time down
/// the page — and one that kept only finals would show nothing at all while somebody was speaking,
/// which is the reading this screen exists to give.
///
/// Scenario names are fixed by the testing-parity rule.
@Suite("SpeechTestViewModel")
struct SpeechTestViewModelTests {

  @Test func aPartialReplacesTheUtteranceInProgress() {
    // The sentence developing. Three arrivals, one line — anything else is a page of
    // prefixes.
    let state = SpeechTestUiState()
      .hearing(Transcription(text: "its", isFinal: false))
      .hearing(Transcription(text: "its green", isFinal: false))
      .hearing(Transcription(text: "its green with", isFinal: false))

    #expect(state.partial == "its green with")
    #expect(state.heard.isEmpty)
  }

  @Test func aFinalClosesTheUtteranceAndJoinsTheList() {
    // The commit. The line in progress has to go with it, or the screen shows the same
    // sentence twice — once italic and once not.
    let state = SpeechTestUiState()
      .hearing(Transcription(text: "its green with a yellow", isFinal: false))
      .hearing(Transcription(text: "It's green with a yellow belly", isFinal: true))

    #expect(state.partial == nil)
    #expect(state.heard.map(\.text) == ["It's green with a yellow belly"])
  }

  @Test func theNewestUtteranceIsFirst() {
    // A diagnostic is read from the top: the thing just said is the thing being checked.
    let state = SpeechTestUiState()
      .hearing(Transcription(text: "first", isFinal: true))
      .hearing(Transcription(text: "second", isFinal: true))

    #expect(state.heard.map(\.text) == ["second", "first"])
  }

  @Test func theListStopsGrowingAtItsLimit() {
    // A test left running is a test nobody is watching, and an unbounded list is the one way
    // a diagnostic screen can itself become the fault.
    let state = (1...80).reduce(into: SpeechTestUiState()) { state, index in
      state = state.hearing(Transcription(text: "utterance \(index)", isFinal: true))
    }

    #expect(state.heard.count == 50)
    #expect(state.heard.first?.text == "utterance 80")
    #expect(state.heard.last?.text == "utterance 31")
  }

  @Test func aConfidenceTheRecogniserWithheldStaysWithheld() {
    // Carried rather than defaulted. A number the glasses would not give must not turn into a
    // number on screen, which is the whole reason the field is optional.
    let state = SpeechTestUiState()
      .hearing(Transcription(text: "what bird is that", isFinal: true, confidence: nil))

    #expect(state.heard.first?.confidence == nil)
  }

  // MARK: - The microphone grant

  @MainActor
  @Test func startingWithoutTheMicrophoneGrantSaysSoAndOpensNoSession() async {
    // Without it the glasses refuse the recogniser as `unavailable`, which reads as a pair
    // that cannot transcribe at all. The grant is the answer, and it is known before asking.
    let glasses = FakeSpeechTestGlasses(microphone: .denied)
    let model = SpeechTestViewModel(glassesSession: glasses, glassesSpeech: FakeSpeechTestSpeech())

    model.start()
    await Self.settle(until: model.uiState.failure != nil)

    #expect(model.uiState.failure == SpeechTestUiState.microphoneDeniedMessage)
    #expect(model.uiState.isMicrophoneDenied)
    #expect(!model.uiState.isRunning)
    #expect(glasses.sessionsOpened == 0)
  }

  @MainActor
  @Test func startingWithTheMicrophoneGrantOpensTheSession() async {
    let glasses = FakeSpeechTestGlasses(microphone: .granted)
    let model = SpeechTestViewModel(glassesSession: glasses, glassesSpeech: FakeSpeechTestSpeech())

    model.start()
    await Self.settle(until: glasses.sessionsOpened > 0)
    model.stop()

    #expect(glasses.sessionsOpened == 1)
    #expect(model.uiState.failure == nil)
    #expect(!model.uiState.isMicrophoneDenied)
  }

  @MainActor
  @Test func aGrantThatCouldNotBeReadYetGoesAheadWithTheSession() async {
    // `unknown` is no link to ask over, not a refusal — the session says what is wrong itself.
    let glasses = FakeSpeechTestGlasses(microphone: .unknown)
    let model = SpeechTestViewModel(glassesSession: glasses, glassesSpeech: FakeSpeechTestSpeech())

    model.start()
    await Self.settle(until: glasses.sessionsOpened > 0)
    model.stop()

    #expect(glasses.sessionsOpened == 1)
    #expect(!model.uiState.isMicrophoneDenied)
  }

  @MainActor
  @Test func anUnavailableRecogniserWithoutTheGrantIsPutDownToTheGrant() async {
    // Read `unknown` before the link was up, refused once the glasses were asked.
    let glasses = FakeSpeechTestGlasses(microphone: .unknown, thenMicrophone: .denied)
    let speech = FakeSpeechTestSpeech(states: [.starting, .unavailable])
    let model = SpeechTestViewModel(glassesSession: glasses, glassesSpeech: speech)

    model.start()
    await Self.settle(until: model.uiState.isMicrophoneDenied)
    model.stop()

    #expect(model.uiState.speechState == .unavailable)
    #expect(model.uiState.failure == SpeechTestUiState.microphoneDeniedMessage)
  }

  @MainActor
  @Test func anUnavailableRecogniserWithTheGrantIsLeftToTheHardware() async {
    let glasses = FakeSpeechTestGlasses(microphone: .granted)
    let speech = FakeSpeechTestSpeech(states: [.starting, .unavailable])
    let model = SpeechTestViewModel(glassesSession: glasses, glassesSpeech: speech)

    model.start()
    await Self.settle(until: model.uiState.speechState == .unavailable && glasses.reads >= 2)
    model.stop()

    #expect(!model.uiState.isMicrophoneDenied)
    #expect(model.uiState.failure == nil)
  }

  /// Bounded, so a condition that never arrives fails the expectation rather than hanging.
  @MainActor
  private static func settle(until condition: @autoclosure () -> Bool) async {
    for _ in 0..<200 where !condition() {
      try? await Task.sleep(for: .milliseconds(5))
    }
  }
}

/// Glasses whose microphone grant reads as scripted — `microphone` first, `thenMicrophone` on
/// every read after — and whose session opens and holds until the collector hangs up.
private final class FakeSpeechTestGlasses: GlassesSessionRepository, @unchecked Sendable {
  private let lock = NSLock()
  private let first: GlassesAccess
  private let then: GlassesAccess
  private var _reads = 0
  private var _sessionsOpened = 0

  var reads: Int { lock.withLock { _reads } }
  var sessionsOpened: Int { lock.withLock { _sessionsOpened } }

  init(microphone: GlassesAccess, thenMicrophone: GlassesAccess? = nil) {
    first = microphone
    then = thenMicrophone ?? microphone
  }

  func registrationStateStream() -> AsyncStream<GlassesRegistrationState> {
    AsyncStream { $0.yield(.registered) }
  }

  func deviceInfoStream() -> AsyncStream<GlassesDeviceInfo?> {
    AsyncStream(GlassesDeviceInfo?.self) { $0.finish() }
  }

  func sessionStream() -> AsyncThrowingStream<GlassesSessionState, Error> {
    lock.withLock { _sessionsOpened += 1 }
    return AsyncThrowingStream { $0.yield(.started) }
  }

  func access(_ permission: GlassesPermission) async -> GlassesAccess {
    lock.withLock {
      defer { _reads += 1 }
      return _reads == 0 ? first : then
    }
  }

  func openFirmwareUpdate() async throws {}
  func openDATGlassesAppUpdate() async throws {}
}

/// A recogniser that reports `states` and then holds, and hears nothing.
private struct FakeSpeechTestSpeech: GlassesSpeechRepository {
  var states: [GlassesSpeechState] = [.idle]

  func transcriptionStream() -> AsyncStream<Transcription> {
    AsyncStream { _ in }
  }

  func speechStateStream() -> AsyncStream<GlassesSpeechState> {
    AsyncStream { continuation in
      for state in states { continuation.yield(state) }
    }
  }
}

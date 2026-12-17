/*
 * Copyright (c) Meta Platforms, Inc. and affiliates.
 * All rights reserved.
 *
 * This source code is licensed under the license found in the
 * LICENSE file in the root directory of this source tree.
 */

//
// WiFiAwarePairingViewModel.swift
//
// Observes WiFi Aware pairing updates from the DAT SDK. When the connection needs WiFi Aware, the
// SDK emits a handle carrying the pairing code; this view model surfaces it so the UI can present
// the code and let the user confirm or cancel.
//

import MWDATCore
import Observation

/// A WiFi Aware pairing that is waiting for the user to confirm the code shown on the glasses.
struct PendingWiFiAwarePairing: Identifiable {
  let handle: WiFiAwarePairingHandle
  var id: DeviceIdentifier { handle.deviceIdentifier }
}

@Observable
@MainActor
final class WiFiAwarePairingViewModel {
  /// The pairing awaiting confirmation, or `nil` when there is nothing to present. Presenting the
  /// pairing sheet is driven entirely off this: the SDK sets it when pairing starts and the SDK's
  /// terminal event clears it, so the UI never dismisses the sheet on its own.
  var pendingPairing: PendingWiFiAwarePairing?

  @ObservationIgnored private let pairingUpdates: AnyAsyncSequence<WiFiAwarePairingState>

  init(pairingUpdates: AnyAsyncSequence<WiFiAwarePairingState>) {
    self.pairingUpdates = pairingUpdates
  }

  func observePairingUpdates() async {
    for await state in pairingUpdates {
      switch state {
      case let .awaitingConfirmation(handle):
        pendingPairing = PendingWiFiAwarePairing(handle: handle)
      case .finished:
        pendingPairing = nil
      @unknown default:
        break
      }
    }
  }
}

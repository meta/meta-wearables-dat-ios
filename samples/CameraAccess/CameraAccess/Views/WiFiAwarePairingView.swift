/*
 * Copyright (c) Meta Platforms, Inc. and affiliates.
 * All rights reserved.
 *
 * This source code is licensed under the license found in the
 * LICENSE file in the root directory of this source tree.
 */

//
// WiFiAwarePairingView.swift
//
// Sheet that presents a WiFi Aware pairing code and lets the user confirm or cancel. After the user
// taps Continue the sheet shows progress and stays up; the SDK drives dismissal by ending the
// pairing (see WiFiAwarePairingViewModel).
//

import MWDATCore
import SwiftUI

struct WiFiAwarePairingView: View {
  let handle: WiFiAwarePairingHandle

  @State private var isPairing = false

  var body: some View {
    VStack(spacing: 24) {
      Spacer()
        .frame(height: 16)

      Text("Set up Wi\u{2011}Fi Aware")
        .font(.system(size: 18, weight: .semibold))
        .multilineTextAlignment(.center)

      Text("Connect to your glasses over Wi\u{2011}Fi. This is a quick, one-time setup.")
        .font(.system(size: 15))
        .foregroundStyle(.secondary)
        .multilineTextAlignment(.center)
        .padding(.horizontal, 24)

      pairingCodeCard

      Spacer()

      if isPairing {
        pairingProgress
      } else {
        actionButtons
      }
    }
    .padding(.vertical, 24)
  }

  private var pairingCodeCard: some View {
    VStack(spacing: 8) {
      Text("Enter this code when asked:")
        .font(.system(size: 14))
        .foregroundStyle(.secondary)
      Text(handle.pairingCode)
        .font(.system(size: 44, weight: .bold, design: .rounded))
        .padding(.top, 4)
        .accessibilityIdentifier("wifi_aware_pairing_code")
    }
    .padding(20)
    .frame(maxWidth: .infinity)
    .background(Color(uiColor: .secondarySystemBackground))
    .clipShape(RoundedRectangle(cornerRadius: 20))
    .padding(.horizontal, 24)
  }

  private var pairingProgress: some View {
    VStack(spacing: 12) {
      ProgressView()
      Text("Pairing\u{2026}")
        .font(.system(size: 15))
        .foregroundStyle(.secondary)
    }
    .padding(.bottom, 8)
  }

  private var actionButtons: some View {
    VStack(spacing: 12) {
      CustomButton(title: "Continue", style: .primary, isDisabled: false) {
        isPairing = true
        handle.confirm()
      }
      .accessibilityIdentifier("wifi_aware_pairing_continue")

      CustomButton(title: "Cancel", style: .destructive, isDisabled: false) {
        handle.cancel()
      }
      .accessibilityIdentifier("wifi_aware_pairing_cancel")
    }
    .padding(.horizontal, 24)
    .padding(.bottom, 8)
  }
}

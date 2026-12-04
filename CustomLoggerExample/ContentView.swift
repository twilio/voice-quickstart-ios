// ContentView.swift
// Twilio Voice Custom Logger Example
//
// Copyright © Twilio, Inc. All rights reserved.

import SwiftUI

struct ContentView: View {
    @EnvironmentObject var callManager: CallManager
    // Kept here, not in DialerView, so the entered identity survives the dialer being replaced by the call screen.
    @State private var dialedNumber = ""

    var body: some View {
        Group {
            if callManager.incomingCaller != nil && callManager.callState == .idle {
                IncomingCallView()
            } else if callManager.callState == .idle {
                DialerView(dialedNumber: $dialedNumber)
            } else {
                InCallView()
            }
        }
        .animation(.easeInOut, value: callManager.callState == .idle)
        .animation(.easeInOut, value: callManager.incomingCaller)
    }
}

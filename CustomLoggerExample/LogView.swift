// LogView.swift
// Twilio Voice Custom Logger Example
//
// Copyright © Twilio, Inc. All rights reserved.

import SwiftUI

/// Shows the end of the log file and lets you set the websocket log server.
struct LogView: View {
    @ObservedObject private var logManager = LogManager.shared
    @State private var logText = ""
    @State private var serverUrl = LogManager.shared.serverUrl
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationView {
            VStack(alignment: .leading, spacing: 8) {
                Text("Log file: \(logManager.fileWriter.fileURL.path)")
                    .font(.caption2)
                    .foregroundColor(.secondary)
                    .textSelection(.enabled)

                HStack {
                    TextField("wss://… log server (optional)", text: $serverUrl)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                        .keyboardType(.URL)
                        .textFieldStyle(.roundedBorder)
                    Button("Apply") { logManager.setServerUrl(serverUrl) }
                }

                ScrollView {
                    Text(logText.isEmpty ? "No log output yet." : logText)
                        .font(.system(size: 10, design: .monospaced))
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .textSelection(.enabled)
                }
            }
            .padding()
            .navigationTitle("SDK Log")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItemGroup(placement: .navigationBarLeading) {
                    Button("Refresh") { refresh() }
                    Button("Clear", role: .destructive) { clear() }
                }
                ToolbarItem(placement: .navigationBarTrailing) { Button("Done") { dismiss() } }
            }
            .onAppear(perform: refresh)
        }
    }

    private func clear() {
        logManager.fileWriter.clear { refresh() }
    }

    private func refresh() {
        logManager.fileWriter.tail { logText = $0 }
    }
}

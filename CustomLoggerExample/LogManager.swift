// LogManager.swift
// Twilio Voice Custom Logger Example
//
// Copyright © Twilio, Inc. All rights reserved.

import Combine
import Foundation
import TwilioVoice

/// Sets the SDK log levels and installs `CustomLogger`.
/// Call `install()` once at launch, before anything else uses the SDK.
final class LogManager: ObservableObject {

    static let shared = LogManager()
    private static let serverUrlKey = "logServerUrl"

    let fileWriter = FileLogWriter()
    @Published private(set) var serverUrl: String
    private var webSocketWriter: WebSocketLogWriter?

    private init() {
        serverUrl = UserDefaults.standard.string(forKey: Self.serverUrlKey) ?? ""
    }

    func install() {
        TwilioVoiceSDK.logLevel = .debug
        TwilioVoiceSDK.setLogLevel(.all, module: .core)
        TwilioVoiceSDK.setLogLevel(.all, module: .platform)
        TwilioVoiceSDK.setLogLevel(.all, module: .signaling)
        TwilioVoiceSDK.setLogLevel(.all, module: .webRTC)
        applyLogger()
    }

    /// Sets the websocket log server (`wss://...`). An empty string stops streaming.
    func setServerUrl(_ value: String) {
        let trimmed = value.trimmingCharacters(in: .whitespacesAndNewlines)
        UserDefaults.standard.set(trimmed, forKey: Self.serverUrlKey)
        serverUrl = trimmed
        applyLogger()
    }

    private func applyLogger() {
        webSocketWriter?.stop()
        webSocketWriter = nil
        var writers: [LogWriter] = [fileWriter]
        if let url = URL(string: serverUrl), ["ws", "wss"].contains(url.scheme?.lowercased()), url.host != nil {
            let writer = WebSocketLogWriter(url: url)
            webSocketWriter = writer
            writers.append(writer)
        } else if !serverUrl.isEmpty {
            NSLog("LogManager: ignoring invalid log server URL, expected wss://host: %@", serverUrl)
        }
        TwilioVoiceSDK.logger = CustomLogger(writers: writers)
    }
}

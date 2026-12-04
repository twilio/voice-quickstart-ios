// CustomLogger.swift
// Twilio Voice Custom Logger Example
//
// Copyright © Twilio, Inc. All rights reserved.

import Foundation
import TwilioVoice

/// Receives every message the Voice SDK logs. It writes each one to NSLog and to each `LogWriter`
/// it is given (for example a file or a websocket).
///
/// Install it with `TwilioVoiceSDK.logger`. The SDK's log level still decides which messages reach it:
/// see `TwilioVoiceSDK.logLevel` and `TwilioVoiceSDK.setLogLevel(_:module:)`.
///
/// `log(params:)` is invoked very frequently, so it only formats the line and hands it off;
/// the writers do their I/O on their own queues.
final class CustomLogger: NSObject, TwilioVoice.Logger {

    private let writers: [LogWriter]

    init(writers: [LogWriter]) {
        self.writers = writers
        super.init()
    }

    func log(params: LogParameters) {
        guard params.logLevel != .off else { return }

        var prefix = "[\(Self.moduleName(params.logModule))] "
        if !params.thread.isEmpty {
            prefix += "(thread \(params.thread)) "
        }
        if let file = params.fileName, !file.isEmpty {
            // Remove the path before the filename
            prefix += (file as NSString).lastPathComponent + " "
            if let line = params.lineNumber?.intValue, line > 0 {
                prefix += "(line \(line)) "
            }
        }
        if let function = params.functionName, !function.isEmpty {
            prefix += function + ": "
        }

        let tag = (params.tag?.isEmpty ?? true) ? "Twilio" : "Twilio:\(params.tag!)"
        // WebRTC messages end with a newline, which would leave a blank line after each entry.
        var body = params.message
        while body.last?.isNewline == true { body.removeLast() }
        let message = prefix + body
        NSLog("%@ %@", tag, message)

        guard !writers.isEmpty else { return }
        let level = Self.levelName(params.logLevel).padding(toLength: 7, withPad: " ", startingAt: 0)
        let line = "\(params.timeStamp ?? Self.timestamp()) \(level) \(tag) \(message)"
        writers.forEach { $0.write(line) }
    }

    /// Used only when the SDK does not provide a timestamp (it normally does, in `yy-MM-dd HH:mm:ss.SSS`).
    private static let formatter: DateFormatter = {
        let f = DateFormatter()
        f.locale = Locale(identifier: "en_US_POSIX")
        f.dateFormat = "yyyy-MM-dd HH:mm:ss.SSS"
        return f
    }()

    private static func timestamp() -> String {
        formatter.string(from: Date())
    }

    private static func levelName(_ level: TwilioVoiceSDK.LogLevel) -> String {
        switch level {
        case .off: return "OFF"
        case .fatal: return "FATAL"
        case .error: return "ERROR"
        case .warning: return "WARN"
        case .info: return "INFO"
        case .debug: return "DEBUG"
        case .trace: return "TRACE"
        case .all: return "ALL"
        @unknown default: return "UNKNOWN"
        }
    }

    private static func moduleName(_ module: TwilioVoiceSDK.LogModule) -> String {
        switch module {
        case .core: return "Core"
        case .platform: return "Platform"
        case .signaling: return "Signaling"
        case .webRTC: return "WebRTC"
        @unknown default: return ""
        }
    }
}

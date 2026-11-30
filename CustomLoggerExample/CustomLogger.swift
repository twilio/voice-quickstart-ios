// CustomLogger.swift
// Twilio Voice Custom Logger Example
//
// Copyright © Twilio, Inc. All rights reserved.

import Foundation
import TwilioVoice

/// Receives every message the Voice SDK logs, formats it as
/// `timestamp LEVEL [module] tag message` and hands the line to each `LogWriter`.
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
        let line = Self.format(params)
        NSLog("%@", line)
        writers.forEach { $0.write(line) }
    }

    private static func format(_ params: LogParameters) -> String {
        var parts = [params.timeStamp ?? timestamp(), levelName(params.logLevel), "[\(moduleName(params.logModule))]"]
        if let tag = params.tag, !tag.isEmpty { parts.append(tag) }
        parts.append(params.message)
        return parts.joined(separator: " ")
    }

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
        case .core: return "CORE"
        case .platform: return "PLATFORM"
        case .signaling: return "SIGNALING"
        case .webRTC: return "WEBRTC"
        @unknown default: return "UNKNOWN"
        }
    }
}

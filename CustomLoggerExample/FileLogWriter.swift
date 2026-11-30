// FileLogWriter.swift
// Twilio Voice Custom Logger Example
//
// Copyright © Twilio, Inc. All rights reserved.

import Foundation

/// Appends log lines to `twilio-voice.log` on a background queue so logging never blocks the caller.
/// When the file reaches `maxBytes` it is renamed to `twilio-voice.log.1` (replacing any previous one)
/// and a new file is started, so the logs use at most about twice `maxBytes`.
final class FileLogWriter: LogWriter {

    let fileURL: URL
    private let rotatedURL: URL
    private let maxBytes: UInt64
    private let queue = DispatchQueue(label: "com.twilio.customlogger.file")
    private var handle: FileHandle?
    private var size: UInt64 = 0

    init(maxBytes: UInt64 = 5 * 1024 * 1024) {
        let dir = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("logs", isDirectory: true)
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        fileURL = dir.appendingPathComponent("twilio-voice.log")
        rotatedURL = dir.appendingPathComponent("twilio-voice.log.1")
        self.maxBytes = maxBytes
        queue.async { self.openFile() }
    }

    func write(_ line: String) {
        queue.async {
            guard let data = (line + "\n").data(using: .utf8) else { return }
            if self.handle == nil { self.openFile() }
            if self.size + UInt64(data.count) > self.maxBytes { self.rotate() }
            self.handle?.write(data)
            self.size += UInt64(data.count)
        }
    }

    /// Returns the last `maxLines` lines of the log file.
    func tail(maxLines: Int = 200, completion: @escaping (String) -> Void) {
        queue.async {
            let text = (try? String(contentsOf: self.fileURL, encoding: .utf8)) ?? ""
            let lines = text.split(separator: "\n", omittingEmptySubsequences: true).suffix(maxLines)
            let result = lines.joined(separator: "\n")
            DispatchQueue.main.async { completion(result) }
        }
    }

    private func openFile() {
        if !FileManager.default.fileExists(atPath: fileURL.path) {
            FileManager.default.createFile(atPath: fileURL.path, contents: nil)
        }
        handle = try? FileHandle(forWritingTo: fileURL)
        size = handle?.seekToEndOfFile() ?? 0
    }

    private func rotate() {
        try? handle?.close()
        handle = nil
        try? FileManager.default.removeItem(at: rotatedURL)
        try? FileManager.default.moveItem(at: fileURL, to: rotatedURL)
        openFile()
    }
}

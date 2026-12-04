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
        var dir = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("logs", isDirectory: true)
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        // The logs can contain access tokens, so keep them out of iCloud and Finder backups.
        var values = URLResourceValues()
        values.isExcludedFromBackup = true
        try? dir.setResourceValues(values)
        fileURL = dir.appendingPathComponent("twilio-voice.log")
        rotatedURL = dir.appendingPathComponent("twilio-voice.log.1")
        self.maxBytes = maxBytes
    }

    func write(_ line: String) {
        queue.async {
            do {
                try self.append(Data((line + "\n").utf8))
            } catch {
                // NSLog only: logging this failure through the SDK logger would recurse.
                NSLog("FileLogWriter: unable to write to %@: %@", self.fileURL.path, "\(error)")
                self.closeHandle()
            }
        }
    }

    /// Returns the last `maxLines` lines of the log file.
    func tail(maxLines: Int = 300, completion: @escaping (String) -> Void) {
        queue.async {
            let text = (try? String(contentsOf: self.fileURL, encoding: .utf8)) ?? ""
            let lines = text.split(separator: "\n", omittingEmptySubsequences: true).suffix(maxLines)
            let result = lines.joined(separator: "\n")
            DispatchQueue.main.async { completion(result) }
        }
    }

    /// Deletes the log file and the rotated one. Logging continues into a new, empty file.
    func clear(completion: @escaping () -> Void) {
        queue.async {
            self.closeHandle()
            for url in [self.fileURL, self.rotatedURL] {
                try? FileManager.default.removeItem(at: url)
            }
            self.size = 0
            DispatchQueue.main.async { completion() }
        }
    }

    private func append(_ data: Data) throws {
        if handle == nil {
            try openFile()
        }
        if size >= maxBytes {
            try rotate()
        }
        // The throwing API: the older `write(_:)` raises an Objective-C exception on failure
        // (for example when the disk is full), which would crash the app.
        try handle?.write(contentsOf: data)
        size += UInt64(data.count)
    }

    private func openFile() throws {
        if !FileManager.default.fileExists(atPath: fileURL.path) {
            FileManager.default.createFile(atPath: fileURL.path, contents: nil)
        }
        let handle = try FileHandle(forWritingTo: fileURL)
        size = try handle.seekToEnd()
        self.handle = handle
    }

    private func rotate() throws {
        closeHandle()
        if FileManager.default.fileExists(atPath: rotatedURL.path) {
            try FileManager.default.removeItem(at: rotatedURL)
        }
        try FileManager.default.moveItem(at: fileURL, to: rotatedURL)
        try openFile()
    }

    private func closeHandle() {
        try? handle?.close()
        handle = nil
    }
}

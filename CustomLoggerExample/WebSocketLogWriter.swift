// WebSocketLogWriter.swift
// Twilio Voice Custom Logger Example
//
// Copyright © Twilio, Inc. All rights reserved.

import Foundation

/// Streams each log line as a text message over a websocket (`URLSessionWebSocketTask`).
/// Lines logged before the connection opens are buffered (up to `maxBuffered`) and sent once it does.
/// The writer reconnects every `reconnectDelay` seconds if the connection drops.
final class WebSocketLogWriter: LogWriter {

    private let url: URL
    private let maxBuffered = 1000
    private let reconnectDelay: TimeInterval = 3
    private let queue = DispatchQueue(label: "com.twilio.customlogger.websocket")
    private let session = URLSession(configuration: .default)
    private var task: URLSessionWebSocketTask?
    private var buffer: [String] = []
    private var isOpen = false
    private var isStopped = false

    init(url: URL) {
        self.url = url
        queue.async { self.connect() }
    }

    func write(_ line: String) {
        queue.async {
            guard !self.isStopped else { return }
            if self.isOpen {
                self.send(line)
            } else {
                self.enqueue(line)
            }
        }
    }

    func stop() {
        queue.async {
            self.isStopped = true
            self.isOpen = false
            self.task?.cancel(with: .goingAway, reason: nil)
            self.task = nil
            self.buffer.removeAll()
            self.session.invalidateAndCancel()
        }
    }

    private func connect() {
        guard !isStopped else { return }
        let task = session.webSocketTask(with: url)
        self.task = task
        task.resume()
        // A ping succeeds only once the handshake is complete, which tells us the socket is open.
        task.sendPing { [weak self, weak task] error in
            guard let self, let task else { return }
            self.queue.async {
                guard self.task === task else { return }
                if error == nil {
                    self.isOpen = true
                    let pending = self.buffer
                    self.buffer.removeAll()
                    pending.forEach { self.send($0) }
                    self.listen(task)
                } else {
                    NSLog("WebSocketLogWriter: unable to connect to %@: %@", self.url.absoluteString, "\(error!)")
                    self.reconnect()
                }
            }
        }
    }

    /// Reading is required for URLSession to notice a closed connection.
    private func listen(_ task: URLSessionWebSocketTask) {
        task.receive { [weak self, weak task] result in
            guard let self, let task else { return }
            self.queue.async {
                guard self.task === task else { return }
                switch result {
                case .success: self.listen(task)
                case .failure: self.reconnect()
                }
            }
        }
    }

    private func send(_ line: String) {
        guard let task else {
            enqueue(line)
            return
        }
        task.send(.string(line)) { [weak self, weak task] error in
            guard error != nil, let self else { return }
            self.queue.async {
                guard !self.isStopped else { return }
                // Retry the line on the next connection. It goes behind lines logged since, so the
                // server can receive it out of order, and lines iOS had already accepted when the
                // connection dropped are lost. The stream is best effort; the log file is complete.
                self.enqueue(line)
                // An error from a task that has already been replaced must not tear down the new one.
                guard let task, self.task === task else { return }
                self.reconnect()
            }
        }
    }

    private func enqueue(_ line: String) {
        buffer.append(line)
        if buffer.count > maxBuffered {
            buffer.removeFirst(buffer.count - maxBuffered)
        }
    }

    private func reconnect() {
        guard task != nil, !isStopped else { return }
        isOpen = false
        task?.cancel(with: .goingAway, reason: nil)
        task = nil
        queue.asyncAfter(deadline: .now() + reconnectDelay) { self.connect() }
    }
}

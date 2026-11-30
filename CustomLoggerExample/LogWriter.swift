// LogWriter.swift
// Twilio Voice Custom Logger Example
//
// Copyright © Twilio, Inc. All rights reserved.

import Foundation

/// A destination for formatted log lines. Adding a destination is one line in `CustomLogger`'s initializer call.
protocol LogWriter: AnyObject {
    func write(_ line: String)
}

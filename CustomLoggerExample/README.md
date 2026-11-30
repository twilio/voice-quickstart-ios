# Twilio Voice Custom Logger Example

Demonstrates how to install a custom `TwilioVoice.Logger` with `TwilioVoiceSDK.logger` that writes the Voice SDK's log messages to a file and, optionally, streams them to a websocket server.

The app is the [SwiftUI quickstart](../SwiftUIVoiceQuickstart) plus the logging code below.

| File | Role |
| --- | --- |
| `LogManager.swift` | Sets the SDK log levels and installs the logger at launch (from `AppDelegate`), before anything else uses the SDK |
| `CustomLogger.swift` | Implements `Logger`. Formats each message as `timestamp LEVEL [module] tag message` and passes it to NSLog and to every `LogWriter` |
| `LogWriter.swift` | One-method protocol for a log destination. Adding one is one line in `LogManager` |
| `FileLogWriter.swift` | Appends lines to `Documents/logs/twilio-voice.log` on a background queue. At 5 MB the file is renamed to `twilio-voice.log.1` and a new one is started, so usage stays under about 10 MB |
| `WebSocketLogWriter.swift` | Streams each line over `URLSessionWebSocketTask`. Buffers up to 1000 lines while disconnected and reconnects every 3 seconds |
| `LogView.swift` | The **Log** screen: shows the end of the log file and lets you set the websocket URL |
| `websocketServer/` | Node server that prints each received line and can open an ngrok tunnel |

The rest of the files are unchanged from the SwiftUI quickstart.

## Setup

See the top-level [README](../README.md) for the quickstart setup (TwilioVoice SPM, access token, TwiML app, VoIP push credential). Paste your access token into `accessToken` at the top of `CallManager.swift`, set your bundle identifier and team, then build and run the `CustomLoggerExample` scheme. Incoming calls work as in the SwiftUI quickstart (PushKit and CallKit).

## Running

Make a call, then tap **Log** and **Refresh** to see the SDK's log messages.

The log file is `Documents/logs/twilio-voice.log` in the app container. To copy it to your computer, use Xcode's **Window > Devices and Simulators**, select the app and **Download Container…**, or browse to `Documents/logs`.

## Streaming logs to a websocket

The log file is always written. To also stream the logs live:

1. Start the server. You need [Node.js](https://nodejs.org) 18 or later and a free [ngrok](https://ngrok.com) account. Copy your authtoken from the [ngrok dashboard](https://dashboard.ngrok.com/get-started/your-authtoken), then run:

        cd CustomLoggerExample/websocketServer
        npm install
        NGROK_AUTHTOKEN=<your authtoken> npm start

   The server prints each log line it receives, and the `wss://` URL of the tunnel. Without `NGROK_AUTHTOKEN` it only listens locally on port 8080 (set `PORT` to change it).

2. In the app, tap **Log**, enter the `wss://` URL and tap **Apply**. The URL is saved, and an empty value stops streaming. The URL changes every time the server restarts, unless you use a reserved ngrok domain.

Run a call. Each SDK log line appears in the terminal running the server, in the same format as the file.

## Choosing what is logged

The logger only receives the messages that pass the SDK's log level. `LogManager.install()` sets:

    TwilioVoiceSDK.logLevel = .debug
    TwilioVoiceSDK.setLogLevel(.all, module: .signaling)
    TwilioVoiceSDK.setLogLevel(.all, module: .webRTC)

Lower these to log less.

## Security

With `signaling` at `.all`, the SDK logs each SIP message in full, including the `X-Twilio-AccessToken` header of the INVITE. The log file and the websocket stream therefore contain a live access token as well as call details. The file is not encrypted. Anyone who can reach the tunnel URL or read the server's output can see the stream. Keep the tunnel running only while you are debugging, use a short-lived access token, and do not ship an app with this logging configuration.

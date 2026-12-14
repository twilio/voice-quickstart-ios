# Twilio Voice Custom Logger Example

Demonstrates how to install a custom `TwilioVoice.Logger` with `TwilioVoiceSDK.logger` that writes the Voice SDK's log messages to a file and, optionally, streams them to a websocket server.

The app is the [SwiftUI quickstart](../SwiftUIVoiceQuickstart) plus the logging code below.

| File | Role |
| --- | --- |
| `LogManager.swift` | Sets the SDK log levels and installs the logger at launch (from `AppDelegate`), before anything else uses the SDK |
| `CustomLogger.swift` | Implements `Logger`. Formats each message and passes it to NSLog and to every `LogWriter` |
| `LogWriter.swift` | One-method protocol for a log destination. Adding one is one line in `LogManager` |
| `FileLogWriter.swift` | Appends lines to `Documents/logs/twilio-voice.log` on a background queue, in a directory excluded from backups. At 5 MB the file is renamed to `twilio-voice.log.1` and a new one is started, so usage stays under about 10 MB |
| `WebSocketLogWriter.swift` | Streams each line over `URLSessionWebSocketTask`. Buffers up to 1000 lines while disconnected and reconnects every 3 seconds |
| `LogView.swift` | The **Log** screen: shows the end of the log file, clears it, and lets you set the websocket URL |
| `websocketServer/` | Node server that prints each received line and can open an ngrok tunnel |

The rest of the files are unchanged from the SwiftUI quickstart.

Each line is `timestamp LEVEL Twilio:tag [Module] (thread …) file (line …) function: message`. Levels and module names are spelled as in the SDK's default logger (`WARN`, `[WebRTC]`). The timestamp is the one the SDK provides (`yy-MM-dd HH:mm:ss.SSS`). Parts the SDK does not provide are left out.

## Setup

See the top-level [README](../README.md) for the quickstart setup (TwilioVoice SPM, access token, TwiML app, VoIP push credential). Paste your access token into `accessToken` at the top of `CallManager.swift`, set your bundle identifier and team, then build and run the `CustomLoggerExample` scheme. Incoming calls work as in the SwiftUI quickstart (PushKit and CallKit).

## Running

Make a call, then tap **Log** and **Refresh** to see the SDK's log messages. **Clear** deletes the log file (and the rotated `.1` file) so you can start from a clean log before reproducing an issue; logging continues into a new file.

The log file is `Documents/logs/twilio-voice.log` in the app's data container (`twilio-voice.log.1` next to it is the previous, rotated file). To copy it to your computer:

- **Xcode 27 and later:** open **Device Hub** (it ships with Xcode 27 and is launched when you run on a simulator), select your device or simulator and open the **Apps** tab in the inspector on the right. Right-click the app and choose **App Container > Download…**. Device Hub saves a folder named after the app's bundle identifier (for example `com.example.customlogger`) containing `Documents`, `Library`, `SystemData` and `tmp`. The log file is `Documents/logs/twilio-voice.log`.
- **Xcode 26 and earlier:** open **Window > Devices and Simulators**, select the device, select the app in the **Installed Apps** list, click the gear button and choose **Download Container…**. In the resulting `.xcappdata` package (Show Package Contents), the file is at `AppData/Documents/logs/twilio-voice.log`.
- **Simulator only:** run `xcrun simctl get_app_container booted <your bundle identifier> data` and open `Documents/logs` in that folder.

You can also read the end of the log directly in the app's **Log** screen.

## Streaming logs to a websocket

The log file is always written. To also stream the logs live:

1. Start the server. You need [Node.js](https://nodejs.org) 18 or later and a free [ngrok](https://ngrok.com) account. Copy your authtoken from the [ngrok dashboard](https://dashboard.ngrok.com/get-started/your-authtoken), then run:

        cd CustomLoggerExample/websocketServer
        npm install
        NGROK_AUTHTOKEN=<your authtoken> npm start

   The server prints each log line it receives, and the `wss://` URL of the tunnel. Without `NGROK_AUTHTOKEN` it skips the tunnel and only listens on port 8080 (set `PORT` to change it), which is enough if the app can reach your Mac directly (see below).

2. In the app, tap **Log**, enter the server URL and tap **Apply**. The URL is saved, and an empty value stops streaming. Which URL to use depends on where the app runs:

   | App runs on | Server started | URL to enter |
   | --- | --- | --- |
   | Simulator | with or without ngrok | `ws://localhost:8080` (the simulator shares your Mac's network), or the ngrok `wss://` URL |
   | Physical device | with ngrok | the `wss://` URL the server prints. Works on any network. The URL changes every time the server restarts, unless you use a reserved ngrok domain |
   | Physical device | without ngrok | `ws://<your Mac's IP>:8080`, e.g. `ws://192.168.1.20:8080`. The Mac and the device must be on the same Wi-Fi |

   **`localhost` does not work on a physical device.** There it means the device itself, not your Mac, and the connection fails with `Could not connect to the server` (error `-1004`). Find your Mac's IP with `ipconfig getifaddr en0`, or use its `.local` name, e.g. `ws://my-macbook.local:8080`.

   The first time the app connects to an address on your local network, iOS asks for permission to find and connect to devices on the local network. Allow it, or streaming to the Mac's IP will not work (you can change this later in **Settings > Your app > Local Network**). If the connection still fails, check that the Mac's firewall allows incoming connections to Node.

Run a call. Each SDK log line appears in the terminal running the server, in the same format as the file.

The stream is best effort: when the connection drops, lines can be lost or arrive out of order, and beyond 1000 waiting lines the oldest are dropped. The log file is the complete, ordered record.

## Choosing what is logged

The logger only receives the messages that pass the SDK's log level. `LogManager.install()` sets:

    TwilioVoiceSDK.logLevel = .debug
    TwilioVoiceSDK.setLogLevel(.all, module: .signaling)
    TwilioVoiceSDK.setLogLevel(.all, module: .webRTC)

Lower these to log less.

## Security

With `signaling` at `.all`, the SDK logs each SIP message in full, including the `X-Twilio-AccessToken` header of the INVITE. The log file and the websocket stream therefore contain a live access token as well as call details. The file is not encrypted. Anyone who can reach the tunnel URL or read the server's output can see the stream. Keep the tunnel running only while you are debugging, use a short-lived access token, and do not ship an app with this logging configuration.

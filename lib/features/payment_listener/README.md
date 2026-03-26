# Payment Listener Feature

The Payment Listener is the core feature responsible for detecting and processing UPI notifications.

## Responsibilities
- **Background Execution**: Runs a service in the background to listen for notifications even when the app is closed.
- **Notification Parsing**: Extracts payment details (Amount, Sender, App) from notification text.
- **Voice Announcement**: Uses TTS to read out the received amount and sender.
- **Data Persistence**: Saves valid transactions to the local database.

## Key Classes
- **BackgroundService**: Manages the `flutter_foreground_task` and notification stream.
- **AmountParser**: Regex-based utility for parsing notification strings from various UPI apps.
- **TtsService**: Wrapper around `flutter_tts` for voice output.
- **PaymentTaskHandler**: The isolate entry point for background processing.

## Supported Apps
- Google Pay
- PhonePe
- Paytm
- Amazon Pay
- BHIM UPI

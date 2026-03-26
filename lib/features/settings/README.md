# Settings Feature

The Settings feature manages user preferences and application permissions.

## Responsibilities
- **Permission Management**: Guides users to grant critical permissions (Notification Access, Battery Optimization).
- **Voice Configuration**: Toggle TTS announcements.
- **Testing**: Provides tools to simulate payments for verification.

## Components
- **SettingsScreen**: Main configuration UI.
- **PermissionsScreen**: A dedicated screen for checking and requesting permissions.
- **SettingsBloc**: Manages the state of user preferences.

## Permissions Handled
- `BIND_NOTIFICATION_LISTENER_SERVICE`: For reading notifications.
- `POST_NOTIFICATIONS`: For showing the persistent service notification.
- `REQUEST_IGNORE_BATTERY_OPTIMIZATIONS`: To keep the background service alive.

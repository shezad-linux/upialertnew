# Notification Customization Task

## Objective
Implement customization options for notifications, including Quiet Hours and Vibration Patterns, to enhance user experience and provide more control over alerts.

## Sub-Tasks

### 1. Update Data Models
- [ ] **Modify AppSettings Entity**
    - [ ] Add `isQuietHoursEnabled` (bool).
    - [ ] Add `quietHoursStart` (TimeOfDay/String).
    - [ ] Add `quietHoursEnd` (TimeOfDay/String).
    - [ ] Add `vibrationPattern` (enum/String).
- [ ] **Update AppSettingsModel**
    - [ ] Update `fromJson`, `toJson`, `fromEntity`, and `copyWith` methods.
    - [ ] Update `defaults` factory.

### 2. Implement Logic
- [ ] **Update NotificationService**
    - [ ] Add `shouldAnnounce()` check based on Quiet Hours.
    - [ ] Implement `vibrate()` method using `vibration` package.
    - [ ] Integrate vibration into the payment processing flow.

### 3. UI Integration
- [ ] **Update SettingsScreen**
    - [ ] Add "Notification Preferences" section.
    - [ ] Add Switch for Quiet Hours.
    - [ ] Add Time Pickers for Start and End times (visible only when Quiet Hours enabled).
    - [ ] Add Dropdown/Selector for Vibration Pattern (e.g., Default, Short, Long, Heartbeat).

## Technical Details
- **Quiet Hours:** Store times as "HH:mm" strings in Hive. Use `TimeOfDay` for UI.
- **Vibration:** Use `vibration` package. Define patterns as list of integers (e.g., `[0, 500, 200, 500]`).
- **Logic:**
    ```dart
    bool shouldAnnounce() {
      if (!settings.isQuietHoursEnabled) return true;
      final now = TimeOfDay.now();
      // Check if now is within start and end time
      // Handle overnight ranges (e.g., 10 PM to 7 AM)
    }
    ```

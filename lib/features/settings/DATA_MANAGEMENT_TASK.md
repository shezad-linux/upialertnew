# Data Management Task

## Objective
Implement data management features to allow users to clean up old data, reset the app, and manage storage usage.

## Sub-Tasks

### 1. Data Cleanup Service
- [ ] **Create DataCleanupService**
    - [ ] Implement `calculateStorageUsage()`: Calculate size of Hive boxes.
    - [ ] Implement `deleteOldTransactions(Duration retentionPeriod)`: Delete transactions older than X days.
    - [ ] Implement `clearAllData()`: Wipe all transactions and reset settings.
- [ ] **Background Job (Optional)**
    - [ ] Setup periodic check to auto-delete if enabled.

### 2. UI Integration
- [ ] **Update SettingsScreen**
    - [ ] Add "Data & Storage" section.
    - [ ] Display current storage usage (e.g., "1.2 MB used").
    - [ ] Add "Auto-delete old data" switch and duration selector (1 month, 3 months, 6 months, 1 year).
    - [ ] Add "Clear All Data" button with red color and confirmation dialog.

## Technical Details
- **Storage Calculation:**
    - Iterate through Hive boxes and estimate size or check file size on disk (if possible).
    - Or just count number of records.
- **Deletion Logic:**
    - `transactionsBox.values.where((t) => t.timestamp.isBefore(cutoff)).forEach((t) => transactionsBox.delete(t.id))`
- **Clear All:**
    - `transactionsBox.clear()`
    - `settingsBox.clear()` (or reset to defaults)

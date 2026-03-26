# AdManager - Core Ad Management System

The AdManager is a comprehensive ad management system that provides smart ad placement, frequency control, and performance optimization for the AlertPay app.

## Features

### ✅ Implemented Features

1. **Smart Ad Placement**
   - Dashboard bottom banner ads
   - Transaction list bottom banner ads
   - Settings bottom banner ads
   - Export preview interstitial ads
   - Feature unlock interstitial ads

2. **Frequency Management**
   - Maximum 6 interstitial ads per hour
   - Maximum 10 interstitial ads per session
   - Minimum 10-minute interval between interstitials
   - Banner ad refresh every 60 seconds
   - Consecutive dismissal tracking (reduces frequency after 3 quick dismissals)

3. **Background Mode Handling**
   - Automatic ad suspension when app goes to background
   - Ad resumption when app returns to foreground
   - App lifecycle integration via AppLifecycleManager

4. **Preloading Strategy**
   - Interstitial ads preloaded for instant display
   - Rewarded ads preloaded for better user experience
   - Automatic reloading after ad consumption

5. **Performance Tracking**
   - Ad event stream for monitoring impressions, clicks, failures
   - Persistent frequency data storage
   - Session and time-based analytics

## Usage Examples

### Basic Integration

```dart
// Get AdManager instance
final adManager = di.sl<AdManager>();

// Show banner ad
await adManager.showBannerAd(AdPlacement.dashboardBottom);

// Show interstitial ad (respects frequency limits)
await adManager.showInterstitialAd(AdContext.exportAction);

// Show rewarded ad
await adManager.showRewardedAd();
```

### Using AdHelper for Common Operations

```dart
// Show export interstitial
await AdHelper.showExportInterstitial();

// Show rewarded ad for benefits
await AdHelper.showRewardedAdForBenefits();

// Check if interstitial can be shown
if (await AdHelper.canShowInterstitial()) {
  await AdHelper.showFeatureAccessInterstitial();
}

// Reset session limits (call on app launch)
AdHelper.resetSessionLimits();
```

### Banner Ad Widget Integration

```dart
// Add banner ad to any screen
const BannerAdWidget(
  placement: AdPlacement.dashboardBottom,
)

// Custom ad size
const BannerAdWidget(
  placement: AdPlacement.transactionListBottom,
  adSize: AdSize.largeBanner,
)
```

### Listening to Ad Events

```dart
// Listen to ad events for analytics
AdHelper.adEventStream.listen((event) {
  switch (event.type) {
    case AdEventType.loaded:
      print('Ad loaded: ${event.adType}');
      break;
    case AdEventType.clicked:
      print('Ad clicked: ${event.adType}');
      break;
    case AdEventType.failedToLoad:
      print('Ad failed: ${event.error}');
      break;
  }
});
```

## Ad Placement Strategy

### Dashboard Screen
- **Banner Ad**: Bottom of the screen, below recent transactions
- **Interstitial Trigger**: After 5 payment detections in a session

### Transaction Screen
- **Banner Ad**: Bottom of the transaction list
- **Interstitial Trigger**: When accessing export functionality

### Settings Screen
- **Banner Ad**: Bottom of the settings list
- **Interstitial Trigger**: When navigating to settings

### Export Functionality
- **Interstitial Ad**: Before showing export options
- **Rewarded Ad**: For premium export formats

## Frequency Management Rules

1. **Interstitial Ads**:
   - Maximum 1 per 10 minutes
   - Maximum 6 per hour
   - Maximum 10 per session
   - Reduced frequency after 3 consecutive quick dismissals

2. **Banner Ads**:
   - Refresh every 60 seconds when visible
   - Paused when app is in background
   - Automatic disposal and recreation on refresh

3. **Rewarded Ads**:
   - No frequency limits (user-initiated)
   - Preloaded for instant availability

## Background Mode Behavior

- **App Paused**: All ad operations suspended, timers cancelled
- **App Resumed**: Ad operations resumed, timers restarted, ads preloaded
- **App Detached**: Ad operations suspended
- **App Hidden**: Ad operations suspended

## Error Handling

- **Network Failures**: Graceful fallback, no UI disruption
- **Ad Load Failures**: Automatic retry, error logging
- **Invalid Ad Units**: Validation before loading
- **Memory Issues**: Automatic cleanup and disposal

## Performance Considerations

- **Memory Management**: Automatic ad disposal and cleanup
- **Network Optimization**: Smart preloading, bandwidth awareness
- **Battery Impact**: Minimal background operations
- **Storage**: Efficient frequency data persistence

## Integration Points

### App Initialization
```dart
// AdManager is automatically initialized in AppInitializer
await AppInitializer.initialize();
```

### Dependency Injection
```dart
// AdManager is registered as singleton in injection.dart
sl.registerLazySingleton(() => AdManager());
```

### App Lifecycle
```dart
// AppLifecycleManager handles background/foreground transitions
final lifecycleManager = di.sl<AppLifecycleManager>();
lifecycleManager.initialize();
```

## Testing

The AdManager includes comprehensive unit tests covering:
- Initialization and disposal
- Frequency management
- Pause/resume functionality
- Event stream handling
- Error scenarios

Run tests with:
```bash
flutter test test/core/services/ad_manager_test.dart
```

## Future Enhancements

The AdManager is designed to be extensible for future features:
- User preference management
- A/B testing framework
- Advanced analytics
- Revenue optimization
- Privacy compliance features
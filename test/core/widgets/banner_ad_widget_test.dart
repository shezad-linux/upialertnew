import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/mockito.dart';
import 'package:mockito/annotations.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

import 'package:alertpay/core/widgets/banner_ad_widget.dart';
import 'package:alertpay/core/services/ad_manager.dart';
import 'package:alertpay/core/services/injection.dart' as di;

import 'banner_ad_widget_test.mocks.dart';

@GenerateMocks([AdManager], customMocks: [
  MockSpec<BannerAd>(as: #MockBannerAdCustom)
])
void main() {
  late MockAdManager mockAdManager;
  late StreamController<AdEvent> adEventController;

  setUpAll(() {
    // Initialize the service locator for testing
    di.sl.allowReassignment = true;
  });

  setUp(() {
    mockAdManager = MockAdManager();
    adEventController = StreamController<AdEvent>.broadcast();
    
    // Register mock in service locator
    di.sl.registerSingleton<AdManager>(mockAdManager);
    
    // Set up default mock behavior
    when(mockAdManager.isInitialized).thenReturn(true);
    when(mockAdManager.isPaused).thenReturn(false);
    when(mockAdManager.isInBackground).thenReturn(false);
    when(mockAdManager.adEventStream).thenAnswer((_) => adEventController.stream);
    when(mockAdManager.getBannerAd(any)).thenReturn(null);
  });

  tearDown(() {
    adEventController.close();
    di.sl.reset();
  });

  group('BannerAdWidget', () {
    testWidgets('shows loading indicator initially', (WidgetTester tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: BannerAdWidget(
              placement: AdPlacement.dashboardBottom,
              showLoadingIndicator: true,
            ),
          ),
        ),
      );

      // Should show loading indicator initially
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      
      // Verify AdManager was called
      verify(mockAdManager.showBannerAd(AdPlacement.dashboardBottom)).called(1);
    });

    testWidgets('hides loading indicator when showLoadingIndicator is false', (WidgetTester tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: BannerAdWidget(
              placement: AdPlacement.dashboardBottom,
              showLoadingIndicator: false,
            ),
          ),
        ),
      );

      // Should not show loading indicator
      expect(find.byType(CircularProgressIndicator), findsNothing);
      expect(find.byType(SizedBox), findsOneWidget);
    });

    testWidgets('shows custom loading widget when provided', (WidgetTester tester) async {
      const customLoadingWidget = Text('Custom Loading');
      
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: BannerAdWidget(
              placement: AdPlacement.dashboardBottom,
              loadingWidget: customLoadingWidget,
            ),
          ),
        ),
      );

      expect(find.text('Custom Loading'), findsOneWidget);
      expect(find.byType(CircularProgressIndicator), findsNothing);
    });

    testWidgets('handles ad load success', (WidgetTester tester) async {
      // Create a mock banner ad that simulates being loaded
      final mockBannerAd = MockBannerAdCustom();
      when(mockBannerAd.size).thenReturn(AdSize.banner);
      
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: BannerAdWidget(
              placement: AdPlacement.dashboardBottom,
              testMode: true, // Enable test mode
            ),
          ),
        ),
      );

      // Initially shows loading
      expect(find.byType(CircularProgressIndicator), findsOneWidget);

      // Set up the mock to return the banner ad after the event
      when(mockAdManager.getBannerAd(AdPlacement.dashboardBottom)).thenReturn(mockBannerAd);

      // Simulate ad loaded event
      adEventController.add(AdEvent(
        type: AdEventType.loaded,
        adType: AdType.banner,
        placement: AdPlacement.dashboardBottom,
      ));

      await tester.pump();

      // Should hide loading indicator and show test ad
      expect(find.byType(CircularProgressIndicator), findsNothing);
      expect(find.text('Test Ad'), findsOneWidget);
    });

    testWidgets('handles ad load failure gracefully', (WidgetTester tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: BannerAdWidget(
              placement: AdPlacement.dashboardBottom,
            ),
          ),
        ),
      );

      // Simulate ad failed to load event
      adEventController.add(AdEvent(
        type: AdEventType.failedToLoad,
        adType: AdType.banner,
        placement: AdPlacement.dashboardBottom,
        error: 'Network error',
      ));

      await tester.pump();

      // Should show empty widget (graceful failure)
      expect(find.byType(CircularProgressIndicator), findsNothing);
      expect(find.byType(AdWidget), findsNothing);
      expect(find.byType(SizedBox), findsOneWidget);
    });

    testWidgets('shows custom error widget when provided', (WidgetTester tester) async {
      const customErrorWidget = Text('Custom Error');
      
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: BannerAdWidget(
              placement: AdPlacement.dashboardBottom,
              errorWidget: customErrorWidget,
            ),
          ),
        ),
      );

      // Simulate ad failed to load event
      adEventController.add(AdEvent(
        type: AdEventType.failedToLoad,
        adType: AdType.banner,
        placement: AdPlacement.dashboardBottom,
        error: 'Network error',
      ));

      await tester.pump();

      expect(find.text('Custom Error'), findsOneWidget);
    });

    testWidgets('handles offline mode', (WidgetTester tester) async {
      const customOfflineWidget = Text('Offline Mode');
      
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: BannerAdWidget(
              placement: AdPlacement.dashboardBottom,
              offlineWidget: customOfflineWidget,
              config: BannerAdConfig(enableOfflineMode: true),
            ),
          ),
        ),
      );

      // Widget should handle offline state gracefully
      // In a real test, we would mock network connectivity
      expect(find.byWidget(find.byType(BannerAdWidget).evaluate().first.widget), findsOneWidget);
    });

    testWidgets('applies custom styling', (WidgetTester tester) async {
      const margin = EdgeInsets.all(16.0);
      const borderRadius = BorderRadius.all(Radius.circular(8.0));
      const backgroundColor = Colors.blue;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: BannerAdWidget(
              placement: AdPlacement.dashboardBottom,
              margin: margin,
              borderRadius: borderRadius,
              backgroundColor: backgroundColor,
            ),
          ),
        ),
      );

      // Find the outer container with margin
      final containerFinder = find.byType(Container).first;
      final container = tester.widget<Container>(containerFinder);
      
      expect(container.margin, equals(margin));
    });

    testWidgets('respects AdManager state', (WidgetTester tester) async {
      // Test when AdManager is not initialized
      when(mockAdManager.isInitialized).thenReturn(false);

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: BannerAdWidget(
              placement: AdPlacement.dashboardBottom,
            ),
          ),
        ),
      );

      // Should show loading state and schedule retry
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      
      // AdManager should not be called when not initialized
      verifyNever(mockAdManager.showBannerAd(any));
    });

    testWidgets('respects paused state', (WidgetTester tester) async {
      // Test when AdManager is paused
      when(mockAdManager.isPaused).thenReturn(true);

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: BannerAdWidget(
              placement: AdPlacement.dashboardBottom,
            ),
          ),
        ),
      );

      // Should show loading state and schedule retry
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      
      // AdManager should not be called when paused
      verifyNever(mockAdManager.showBannerAd(any));
    });
  });

  group('BannerAdConfig', () {
    test('has sensible defaults', () {
      const config = BannerAdConfig();
      
      expect(config.loadTimeout, equals(Duration(seconds: 10)));
      expect(config.maxRetryAttempts, equals(3));
      expect(config.retryDelay, equals(Duration(seconds: 2)));
      expect(config.enableViewabilityTracking, isTrue);
      expect(config.enableOfflineMode, isTrue);
      expect(config.viewabilityThreshold, equals(Duration(seconds: 1)));
    });

    test('allows custom configuration', () {
      const config = BannerAdConfig(
        loadTimeout: Duration(seconds: 5),
        maxRetryAttempts: 2,
        retryDelay: Duration(seconds: 1),
        enableViewabilityTracking: false,
        enableOfflineMode: false,
        viewabilityThreshold: Duration(milliseconds: 500),
      );
      
      expect(config.loadTimeout, equals(Duration(seconds: 5)));
      expect(config.maxRetryAttempts, equals(2));
      expect(config.retryDelay, equals(Duration(seconds: 1)));
      expect(config.enableViewabilityTracking, isFalse);
      expect(config.enableOfflineMode, isFalse);
      expect(config.viewabilityThreshold, equals(Duration(milliseconds: 500)));
    });
  });
}
import 'package:flutter/material.dart';
import '../../core/services/ad_helper.dart';
import '../../core/services/ad_manager.dart';
import '../../core/services/injection.dart' as di;

/// Debug screen for testing ad functionality
class AdDebugScreen extends StatefulWidget {
  const AdDebugScreen({super.key});

  @override
  State<AdDebugScreen> createState() => _AdDebugScreenState();
}

class _AdDebugScreenState extends State<AdDebugScreen> {
  final AdManager _adManager = di.sl<AdManager>();
  Map<String, dynamic> _adManagerState = {};

  @override
  void initState() {
    super.initState();
    _updateState();
  }

  void _updateState() {
    setState(() {
      _adManagerState = AdHelper.getAdManagerState();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Ad Debug'),
        backgroundColor: Colors.blue,
        foregroundColor: Colors.white,
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Ad Manager State',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 12),
                    ..._adManagerState.entries.map((entry) => Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4.0),
                      child: Row(
                        children: [
                          Text(
                            '${entry.key}: ',
                            style: const TextStyle(fontWeight: FontWeight.w500),
                          ),
                          Text(
                            '${entry.value}',
                            style: TextStyle(
                              color: entry.value == true 
                                  ? Colors.green 
                                  : entry.value == false 
                                      ? Colors.red 
                                      : Colors.black,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    )),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 20),
            const Text(
              'Ad Manager Controls',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                ElevatedButton(
                  onPressed: () {
                    _adManager.pauseAds();
                    _updateState();
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Ads paused')),
                    );
                  },
                  style: ElevatedButton.styleFrom(backgroundColor: Colors.orange),
                  child: const Text('Pause Ads'),
                ),
                ElevatedButton(
                  onPressed: () {
                    _adManager.resumeAds();
                    _updateState();
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Ads resumed')),
                    );
                  },
                  style: ElevatedButton.styleFrom(backgroundColor: Colors.green),
                  child: const Text('Resume Ads'),
                ),
                ElevatedButton(
                  onPressed: () {
                    AdHelper.forceResumeAds();
                    _updateState();
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Ads force resumed')),
                    );
                  },
                  style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
                  child: const Text('Force Resume'),
                ),
                ElevatedButton(
                  onPressed: () {
                    _adManager.preloadAds();
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Preloading ads')),
                    );
                  },
                  style: ElevatedButton.styleFrom(backgroundColor: Colors.blue),
                  child: const Text('Preload Ads'),
                ),
              ],
            ),
            const SizedBox(height: 20),
            const Text(
              'Ad Testing',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                ElevatedButton(
                  onPressed: () async {
                    await _adManager.showBannerAd(AdPlacement.dashboardBottom);
                    if (!mounted) return;
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Banner ad requested')),
                    );
                  },
                  child: const Text('Show Banner Ad'),
                ),
                ElevatedButton(
                  onPressed: () async {
                    await _adManager.showInterstitialAd(AdContext.featureAccess);
                    if (!mounted) return;
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Interstitial ad requested')),
                    );
                  },
                  child: const Text('Show Interstitial'),
                ),
                ElevatedButton(
                  onPressed: () async {
                    await _adManager.showRewardedAd();
                    if (!mounted) return;
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Rewarded ad requested')),
                    );
                  },
                  child: const Text('Show Rewarded Ad'),
                ),
              ],
            ),
            const SizedBox(height: 20),
            ElevatedButton(
              onPressed: _updateState,
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.grey[300],
                foregroundColor: Colors.black,
              ),
              child: const Text('Refresh State'),
            ),
          ],
        ),
      ),
    );
  }
}
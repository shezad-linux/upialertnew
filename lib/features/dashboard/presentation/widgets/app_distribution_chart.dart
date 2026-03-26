import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import '../../../../config/theme/colors.dart';

class AppDistributionChart extends StatelessWidget {
  final Map<String, int> appCounts;

  const AppDistributionChart({super.key, required this.appCounts});

  @override
  Widget build(BuildContext context) {
    if (appCounts.isEmpty) {
      return const Center(child: Text('No data available'));
    }

    final total = appCounts.values.fold(0, (sum, count) => sum + count);
    
    return AspectRatio(
      aspectRatio: 1.4,
      child: PieChart(
        PieChartData(
          sectionsSpace: 4,
          centerSpaceRadius: 55,
          startDegreeOffset: 180,
          sections: appCounts.entries.map((entry) {
            final percentage = (entry.value / total * 100).toStringAsFixed(1);
            final color = _getColorForApp(entry.key);
            
            return PieChartSectionData(
              color: color,
              value: entry.value.toDouble(),
              title: '${entry.key}\n$percentage%',
              radius: 65,
              titlePositionPercentageOffset: 0.6,
              titleStyle: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.bold,
                color: _getContrastingColor(color),
                shadows: [
                  Shadow(
                    color: Colors.black.withValues(alpha: 0.5),
                    blurRadius: 2,
                  ),
                ],
              ),
            );
          }).toList(),
        ),
      ),
    );
  }

  Color _getContrastingColor(Color color) {
    return ThemeData.estimateBrightnessForColor(color) == Brightness.light
        ? Colors.black87
        : Colors.white;
  }

  Color _getColorForApp(String appName) {
    final lowerName = appName.toLowerCase();
    if (lowerName.contains('gpay') || lowerName.contains('google pay')) return AppColors.chartGPay;
    if (lowerName.contains('phonepe')) return AppColors.chartPhonePe;
    if (lowerName.contains('paytm')) return AppColors.chartPaytm;
    if (lowerName.contains('amazon')) return AppColors.chartAmazon;
    if (lowerName.contains('bhim')) return AppColors.chartBHIM;
    if (lowerName.contains('whatsapp')) return AppColors.chartWhatsApp;
    if (lowerName.contains('mobikwik')) return AppColors.chartMobiKwik;
    if (lowerName.contains('cred')) return AppColors.chartCRED;
    if (lowerName.contains('kotak')) return AppColors.chartKotak;
    if (lowerName.contains('hdfc')) return AppColors.chartHDFC;
    if (lowerName.contains('icici')) return AppColors.chartICICI;
    if (lowerName.contains('flipkart')) return AppColors.chartOther.withValues(alpha: 0.8); // Adjusted for Flipkart
    return AppColors.chartOther;
  }
}

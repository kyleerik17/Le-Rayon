import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

import '../core/theme/app_theme.dart';
import '../core/theme/design_tokens.dart';

class RevenueChart extends StatelessWidget {
  const RevenueChart({super.key, required this.data, required this.accent});

  final List<double> data;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    return LineChart(
      LineChartData(
        gridData: FlGridData(
          show: true,
          drawVerticalLine: false,
          horizontalInterval: null,
          getDrawingHorizontalLine: (_) =>
              const FlLine(color: StockColors.line, strokeWidth: 1),
        ),
        titlesData: const FlTitlesData(show: false),
        borderData: FlBorderData(show: false),
        minX: 0,
        maxX: data.length - 1.toDouble(),
        minY: 0,
        maxY: data.reduce((a, b) => a > b ? a : b) * 1.2,
        lineBarsData: [
          LineChartBarData(
            spots: List.generate(
              data.length,
              (index) => FlSpot(index.toDouble(), data[index]),
            ),
            isCurved: true,
            color: accent,
            barWidth: 3,
            isStrokeCapRound: true,
            dotData: const FlDotData(show: false),
            belowBarData: BarAreaData(
              show: true,
              color: accent.withValues(alpha: 0.1),
            ),
          ),
        ],
      ),
    );
  }
}

class StockDistributionChart extends StatelessWidget {
  const StockDistributionChart({
    super.key,
    required this.healthy,
    required this.low,
    required this.critical,
  });

  final int healthy;
  final int low;
  final int critical;

  @override
  Widget build(BuildContext context) {
    final total = healthy + low + critical;
    if (total == 0) {
      return const Center(
        child: Text(
          'Aucun produit',
          style: TextStyle(color: StockColors.muted),
        ),
      );
    }

    return PieChart(
      PieChartData(
        sectionsSpace: 2,
        centerSpaceRadius: 40,
        sections: [
          PieChartSectionData(
            value: healthy.toDouble(),
            color: StockColors.success,
            title: '$healthy',
            titleStyle: const TextStyle(
              fontSize: StockTokens.fontSize12,
              fontWeight: StockTokens.weight700,
              color: StockColors.white,
            ),
            radius: 50,
          ),
          PieChartSectionData(
            value: low.toDouble(),
            color: StockColors.warning,
            title: '$low',
            titleStyle: const TextStyle(
              fontSize: StockTokens.fontSize12,
              fontWeight: StockTokens.weight700,
              color: StockColors.white,
            ),
            radius: 50,
          ),
          PieChartSectionData(
            value: critical.toDouble(),
            color: StockColors.error,
            title: '$critical',
            titleStyle: const TextStyle(
              fontSize: StockTokens.fontSize12,
              fontWeight: StockTokens.weight700,
              color: StockColors.white,
            ),
            radius: 50,
          ),
        ],
      ),
    );
  }
}

class TrendIndicator extends StatelessWidget {
  const TrendIndicator({
    super.key,
    required this.percentage,
    required this.isPositive,
  });

  final double percentage;
  final bool isPositive;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(
          isPositive ? Icons.trending_up_rounded : Icons.trending_down_rounded,
          size: StockTokens.iconSize16,
          color: isPositive ? StockColors.success : StockColors.error,
        ),
        const SizedBox(width: StockTokens.space4),
        Text(
          '${isPositive ? '+' : ''}${percentage.toStringAsFixed(1)}%',
          style: TextStyle(
            fontSize: StockTokens.fontSize12,
            fontWeight: StockTokens.weight700,
            color: isPositive ? StockColors.success : StockColors.error,
          ),
        ),
      ],
    );
  }
}

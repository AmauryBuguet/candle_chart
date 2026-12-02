import 'dart:math';

import 'package:candle_chart/candle_chart.dart';
import 'package:flutter/material.dart';

void main() => runApp(
  const MaterialApp(
    home: Scaffold(body: SafeArea(child: ExampleChart())),
  ),
);

/// A random walk of hourly candles with an EMA, volume, RSI and a profit
/// curve the host supplies.
class ExampleChart extends StatelessWidget {
  const ExampleChart({super.key});

  static const interval = Duration(hours: 1);

  static List<ChartCandle> _candles() {
    final random = Random(7);
    final start = DateTime.now().subtract(interval * 300).millisecondsSinceEpoch;
    var close = 100.0;
    return List.generate(300, (i) {
      final open = close;
      close = max(1, open + (random.nextDouble() - 0.5) * 2);
      final time = start + i * interval.inMilliseconds;
      return ChartCandle(
        timestamp: time,
        endTimestamp: time + interval.inMilliseconds - 1,
        open: open,
        high: max(open, close) + random.nextDouble(),
        low: min(open, close) - random.nextDouble(),
        close: close,
        volume: 100 + random.nextDouble() * 900,
      );
    });
  }

  /// A balance read at uneven times, every forty to a hundred minutes.
  static List<ChartSeriesPoint> _profit(List<ChartCandle> candles) {
    final random = Random(3);
    final points = <ChartSeriesPoint>[];
    var time = candles.first.timestamp;
    var profit = 0.0;
    while (time < candles.last.endTimestamp) {
      points.add(ChartSeriesPoint(timestamp: time, value: profit));
      profit += (random.nextDouble() - 0.48) * 6;
      time += (40 + random.nextInt(60)) * Duration.millisecondsPerMinute;
    }
    return points;
  }

  @override
  Widget build(BuildContext context) {
    final candles = _candles();
    return TradingChart(
      candles: candles,
      lines: const [],
      orderLines: const [],
      positions: const [],
      style: const ChartStyle(),
      indicators: [
        const ChartEma(period: 20, color: Colors.amber),
        const ChartVolume(label: 'Volume'),
        const ChartRsi(color: Colors.purple, label: 'RSI 14'),
        ChartSeriesPane(
          series: [ChartSeries(points: _profit(candles), color: Colors.teal, kind: ChartSeriesKind.steps)],
          zeroLine: true,
          label: 'Profit (\$)',
        ),
      ],
      interval: interval,
      viewConfig: const ChartViewConfig(),
      viewResetKey: 'example',
      formatPrice: (price) => price.toStringAsFixed(2),
      onPointerDownInChart: (pos, priceAxis, timeAxis, isMobile) {},
      onPointerDownOutsideChart: () {},
      onDragUpdate: (delta, coord, priceAxis) => false,
      onDragEnd: () async {},
    );
  }
}

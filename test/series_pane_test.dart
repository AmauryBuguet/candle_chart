import 'package:candle_chart/candle_chart.dart';
import 'package:candle_chart/src/internal/indicator_render.dart';
import 'package:candle_chart/src/internal/pane_axis.dart';
import 'package:candle_chart/src/internal/timed_series.dart';
import 'package:candle_chart/src/painter/chart_painter.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

const _minute = 60000;

List<ChartSeriesPoint> _points(List<(int, double)> points) => [
  for (final (t, v) in points) ChartSeriesPoint(timestamp: t, value: v),
];

TimedSeries _series(List<ChartSeriesPoint> points, ChartSeriesKind kind) =>
    TimedSeries(points: points, color: Colors.teal, width: 1, kind: kind);

List<ChartCandle> _candles() {
  final start = DateTime.now().millisecondsSinceEpoch - 40 * _minute;
  return [
    for (var i = 0; i < 40; i++)
      ChartCandle(
        timestamp: start + i * _minute,
        endTimestamp: start + (i + 1) * _minute,
        open: 100,
        high: 101,
        low: 99,
        close: 100,
        volume: 1,
      ),
  ];
}

void main() {
  group('value at a time', () {
    final points = _points([(1000, 10), (2000, 20), (4000, -20)]);

    test('steps hold the last value until the next point', () {
      final steps = _series(points, ChartSeriesKind.steps);
      expect(timedValueAt(steps, 1000), 10);
      expect(timedValueAt(steps, 1999), 10);
      expect(timedValueAt(steps, 3000), 20);
      expect(timedValueAt(steps, 4000), -20);
    });

    test('a line runs straight from one point to the next', () {
      final line = _series(points, ChartSeriesKind.line);
      expect(timedValueAt(line, 1500), 15);
      expect(timedValueAt(line, 3000), 0);
      expect(timedValueAt(line, 2000), 20);
    });

    test('there is none before the first point or after the last', () {
      for (final kind in ChartSeriesKind.values) {
        expect(timedValueAt(_series(points, kind), 999), isNull);
        expect(timedValueAt(_series(points, kind), 4001), isNull);
        expect(timedValueAt(_series(const [], kind), 1000), isNull);
      }
    });
  });

  test('the points drawn in a window take in one either side', () {
    final points = _points([(0, 1), (10, 2), (20, 3), (30, 4), (40, 5)]);
    expect(visiblePoints(points, 15, 25), (1, 4));
    expect(visiblePoints(points, 10, 30), (0, 5));
    expect(visiblePoints(points, -50, -10), (0, 1));
    expect(visiblePoints(points, 50, 60), (4, 5));
  });

  group('pane axis', () {
    final points = _points([(0, 100), (10, 2), (20, 4), (30, -50)]);
    const window = TimeAxis(start: 12, end: 25);

    PriceAxis fit(ChartSeriesKind kind, {List<double> levels = const []}) => fitPaneAxis(
      render: IndicatorRender(timed: [_series(points, kind)], levels: levels),
      candles: const [],
      timeAxis: window,
    );

    test('steps fit the level coming into view and those within, not the next one', () {
      final axis = fit(ChartSeriesKind.steps);
      expect(axis.start, lessThan(2));
      expect(axis.end, greaterThan(4));
      expect(axis.end, lessThan(100));
    });

    test('a line fits what it draws at the window edges, not the points beyond them', () {
      final axis = fit(ChartSeriesKind.line);
      // At 12 the line is at 2.4, at 25 halfway from 4 to -50.
      expect(axis.start, allOf(lessThan(-23), greaterThan(-30)));
      expect(axis.end, allOf(greaterThan(4), lessThan(10)));
    });

    test('a series out of view, or with no points, leaves the default axis', () {
      for (final series in [
        _points([(0, 5), (5, 8)]),
        <ChartSeriesPoint>[],
      ]) {
        final axis = fitPaneAxis(
          render: IndicatorRender(timed: [_series(series, ChartSeriesKind.steps)], levels: [0]),
          candles: const [],
          timeAxis: window,
        );
        expect(axis, const PriceAxis());
      }
    });

    test('a zero line stays in view', () {
      final axis = fitPaneAxis(
        render: IndicatorRender(
          timed: [
            _series(_points([(0, 5), (20, 8)]), ChartSeriesKind.steps),
          ],
          levels: [0],
        ),
        candles: const [],
        timeAxis: window,
      );
      expect(axis.start, lessThanOrEqualTo(0));
    });
  });

  test('a series pane compares its points by identity', () {
    final points = _points([(0, 1)]);
    ChartSeriesPane pane(List<ChartSeriesPoint> points, Color color) => ChartSeriesPane(
      series: [ChartSeries(points: points, color: color)],
    );
    expect(pane(points, Colors.teal), pane(points, Colors.teal));
    expect(pane(points, Colors.teal).hashCode, pane(points, Colors.teal).hashCode);
    expect(pane(_points([(0, 1)]), Colors.teal), isNot(pane(points, Colors.teal)));
    expect(pane(points, Colors.red), isNot(pane(points, Colors.teal)));
  });

  testWidgets('a series pane is drawn by time under the price pane, its value marked at the crosshair', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1400, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    const color = Color(0xFF00897B);
    final candles = _candles();
    final start = candles.first.timestamp;
    // Irregular reads, off the candles' grid, through zero.
    final points = _points([
      for (var k = 0; k < 14; k++) (start + k * 3 * _minute + 17000, k.isEven ? -5.0 - k : 3.0 + k),
    ]);
    final controller = TradingChartController();
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: TradingChart(
            candles: candles,
            lines: const [],
            orderLines: const [],
            positions: const [],
            style: const ChartStyle(),
            indicators: [
              ChartSeriesPane(
                series: [ChartSeries(points: points, color: color, kind: ChartSeriesKind.steps)],
                zeroLine: true,
                label: 'Profit',
              ),
            ],
            interval: const Duration(minutes: 1),
            viewConfig: const ChartViewConfig(),
            viewResetKey: 'BTC',
            formatPrice: (price) => price.toStringAsFixed(1),
            onPointerDownInChart: (_, _, _, _) {},
            onPointerDownOutsideChart: () {},
            onDragUpdate: (_, _, _) => false,
            onDragEnd: () async {},
            controller: controller,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);

    final transform = controller.transform!;
    final pane = transform.panes.single;
    expect(pane.rect.top, greaterThan(transform.plotArea.top));
    final timeAxis = transform.timeAxis;
    for (final point in points) {
      if (point.timestamp < timeAxis.start || point.timestamp > timeAxis.end) continue;
      expect(point.value, inInclusiveRange(pane.axis.start, pane.axis.end));
    }
    expect(0, inInclusiveRange(pane.axis.start, pane.axis.end));

    final chart = find.byWidgetPredicate((w) => w is CustomPaint && w.painter is ChartPainter);
    expect(
      chart,
      paints
        ..something((method, args) => method == #drawPath && (args[1] as Paint).color.toARGB32() == color.toARGB32()),
    );

    // Over a candle the series covers, its value is marked on the series and in the gutter.
    final hovered = candles[20];
    final x = pane.rect.left + (hovered.timestamp - timeAxis.start) / timeAxis.range * pane.rect.width;
    await tester.sendEventToBinding(
      PointerHoverEvent(position: Offset(x, pane.rect.center.dy), kind: PointerDeviceKind.mouse),
    );
    await tester.pumpAndSettle();
    final value = timedValueAt(_series(points, ChartSeriesKind.steps), hovered.timestamp)!;
    final y = pane.rect.top + (1 - (value - pane.axis.start) / pane.axis.range) * pane.rect.height;
    expect(
      chart,
      paints..something((method, args) {
        if (method != #drawCircle || (args[2] as Paint).color.toARGB32() != color.toARGB32()) return false;
        final centre = args[0] as Offset;
        return (centre.dx - x).abs() < 1 && (centre.dy - y).abs() < 1e-6;
      }),
    );
    expect(
      chart,
      paints..something(
        (method, args) =>
            method == #drawRect &&
            (args[1] as Paint).color.toARGB32() == color.toARGB32() &&
            (args[0] as Rect).left > pane.rect.right &&
            ((args[0] as Rect).center.dy - y).abs() < 1,
      ),
    );
  });

  testWidgets('a series overlay is drawn over the candles in price units, without a pane', (tester) async {
    tester.view.physicalSize = const Size(1400, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    const color = Color(0xFFD9844A);
    final candles = _candles();
    final start = candles.first.timestamp;
    final points = _points([for (var k = 0; k < 40; k++) (start + k * _minute, 99.5 + (k % 3) * 0.5)]);
    final controller = TradingChartController();
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: TradingChart(
            candles: candles,
            lines: const [],
            orderLines: const [],
            positions: const [],
            style: const ChartStyle(),
            indicators: [
              ChartSeriesOverlay(
                series: [
                  ChartSeries(points: points, color: color),
                  ChartSeries(points: _points([(start, 100), (start + 30 * _minute, 101)]), color: Colors.pink),
                ],
              ),
            ],
            interval: const Duration(minutes: 1),
            viewConfig: const ChartViewConfig(),
            viewResetKey: 'BTC',
            formatPrice: (price) => price.toStringAsFixed(1),
            onPointerDownInChart: (_, _, _, _) {},
            onPointerDownOutsideChart: () {},
            onDragUpdate: (_, _, _) => false,
            onDragEnd: () async {},
            controller: controller,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(controller.transform!.panes, isEmpty);
    final chart = find.byWidgetPredicate((w) => w is CustomPaint && w.painter is ChartPainter);
    expect(
      chart,
      paints
        ..something((method, args) => method == #drawPath && (args[1] as Paint).color.toARGB32() == color.toARGB32())
        ..something(
          (method, args) => method == #drawPath && (args[1] as Paint).color.toARGB32() == Colors.pink.toARGB32(),
        ),
    );

    // A series of one point shows as a dot.
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: TradingChart(
            candles: candles,
            lines: const [],
            orderLines: const [],
            positions: const [],
            style: const ChartStyle(),
            indicators: [
              ChartSeriesOverlay(
                series: [
                  ChartSeries(points: _points([(start + 30 * _minute, 100)]), color: color),
                ],
              ),
            ],
            interval: const Duration(minutes: 1),
            viewConfig: const ChartViewConfig(),
            viewResetKey: 'BTC',
            formatPrice: (price) => price.toStringAsFixed(1),
            onPointerDownInChart: (_, _, _, _) {},
            onPointerDownOutsideChart: () {},
            onDragUpdate: (_, _, _) => false,
            onDragEnd: () async {},
            controller: controller,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(
      chart,
      paints
        ..something((method, args) => method == #drawCircle && (args[2] as Paint).color.toARGB32() == color.toARGB32()),
    );

    final points2 = _points([(start, 1)]);
    ChartSeriesOverlay overlay(List<ChartSeriesPoint> points) => ChartSeriesOverlay(
      series: [ChartSeries(points: points, color: color)],
    );
    expect(overlay(points2), overlay(points2));
    expect(overlay(_points([(start, 1)])), isNot(overlay(points2)));
  });
}

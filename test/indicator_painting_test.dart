import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:candle_chart/src/painter/chart_painter.dart';
import 'package:candle_chart/candle_chart.dart';

List<ChartCandle> _candles() {
  final start = DateTime.now().millisecondsSinceEpoch - 40 * 60000;
  return [
    for (var i = 0; i < 40; i++)
      ChartCandle(
        timestamp: start + i * 60000,
        endTimestamp: start + (i + 1) * 60000,
        open: 100.0 + i,
        high: 102.0 + i,
        low: 99.0 + i,
        close: 101.0 + i,
        volume: i.toDouble(),
      ),
  ];
}

Future<void> _pumpChart(
  WidgetTester tester,
  List<ChartIndicator> indicators, {
  List<ChartCandle>? candles,
  Duration interval = const Duration(minutes: 1),
  ChartStyle style = const ChartStyle(),
  List<ChartDrawing> drawings = const [],
}) async {
  await tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: TradingChart(
          candles: candles ?? _candles(),
          lines: const [],
          orderLines: const [],
          positions: const [],
          style: style,
          indicators: indicators,
          drawings: drawings,
          interval: interval,
          viewConfig: const ChartViewConfig(),
          viewResetKey: 'BTC',
          formatPrice: (price) => price.toStringAsFixed(1),
          onPointerDownInChart: (_, _, _, _) {},
          onPointerDownOutsideChart: () {},
          onDragUpdate: (_, _, _) => false,
          onDragEnd: () async {},
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('candles are painted over studies and unselected drawings, under the selected one', (tester) async {
    final chart = find.byWidgetPredicate((w) => w is CustomPaint && w.painter is ChartPainter);
    const study = Color(0xFF0000FF);
    const drawing = Color(0xFF00FF00);
    final candles = _candles();
    final line = ChartTrendLine(
      id: 1,
      points: [
        Coordinates(timestamp: candles[5].timestamp, price: 100),
        Coordinates(timestamp: candles[30].timestamp, price: 130),
      ],
      color: drawing,
    );
    final up = const ChartStyle().colors.upCandle;
    const ema = [ChartEma(period: 5, color: study)];
    // `line` fails on the first drawLine of another colour; this skips to the drawing's.
    bool drawingLine(Symbol method, List<dynamic> args) => method == #drawLine && (args[2] as Paint).color == drawing;

    await _pumpChart(tester, ema, candles: candles, drawings: [line]);
    expect(
      chart,
      paints
        ..path(color: study)
        ..something(drawingLine)
        ..rect(color: up),
    );
    expect(
      chart,
      isNot(
        paints
          ..rect(color: up)
          ..something(drawingLine),
      ),
    );

    await _pumpChart(tester, ema, candles: candles, drawings: [line.copyWith(selected: true)]);
    expect(
      chart,
      paints
        ..path(color: study)
        ..rect(color: up)
        ..something(drawingLine)
        ..circle(color: drawing),
    );
  });

  testWidgets('studies are painted in a translucent layer only below full opacity', (tester) async {
    final chart = find.byWidgetPredicate((w) => w is CustomPaint && w.painter is ChartPainter);
    const ema = [ChartEma(period: 5, color: Colors.blue)];
    final layer = paints..something((method, _) => method == #saveLayer);

    await _pumpChart(tester, ema);
    expect(chart, isNot(layer));

    await _pumpChart(tester, ema, style: const ChartStyle(studyOpacity: 0.4));
    expect(chart, layer);
  });

  testWidgets('the volume profile counts only candles in view, and is gone past the oldest', (tester) async {
    final chart = find.byWidgetPredicate((w) => w is CustomPaint && w.painter is ChartPainter);
    const bar = Color(0xFF0000FF);
    bool profileBar(Symbol method, List<dynamic> args) =>
        method == #drawRect && (args[1] as Paint).color.toARGB32() == bar.toARGB32();

    final candles = [
      for (final c in _candles())
        ChartCandle(
          timestamp: c.timestamp,
          endTimestamp: c.endTimestamp,
          open: c.open,
          high: c.high,
          low: c.low,
          close: c.close,
          volume: 1,
        ),
    ];
    await _pumpChart(tester, const [ChartVolumeProfile(color: bar, pocColor: Color(0xFFFF0000))], candles: candles);
    expect(chart, paints..something(profileBar));

    for (var i = 0; i < 20; i++) {
      await tester.dragFrom(tester.getCenter(chart), const Offset(300, 0));
      await tester.pumpAndSettle();
    }
    final painter = tester.widget<CustomPaint>(chart).painter! as ChartPainter;
    expect(painter.timeAxis.end, lessThan(candles.first.timestamp));
    expect(chart, isNot(paints..something(profileBar)));
  });

  testWidgets('the order book profile draws bids and asks translucent against its side', (tester) async {
    final chart = find.byWidgetPredicate((w) => w is CustomPaint && w.painter is ChartPainter);
    const bid = Color(0xFF00AA00);
    const ask = Color(0xFFAA0000);
    ChartOrderBookProfile book(ChartProfileSide side) => ChartOrderBookProfile(
      bids: const [ChartBookLevel(low: 110, high: 115, size: 10)],
      asks: const [ChartBookLevel(low: 120, high: 121, size: 5)],
      bidColor: bid,
      askColor: ask,
      side: side,
    );
    final width = tester.view.physicalSize.width / tester.view.devicePixelRatio;
    PaintPattern barIn(Color color, bool Function(Rect) where) => paints
      ..something((method, args) {
        if (method != #drawRect) return false;
        final paint = args[1] as Paint;
        return paint.color.toARGB32() == color.withValues(alpha: 0.4).toARGB32() && where(args[0] as Rect);
      });

    await _pumpChart(tester, [book(ChartProfileSide.left)]);
    expect(chart, barIn(bid, (r) => r.right < width * 0.4));
    expect(chart, barIn(ask, (r) => r.right < width * 0.4));

    await _pumpChart(tester, [book(ChartProfileSide.right)]);
    expect(chart, barIn(bid, (r) => r.left > width * 0.5));
    expect(chart, isNot(barIn(bid, (r) => r.right < width * 0.4)));
  });

  testWidgets('every overlay paints without error, including one longer than the data', (tester) async {
    await _pumpChart(tester, const [
      ChartSma(period: 5, color: Colors.blue),
      ChartEma(period: 5, color: Colors.blue),
      ChartEma(period: 100, color: Colors.red),
      ChartWma(period: 5, color: Colors.green),
      ChartVwap(color: Colors.orange),
      ChartBollinger(period: 20, deviation: 2, color: Colors.grey),
      ChartIchimoku(
        conversionColor: Colors.blue,
        baseColor: Colors.red,
        spanAColor: Colors.green,
        spanBColor: Colors.red,
        laggingColor: Colors.purple,
      ),
      ChartSuperTrend(upColor: Colors.green, downColor: Colors.red),
      ChartVolumeProfile(color: Colors.grey, pocColor: Colors.blue),
      ChartVolumeProfile(color: Colors.grey, pocColor: Colors.blue, side: ChartProfileSide.left),
      ChartOrderBookProfile(
        bids: [
          ChartBookLevel(low: 110, high: 115, size: 10),
          ChartBookLevel(low: 108, high: 108, size: 2),
          ChartBookLevel(low: 1, high: 1000, size: 50),
        ],
        asks: [ChartBookLevel(low: 120, high: 121, size: 5)],
        bidColor: Colors.green,
        askColor: null,
      ),
      ChartOrderBookProfile(bids: [], asks: [], bidColor: Colors.green, askColor: Colors.red),
      ChartPeriodLevels(
        period: ChartLevelPeriod.day,
        previousHighColor: Colors.green,
        previousLowColor: Colors.red,
        openColor: Colors.grey,
        highColor: Colors.blue,
        lowColor: Colors.orange,
      ),
      ChartSessions(asiaColor: Colors.amber, londonColor: Colors.blue, newYorkColor: Colors.purple),
    ]);
    expect(tester.takeException(), isNull);
  });

  testWidgets('day levels and session boxes paint with their labels over a week of hourly candles', (tester) async {
    const hour = Duration.millisecondsPerHour;
    final start =
        (DateTime.now().millisecondsSinceEpoch ~/ Duration.millisecondsPerDay - 7) * Duration.millisecondsPerDay;
    await _pumpChart(
      tester,
      const [
        ChartPeriodLevels(
          period: ChartLevelPeriod.day,
          previousHighColor: Colors.green,
          previousLowColor: Colors.red,
          openColor: Colors.grey,
          highColor: Colors.blue,
          lowColor: Colors.orange,
          previousHighLabel: 'PDH',
          previousLowLabel: 'PDL',
          openLabel: 'DO',
          highLabel: 'DH',
          lowLabel: 'DL',
        ),
        ChartSessions(
          asiaColor: Colors.amber,
          londonColor: Colors.blue,
          newYorkColor: Colors.purple,
          asiaLabel: 'Asia',
          londonLabel: 'London',
          newYorkLabel: 'New York',
        ),
      ],
      candles: [
        for (var i = 0; i < 7 * 24; i++)
          ChartCandle(
            timestamp: start + i * hour,
            endTimestamp: start + (i + 1) * hour,
            open: 100.0 + i % 24,
            high: 102.0 + i % 24,
            low: 99.0 + i % 24,
            close: 101.0 + i % 24,
            volume: 1,
          ),
      ],
      interval: const Duration(hours: 1),
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('every pane indicator gets a pane of its own under the price pane', (tester) async {
    final controller = TradingChartController();
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: TradingChart(
            candles: _candles(),
            lines: const [],
            orderLines: const [],
            positions: const [],
            style: const ChartStyle(),
            indicators: const [
              ChartVolume(),
              ChartRsi(color: Colors.blue),
              ChartMacd(macdColor: Colors.blue, signalColor: Colors.red, upColor: Colors.green, downColor: Colors.red),
              ChartStochastic(kColor: Colors.blue, dColor: Colors.red),
              ChartAtr(color: Colors.orange),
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
    expect(transform.panes, hasLength(5));
    // Panes stack under the price pane, top to bottom, none overlapping.
    var bottom = transform.plotArea.bottom;
    for (final pane in transform.panes) {
      expect(pane.rect.top, greaterThan(bottom));
      bottom = pane.rect.bottom;
    }
    expect(bottom, closeTo(transform.size.height - transform.margins.bottom, 1e-6));
    // A bounded oscillator keeps its fixed range whatever is visible.
    expect(transform.panes[1].axis, const PriceAxis(start: 0, end: 100));
  });

  testWidgets('a pane writes its label in its top-left corner', (tester) async {
    final chart = find.byWidgetPredicate((w) => w is CustomPaint && w.painter is ChartPainter);
    final controller = TradingChartController();
    Future<void> pump(String label) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: TradingChart(
              candles: _candles(),
              lines: const [],
              orderLines: const [],
              positions: const [],
              style: const ChartStyle(),
              indicators: [ChartRsi(color: Colors.blue, label: label)],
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
    }

    await pump('RSI 14');
    final corner = controller.transform!.panes.single.rect.topLeft + const Offset(6, 4);
    final label = paints
      ..something((method, args) => method == #drawParagraph && ((args[1] as Offset) - corner).distance < 1e-6);
    expect(chart, label);

    await pump('');
    expect(chart, isNot(label));

    // A pane shorter than a line of text leaves its label out.
    await tester.binding.setSurfaceSize(const Size(400, 80));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await pump('RSI 14');
    final small = controller.transform!.panes.single.rect;
    expect(small.height, lessThan(14));
    expect(
      chart,
      isNot(
        paints..something(
          (method, args) => method == #drawParagraph && (args[1] as Offset).dx == small.left + 6,
        ),
      ),
    );
  });

  testWidgets('a forecast draws its levels and bands past the last candle, and a line at each deadline', (
    tester,
  ) async {
    final chart = find.byWidgetPredicate((w) => w is CustomPaint && w.painter is ChartPainter);
    final candles = _candles();
    final now = candles.last.endTimestamp;
    const level = Color(0xFF00AA00);
    const band = Color(0x3300AAFF);
    const deadline = Color(0xFFAAAAAA);
    final forecast = ChartForecast(
      levels: [ChartForecastLevel(price: 120, start: candles.first.timestamp, end: now + 5 * 60000, color: level)],
      bands: [ChartForecastBand(low: 125, start: now, end: now + 5 * 60000, color: band)],
      deadlineColor: deadline,
    );
    // The band starts at the last candle's close, the level runs on as far.
    Rect? bandRect;

    await _pumpChart(tester, [forecast]);

    expect(
      chart,
      paints..something((method, args) {
        if (method != #drawRect || (args[1] as Paint).color.toARGB32() != band.toARGB32()) return false;
        bandRect = args[0] as Rect;
        // Open on top, it reaches the price pane's top, a few pixels down.
        return bandRect!.top < 20;
      }),
    );
    expect(
      chart,
      paints..something((method, args) {
        if (method != #drawLine || (args[2] as Paint).color.toARGB32() != level.toARGB32()) return false;
        return (args[1] as Offset).dx == bandRect!.right;
      }),
    );
    expect(
      chart,
      paints..something(
        (method, args) => method == #drawPoints && (args[2] as Paint).color.toARGB32() == deadline.toARGB32(),
      ),
    );
  });
}

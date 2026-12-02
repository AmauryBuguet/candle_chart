part of 'chart_indicator.dart';

/// A simple moving average of the closes.
class ChartSma extends ChartOverlay {
  const ChartSma({required this.period, required this.color}) : assert(period > 0);

  final int period;
  final Color color;

  @override
  List<Object> get props => [period, color];
}

/// An exponential moving average of the closes.
class ChartEma extends ChartOverlay {
  const ChartEma({required this.period, required this.color}) : assert(period > 0);

  final int period;
  final Color color;

  @override
  List<Object> get props => [period, color];
}

/// A weighted moving average of the closes, the latest close weighing most.
class ChartWma extends ChartOverlay {
  const ChartWma({required this.period, required this.color}) : assert(period > 0);

  final int period;
  final Color color;

  @override
  List<Object> get props => [period, color];
}

/// The volume-weighted average price since the start of the UTC day, reset
/// at every day boundary.
class ChartVwap extends ChartOverlay {
  const ChartVwap({required this.color});

  final Color color;

  @override
  List<Object> get props => [color];
}

/// Bollinger Bands: a simple moving average of the closes with a band on
/// each side at [deviation] standard deviations.
class ChartBollinger extends ChartOverlay {
  const ChartBollinger({required this.period, required this.deviation, required this.color})
    : assert(period > 1),
      assert(deviation > 0);

  final int period;
  final double deviation;
  final Color color;

  @override
  List<Object> get props => [period, deviation, color];
}

/// Ichimoku Kinko Hyo: conversion and base lines, the cloud between the two
/// leading spans drawn [displacement] candles ahead, and the lagging span
/// drawn as many behind. A line with no colour is not drawn, and the cloud
/// only with both spans.
class ChartIchimoku extends ChartOverlay {
  const ChartIchimoku({
    this.conversionPeriod = 9,
    this.basePeriod = 26,
    this.spanPeriod = 52,
    this.displacement = 26,
    required this.conversionColor,
    required this.baseColor,
    required this.spanAColor,
    required this.spanBColor,
    required this.laggingColor,
  }) : assert(conversionPeriod > 0 && basePeriod > 0 && spanPeriod > 0 && displacement >= 0);

  final int conversionPeriod;
  final int basePeriod;
  final int spanPeriod;
  final int displacement;
  final Color? conversionColor;
  final Color? baseColor;
  final Color? spanAColor;
  final Color? spanBColor;
  final Color? laggingColor;

  @override
  List<Object?> get props => [
    conversionPeriod,
    basePeriod,
    spanPeriod,
    displacement,
    conversionColor,
    baseColor,
    spanAColor,
    spanBColor,
    laggingColor,
  ];
}

/// SuperTrend: an ATR band that trails the price and flips side when the
/// close crosses it, drawn in [upColor] under a rising market and in
/// [downColor] over a falling one; a side with no colour is not drawn.
class ChartSuperTrend extends ChartOverlay {
  const ChartSuperTrend({
    this.period = 10,
    this.multiplier = 3,
    required this.upColor,
    required this.downColor,
  }) : assert(period > 0 && multiplier > 0);

  final int period;
  final double multiplier;
  final Color? upColor;
  final Color? downColor;

  @override
  List<Object?> get props => [period, multiplier, upColor, downColor];
}

/// The edge of the price pane a profile stands against.
enum ChartProfileSide { left, right }

/// The visible-range volume profile: the visible candles' volume binned by
/// price and drawn as a histogram against [side], the busiest bin (the point
/// of control) in [pocColor].
class ChartVolumeProfile extends ChartOverlay {
  const ChartVolumeProfile({required this.color, required this.pocColor, this.side = ChartProfileSide.right});

  final Color color;
  final Color pocColor;
  final ChartProfileSide side;

  @override
  List<Object> get props => [color, pocColor, side];
}

/// The size resting between [low] and [high], spread evenly across them.
class ChartBookLevel extends Equatable {
  const ChartBookLevel({required this.low, required this.high, required this.size}) : assert(high >= low);

  final double low;
  final double high;
  final double size;

  @override
  List<Object> get props => [low, high, size];
}

/// The order book as a profile: the size resting at each price, in the same
/// rows and width as [ChartVolumeProfile], against [side]. Bids and asks are
/// drawn translucent, so another profile on the same side shows through; a
/// null colour leaves that side out.
class ChartOrderBookProfile extends ChartOverlay {
  const ChartOrderBookProfile({
    required this.bids,
    required this.asks,
    required this.bidColor,
    required this.askColor,
    this.side = ChartProfileSide.right,
  });

  final List<ChartBookLevel> bids;
  final List<ChartBookLevel> asks;
  final Color? bidColor;
  final Color? askColor;
  final ChartProfileSide side;

  @override
  List<Object?> get props => [bids, asks, bidColor, askColor, side];
}

/// A price that holds from [start] to [end], in UTC milliseconds — a strike
/// with a deadline, say.
class ChartForecastLevel extends Equatable {
  const ChartForecastLevel({required this.price, required this.start, required this.end, required this.color})
    : assert(end > start);

  final double price;
  final int start;
  final int end;
  final Color color;

  @override
  List<Object> get props => [price, start, end, color];
}

/// A price range filled from [start] to [end]; a side left null reaches
/// that edge of the price pane.
class ChartForecastBand extends Equatable {
  const ChartForecastBand({this.low, this.high, required this.start, required this.end, required this.color})
    : assert(end > start),
      assert(low == null || high == null || high >= low);

  final double? low;
  final double? high;
  final int start;
  final int end;

  /// The fill, its alpha as the host wants the band to weigh.
  final Color color;

  @override
  List<Object?> get props => [low, high, start, end, color];
}

/// Levels and bands bounded in time, which may run ahead of the last candle
/// into the space on its right, and a dashed vertical line at each time one
/// of them ends, in [deadlineColor] when there is one. Bands go under the
/// levels. The chart writes no label: the host lays its own over the
/// chart's transform, where it can take a tap.
class ChartForecast extends ChartOverlay {
  const ChartForecast({this.levels = const [], this.bands = const [], this.deadlineColor});

  final List<ChartForecastLevel> levels;
  final List<ChartForecastBand> bands;
  final Color? deadlineColor;

  @override
  List<Object?> get props => [levels, bands, deadlineColor];
}

/// The calendar periods [ChartPeriodLevels] reads its levels from, in UTC:
/// a week starts on Monday.
enum ChartLevelPeriod {
  day(Duration(days: 1)),
  week(Duration(days: 7)),
  month(Duration(days: 28));

  const ChartLevelPeriod(this.shortest);

  /// The shortest such period: candles at least this long show no levels.
  final Duration shortest;

  /// The start of the period holding [timestamp], in UTC milliseconds.
  int startOf(int timestamp) {
    const dayMs = Duration.millisecondsPerDay;
    final day = timestamp - timestamp % dayMs;
    final date = DateTime.fromMillisecondsSinceEpoch(timestamp, isUtc: true);
    return switch (this) {
      ChartLevelPeriod.day => day,
      // The epoch fell on a Thursday, three days after a Monday.
      ChartLevelPeriod.week => day - ((day ~/ dayMs + 3) % 7) * dayMs,
      ChartLevelPeriod.month => DateTime.utc(date.year, date.month).millisecondsSinceEpoch,
    };
  }

  /// The start of the period after the one starting at [start].
  int nextStart(int start) => _shifted(start, 1);

  /// The start of the period before the one starting at [start].
  int previousStart(int start) => _shifted(start, -1);

  int _shifted(int start, int by) {
    final date = DateTime.fromMillisecondsSinceEpoch(start, isUtc: true);
    return switch (this) {
      ChartLevelPeriod.day => start + by * Duration.millisecondsPerDay,
      ChartLevelPeriod.week => start + by * 7 * Duration.millisecondsPerDay,
      ChartLevelPeriod.month => DateTime.utc(date.year, date.month + by).millisecondsSinceEpoch,
    };
  }
}

/// A period's open, high and low, as the host knows them: a day, week or
/// month it has from candles of its own, longer than the chart's.
class ChartPeriodRange extends Equatable {
  const ChartPeriodRange({required this.start, required this.open, required this.high, required this.low});

  /// When the period starts, as [ChartLevelPeriod.startOf] has it.
  final int start;
  final double open;
  final double high;
  final double low;

  @override
  List<Object> get props => [start, open, high, low];
}

/// The current [period]'s levels, drawn from its start to the last candle
/// with each label at the right end where it fits: the previous period's
/// high and low, the current one's open, and its high and low so far.
///
/// The host may pass the [previous] and [current] ranges, read from longer
/// candles, since the chart's may not reach back that far; the current one
/// is carried on by the candles since it was read. Without them, a level
/// is read off the candles where they cover its period. Nothing on candles
/// as long as the period; a level with no colour is not drawn.
class ChartPeriodLevels extends ChartOverlay {
  const ChartPeriodLevels({
    required this.period,
    required this.previousHighColor,
    required this.previousLowColor,
    required this.openColor,
    required this.highColor,
    required this.lowColor,
    this.previous,
    this.current,
    this.previousHighLabel = '',
    this.previousLowLabel = '',
    this.openLabel = '',
    this.highLabel = '',
    this.lowLabel = '',
  });

  final ChartLevelPeriod period;
  final ChartPeriodRange? previous;
  final ChartPeriodRange? current;
  final Color? previousHighColor;
  final Color? previousLowColor;
  final Color? openColor;
  final Color? highColor;
  final Color? lowColor;
  final String previousHighLabel;
  final String previousLowLabel;
  final String openLabel;
  final String highLabel;
  final String lowLabel;

  @override
  List<Object?> get props => [
    period,
    previous,
    current,
    previousHighColor,
    previousLowColor,
    openColor,
    highColor,
    lowColor,
    previousHighLabel,
    previousLowLabel,
    openLabel,
    highLabel,
    lowLabel,
  ];
}

/// The Asian, London and New York sessions, each a box from its open to
/// its close spanning its high and low, labelled in its top corner where
/// the label fits, on candles of an hour or less. Forex hours, daylight
/// saving included: Tokyo 9:00 to 18:00, London and New York 8:00 to 17:00,
/// local time, on weekdays. A session with no colour is not drawn.
class ChartSessions extends ChartOverlay {
  const ChartSessions({
    required this.asiaColor,
    required this.londonColor,
    required this.newYorkColor,
    this.asiaLabel = '',
    this.londonLabel = '',
    this.newYorkLabel = '',
  });

  final Color? asiaColor;
  final Color? londonColor;
  final Color? newYorkColor;
  final String asiaLabel;
  final String londonLabel;
  final String newYorkLabel;

  @override
  List<Object?> get props => [asiaColor, londonColor, newYorkColor, asiaLabel, londonLabel, newYorkLabel];
}

/// [series] the host supplies, drawn over the candles in price units, such
/// as levels computed elsewhere. They do not stretch the price axis.
class ChartSeriesOverlay extends ChartOverlay {
  const ChartSeriesOverlay({required this.series});

  final List<ChartSeries> series;

  @override
  List<Object> get props => [series];
}

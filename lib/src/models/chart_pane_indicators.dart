part of 'chart_indicator.dart';

/// Each candle's volume as a bar, in its candle's colour.
class ChartVolume extends ChartPaneIndicator {
  const ChartVolume({super.height = 0.15, super.label});

  @override
  List<Object> get props => [height, label];

  @override
  String formatValue(double value) => formatCompact(value);
}

/// The relative strength index of the closes, with guide lines at the
/// [oversold] and [overbought] levels.
class ChartRsi extends ChartPaneIndicator {
  const ChartRsi({
    this.period = 14,
    required this.color,
    this.overbought = 70,
    this.oversold = 30,
    super.height,
    super.label,
  }) : assert(period > 0);

  final int period;
  final Color color;
  final double overbought;
  final double oversold;

  @override
  List<Object> get props => [period, color, overbought, oversold, height, label];

  @override
  String formatValue(double value) => value.toStringAsFixed(0);
}

/// Moving average convergence/divergence: the difference of two EMAs, its
/// signal EMA, and their gap as a histogram. A line with no colour is not
/// drawn, nor the bars on a side with none.
class ChartMacd extends ChartPaneIndicator {
  const ChartMacd({
    this.fastPeriod = 12,
    this.slowPeriod = 26,
    this.signalPeriod = 9,
    required this.macdColor,
    required this.signalColor,
    required this.upColor,
    required this.downColor,
    super.height,
    super.label,
  }) : assert(fastPeriod > 0 && slowPeriod > fastPeriod && signalPeriod > 0);

  final int fastPeriod;
  final int slowPeriod;
  final int signalPeriod;
  final Color? macdColor;
  final Color? signalColor;
  final Color? upColor;
  final Color? downColor;

  @override
  List<Object?> get props => [
    fastPeriod,
    slowPeriod,
    signalPeriod,
    macdColor,
    signalColor,
    upColor,
    downColor,
    height,
    label,
  ];

  @override
  String formatValue(double value) => formatCompact(value);
}

/// The stochastic oscillator: where the close sits in the recent range (%K,
/// smoothed) and its moving average (%D), with guide lines at the
/// [oversold] and [overbought] levels. A line with no colour is not drawn.
class ChartStochastic extends ChartPaneIndicator {
  const ChartStochastic({
    this.kPeriod = 14,
    this.kSmoothing = 3,
    this.dPeriod = 3,
    required this.kColor,
    required this.dColor,
    this.overbought = 80,
    this.oversold = 20,
    super.height,
    super.label,
  }) : assert(kPeriod > 0 && kSmoothing > 0 && dPeriod > 0);

  final int kPeriod;
  final int kSmoothing;
  final int dPeriod;
  final Color? kColor;
  final Color? dColor;
  final double overbought;
  final double oversold;

  @override
  List<Object?> get props => [kPeriod, kSmoothing, dPeriod, kColor, dColor, overbought, oversold, height, label];

  @override
  String formatValue(double value) => value.toStringAsFixed(0);
}

/// Wilder's average true range: how far the price moves in a candle, gaps
/// from the previous close included, in price units.
class ChartAtr extends ChartPaneIndicator {
  const ChartAtr({this.period = 14, required this.color, super.height, super.label}) : assert(period > 0);

  final int period;
  final Color color;

  @override
  List<Object> get props => [period, color, height, label];

  @override
  String formatValue(double value) => formatCompact(value);
}

/// How a [ChartSeries] joins its points: straight from one to the next,
/// or level until the next, then up or down to it.
enum ChartSeriesKind { line, steps }

/// A value at a time, one point of a [ChartSeries].
class ChartSeriesPoint extends Equatable {
  const ChartSeriesPoint({required this.timestamp, required this.value});

  /// Milliseconds since the epoch, on the candles' clock.
  final int timestamp;
  final double value;

  @override
  List<Object> get props => [timestamp, value];
}

/// A series the host supplies rather than one computed from the candles,
/// such as an account's balance: [points] at whatever times they were taken,
/// in time order and finite, drawn against the chart's time axis. It runs
/// from its first point to its last: a level is not carried past the last
/// point, nor a value read at the crosshair there.
///
/// [points] is compared by identity, so the series is not walked on every
/// frame: pass a new list for new values, not the same list changed.
class ChartSeries extends Equatable {
  const ChartSeries({
    required this.points,
    required this.color,
    this.kind = ChartSeriesKind.line,
    this.width = 1.2,
  }) : assert(width > 0);

  final List<ChartSeriesPoint> points;
  final Color color;
  final ChartSeriesKind kind;
  final double width;

  @override
  List<Object> get props => [color, kind, width];

  @override
  bool operator ==(Object other) => super == other && other is ChartSeries && identical(other.points, points);

  @override
  int get hashCode => Object.hash(super.hashCode, identityHashCode(points));
}

/// [series] the host supplies, drawn together in a pane of their own.
class ChartSeriesPane extends ChartPaneIndicator {
  const ChartSeriesPane({required this.series, this.zeroLine = false, super.height, super.label});

  final List<ChartSeries> series;

  /// Whether a dashed line marks zero, which the pane's axis then keeps in view.
  final bool zeroLine;

  @override
  List<Object> get props => [series, zeroLine, height, label];

  @override
  String formatValue(double value) => formatCompact(value);
}

/// A short reading of a value whose scale is unknown in advance: thousands
/// and millions abbreviated, small values kept to a few significant digits.
String formatCompact(double value) {
  final magnitude = value.abs();
  if (magnitude >= 1e9) return '${(value / 1e9).toStringAsFixed(2)}B';
  if (magnitude >= 1e6) return '${(value / 1e6).toStringAsFixed(2)}M';
  if (magnitude >= 1e3) return '${(value / 1e3).toStringAsFixed(1)}K';
  if (magnitude >= 100) return value.toStringAsFixed(0);
  if (magnitude >= 1) return value.toStringAsFixed(2);
  if (magnitude == 0) return '0';
  return value.toStringAsPrecision(3);
}

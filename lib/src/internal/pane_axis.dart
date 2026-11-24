import 'dart:math';

import '../models/axis.dart';
import '../models/chart_candle.dart';
import 'candle_time.dart';
import 'indicator_render.dart';
import 'timed_series.dart';

/// The value axis of a pane: its fixed range when the indicator has one,
/// otherwise the visible values of its series, by candle or by time, with a
/// little room, and a histogram always keeping its zero line in view.
PriceAxis fitPaneAxis({
  required IndicatorRender render,
  required List<ChartCandle> candles,
  required TimeAxis timeAxis,
}) {
  final fixed = render.fixedRange;
  if (fixed != null) return PriceAxis(start: fixed.$1, end: fixed.$2);

  var low = double.infinity;
  var high = double.negativeInfinity;
  final first = firstCandleFrom(timeAxis.start, candles);
  if (first < candles.length) {
    final from = first > 0 ? first - 1 : 0;
    final last = firstCandleFrom(timeAxis.end, candles, from);
    for (final series in render.series) {
      for (var i = from; i < last; i++) {
        final shifted = i - series.offset;
        if (shifted < 0 || shifted >= series.values.length) continue;
        final value = series.values[shifted];
        if (value == null) continue;
        low = min(low, value);
        high = max(high, value);
      }
      if (series.kind == SeriesKind.histogram) {
        low = min(low, 0);
        high = max(high, 0);
      }
    }
  }
  var timedSeen = false;
  for (final series in render.timed) {
    final points = series.points;
    // What is drawn at the window's edges, and every point in between.
    final values = [
      ?timedValueAt(series, timeAxis.start),
      for (var i = firstPointFrom(timeAxis.start, points); i < firstPointFrom(timeAxis.end + 1, points); i++)
        points[i].value,
      ?timedValueAt(series, timeAxis.end),
    ];
    for (final value in values) {
      timedSeen = true;
      low = min(low, value);
      high = max(high, value);
    }
  }
  // Nothing in view: the default axis, not one fitted to the guide levels alone.
  if (first == candles.length && !timedSeen) return const PriceAxis();
  for (final level in render.levels) {
    low = min(low, level);
    high = max(high, level);
  }
  if (low == double.infinity) return const PriceAxis();
  var room = (high - low) * 0.1;
  if (room == 0) room = low.abs() * 0.01;
  if (room == 0) room = 1;
  // Bars grow from zero; an axis starting under it would float them.
  return PriceAxis(start: low == 0 ? 0 : low - room, end: high + room);
}

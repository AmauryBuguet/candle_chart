import 'dart:ui';

import '../models/chart_indicator.dart';
import 'indicator_render.dart';

/// The index of the first of [points] at or after [time], by bisection;
/// [points]' length when there is none.
int firstPointFrom(int time, List<ChartSeriesPoint> points) {
  var low = 0, high = points.length;
  while (low < high) {
    final mid = (low + high) ~/ 2;
    if (points[mid].timestamp < time) {
      low = mid + 1;
    } else {
      high = mid;
    }
  }
  return low;
}

/// The points to draw from [start] to [end]: those within, plus the one
/// either side, whose segments run into the window.
(int, int) visiblePoints(List<ChartSeriesPoint> points, int start, int end) {
  final from = firstPointFrom(start, points);
  final to = firstPointFrom(end + 1, points);
  return (from > 0 ? from - 1 : 0, to < points.length ? to + 1 : to);
}

/// The series' value at [time] as drawn: the last point's for steps, the
/// one between its neighbours for a line; none outside its first and last.
double? timedValueAt(TimedSeries series, int time) {
  final points = series.points;
  if (points.isEmpty || time < points.first.timestamp || time > points.last.timestamp) return null;
  final last = firstPointFrom(time + 1, points) - 1;
  final before = points[last];
  if (series.kind == ChartSeriesKind.steps || before.timestamp == time) return before.value;
  final after = points[last + 1];
  final t = (time - before.timestamp) / (after.timestamp - before.timestamp);
  return lerpDouble(before.value, after.value, t);
}

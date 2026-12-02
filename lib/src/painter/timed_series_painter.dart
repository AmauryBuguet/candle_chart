import 'package:flutter/painting.dart';

import '../internal/indicator_render.dart';
import '../internal/timed_series.dart';
import '../models/axis.dart';
import '../models/chart_indicator.dart';

/// Draws a host's series by time into one pane, clipped to it.
class TimedSeriesPainter {
  TimedSeriesPainter({
    required this.canvas,
    required this.rect,
    required this.timeAxis,
    required this.xForTime,
    required this.yForValue,
  });

  final Canvas canvas;
  final Rect rect;
  final TimeAxis timeAxis;
  final double Function(int timestamp) xForTime;
  final double Function(double value) yForValue;

  void draw(List<TimedSeries> series) {
    if (series.isEmpty) return;
    canvas.save();
    canvas.clipRect(rect);
    series.forEach(_draw);
    canvas.restore();
  }

  void _draw(TimedSeries series) {
    final points = series.points;
    final (from, to) = visiblePoints(points, timeAxis.start, timeAxis.end);
    if (to - from < 1) return;
    // A series of one point has no segment to stroke: it shows as a dot.
    if (points.length == 1) {
      final only = points.single;
      canvas.drawCircle(
        Offset(xForTime(only.timestamp), yForValue(only.value)),
        series.width + 1,
        Paint()..color = series.color,
      );
      return;
    }
    final path = Path()..moveTo(xForTime(points[from].timestamp), yForValue(points[from].value));
    for (var i = from + 1; i < to; i++) {
      final x = xForTime(points[i].timestamp);
      if (series.kind == ChartSeriesKind.steps) path.lineTo(x, yForValue(points[i - 1].value));
      path.lineTo(x, yForValue(points[i].value));
    }
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = series.width
        ..strokeJoin = StrokeJoin.round
        ..color = series.color,
    );
  }
}

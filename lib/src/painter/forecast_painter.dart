import 'dart:ui';

import '../models/chart_indicator.dart';
import 'dashes.dart';

/// Draws [ChartForecast]s into the price pane: bands, then levels, then a
/// dashed line at each deadline, all clipped to the pane. Times are mapped
/// as they are, so they reach past the last candle.
class ForecastPainter {
  ForecastPainter({required this.canvas, required this.rect, required this.xForTime, required this.yForValue});

  final Canvas canvas;
  final Rect rect;
  final double Function(int timestamp) xForTime;
  final double Function(double value) yForValue;

  void draw(ChartForecast forecast) {
    canvas.save();
    canvas.clipRect(rect);
    for (final band in forecast.bands) {
      final r = Rect.fromLTRB(
        xForTime(band.start),
        band.high == null ? rect.top : yForValue(band.high!),
        xForTime(band.end),
        band.low == null ? rect.bottom : yForValue(band.low!),
      );
      if (r.overlaps(rect)) canvas.drawRect(r, Paint()..color = band.color);
    }
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;
    for (final level in forecast.levels) {
      final y = yForValue(level.price);
      canvas.drawLine(Offset(xForTime(level.start), y), Offset(xForTime(level.end), y), paint..color = level.color);
    }
    final deadlineColor = forecast.deadlineColor;
    if (deadlineColor != null) {
      final deadlines = {for (final l in forecast.levels) l.end, for (final b in forecast.bands) b.end};
      for (final deadline in deadlines) {
        final x = xForTime(deadline);
        if (x < rect.left || x > rect.right) continue;
        drawDashedLine(
          canvas: canvas,
          p1: Offset(x, rect.top),
          p2: Offset(x, rect.bottom),
          pattern: const [4, 4],
          paint: Paint()
            ..strokeWidth = 1
            ..color = deadlineColor,
        );
      }
    }
    canvas.restore();
  }
}

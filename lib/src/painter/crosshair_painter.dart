import 'package:flutter/widgets.dart';

import '../internal/candle_time.dart';
import '../internal/chart_layout.dart';
import '../internal/drawing_geometry.dart';
import '../internal/indicator_render.dart';
import '../internal/price_scale.dart' as scale;
import '../internal/timed_series.dart';
import '../models/axis.dart';
import '../models/chart_candle.dart';
import '../models/chart_indicator.dart';
import '../models/chart_style.dart';
import 'axis_painter.dart';
import 'dashes.dart';

/// Draws the crosshair through every pane, snapped to the nearest candle in
/// time, with its time label under the panes, the value under the pointer
/// in the right gutter, and there too each host series' value at that time.
class CrosshairPainter {
  CrosshairPainter({
    required this.canvas,
    required this.projection,
    required this.layout,
    required this.style,
    required this.candles,
    required this.priceAxis,
    required this.timeAxis,
    required this.logScale,
    required this.armed,
    required this.formatPrice,
    required this.panes,
    this.paneTimed = const [],
    required this.paneAxes,
  });

  final Canvas canvas;

  /// The price pane's mapping.
  final DrawingProjection projection;
  final ChartLayout layout;
  final ChartStyle style;
  final List<ChartCandle> candles;
  final PriceAxis priceAxis;
  final TimeAxis timeAxis;
  final bool logScale;

  /// Whether a tool is in hand, the crosshair then in its own colour.
  final bool armed;
  final String Function(double price) formatPrice;
  final List<ChartPaneIndicator> panes;

  /// Each pane's series by time, whose value at the crosshair is marked.
  final List<List<TimedSeries>> paneTimed;
  final List<PriceAxis> paneAxes;

  /// Draws the crosshair and its axis-aligned labels.
  void draw(Offset position, String dateFormat) {
    final chartRect = projection.rect;
    final backgroundPaint = Paint()..color = style.colors.crosshairLabelBackground;
    final paint = Paint()
      ..color = armed ? style.colors.cursor : style.colors.crosshair
      ..style = PaintingStyle.stroke
      ..strokeWidth = armed ? 0.8 : 0.6;

    var time = projection.timeForX(position.dx);
    if (candles.isNotEmpty) time = nearestCandleTime(time, candles);
    final dx = projection.xForTime(time);

    drawDashedLine(
      canvas: canvas,
      p1: Offset(chartRect.left, position.dy),
      p2: Offset(chartRect.right, position.dy),
      pattern: [10.0, 10.0],
      paint: paint,
    );
    drawDashedLine(
      canvas: canvas,
      p1: Offset(dx, layout.plotTop),
      p2: Offset(dx, layout.plotBottom),
      pattern: [10.0, 10.0],
      paint: paint,
    );

    // Draw time label
    final ms = projection.timeForX(dx);
    final timeMs = DateTime.fromMillisecondsSinceEpoch(ms);
    final timeText = formatTimeLabel(timeMs, dateFormat, style);
    final timePainter = TextPainter(
      text: TextSpan(
        text: timeText,
        style: style.labelStyle.textStyle.copyWith(color: style.colors.crosshairLabelText),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    final timeRect = Rect.fromLTWH(
      dx - timePainter.width / 2 - style.labelStyle.padding,
      layout.plotBottom + style.labelStyle.labelMargin - style.labelStyle.padding,
      timePainter.width + style.labelStyle.padding * 2,
      timePainter.height + style.labelStyle.padding * 2,
    );
    canvas.drawRect(timeRect, backgroundPaint);
    timePainter.paint(canvas, Offset(dx - timePainter.width / 2, layout.plotBottom + style.labelStyle.labelMargin));

    // Read at the snapped time, so the value is the one drawn under the line.
    for (var i = 0; i < paneTimed.length; i++) {
      for (final series in paneTimed[i]) {
        _drawTimedValue(series, time, i);
      }
    }

    // The value under the pointer, in whichever pane it is in.
    final paneIndex = layout.paneAt(position);
    final String priceText;
    if (paneIndex == null) {
      priceText = formatPrice(projection.priceForY(position.dy));
    } else {
      final axis = paneAxes[paneIndex];
      // A pane's axis is linear, unless it is the very price axis object.
      final value = scale.priceForY(
        position.dy,
        axis,
        layout.paneRects[paneIndex],
        logScale: logScale && identical(axis, priceAxis),
      );
      priceText = panes[paneIndex].formatValue(value);
    }
    final pricePainter = TextPainter(
      text: TextSpan(
        text: priceText,
        style: style.labelStyle.textStyle.copyWith(color: style.colors.crosshairLabelText),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    final priceRect = Rect.fromLTWH(
      chartRect.right + style.labelStyle.labelMargin - style.labelStyle.padding,
      position.dy - pricePainter.height / 2 - style.labelStyle.padding,
      pricePainter.width + style.labelStyle.padding * 2,
      pricePainter.height + style.labelStyle.padding * 2,
    );
    canvas.drawRect(priceRect, backgroundPaint);
    pricePainter.paint(
      canvas,
      Offset(chartRect.right + style.labelStyle.labelMargin, position.dy - pricePainter.height / 2),
    );
  }

  /// A dot where the crosshair meets the series, and its value in the right
  /// gutter on the series' colour.
  void _drawTimedValue(TimedSeries series, int time, int paneIndex) {
    final value = timedValueAt(series, time);
    final axis = paneAxes[paneIndex];
    if (value == null || value < axis.start || value > axis.end) return;
    final rect = layout.paneRects[paneIndex];
    final y = rect.top + (1 - (value - axis.start) / axis.range) * rect.height;
    canvas.drawCircle(Offset(projection.xForTime(time), y), 3, Paint()..color = series.color);

    final labelStyle = style.labelStyle;
    // The series' colour is the host's: the text takes whichever tone reads on it.
    final textColor = series.color.computeLuminance() > 0.4 ? const Color(0xFF000000) : const Color(0xFFFFFFFF);
    final text = TextPainter(
      text: TextSpan(
        text: panes[paneIndex].formatValue(value),
        style: labelStyle.textStyle.copyWith(color: textColor),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    final left = rect.right + labelStyle.labelMargin;
    canvas.drawRect(
      Rect.fromLTWH(
        left - labelStyle.padding,
        y - text.height / 2 - labelStyle.padding,
        text.width + labelStyle.padding * 2,
        text.height + labelStyle.padding * 2,
      ),
      Paint()..color = series.color,
    );
    text.paint(canvas, Offset(left, y - text.height / 2));
  }
}

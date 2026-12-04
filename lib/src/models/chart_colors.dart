import 'package:equatable/equatable.dart';
import 'package:flutter/widgets.dart';

import 'chart_drawing.dart';

/// Defines the color scheme used in the chart. All fields default to a
/// neutral palette; hosts should normally supply their own theme colors.
class ChartColors extends Equatable {
  /// Creates a new instance of [ChartColors].
  const ChartColors({
    this.background = const Color(0x00000000),
    this.upCandle = const Color(0xB3FFFFFF),
    this.downCandle = const Color(0xFFFF5252),
    this.doji = const Color(0xFF448AFF),
    this.crosshair = const Color(0xB3FFFFFF),
    this.crosshairLabelBackground = const Color(0xFF607D8B),
    this.crosshairLabelText = const Color(0xFFFFFFFF),
    this.cursor = const Color(0xFFFFFFFF),
    this.grid = const Color(0xB3FFFFFF),
    this.positionProfit = const Color(0xFF4CAF50),
    this.positionLoss = const Color(0xFFF44336),
    this.line = const Color(0xB3FFFFFF),
    this.drawing = const Color(0xFF448AFF),
    this.fibLevels = const [],
  });

  /// Background color of the chart.
  final Color background;

  /// Color of an up (bullish) candlestick.
  final Color upCandle;

  /// Color of a down (bearish) candlestick.
  final Color downCandle;

  /// Color of a doji candlestick.
  final Color doji;

  /// Color of the crosshair lines, if enabled.
  final Color crosshair;

  /// Background color of the crosshair's time/price labels.
  final Color crosshairLabelBackground;

  /// Text color of the crosshair's time/price labels.
  final Color crosshairLabelText;

  /// Color of the crosshair with a tool in hand — the cursor it is aimed
  /// with on a phone — drawn thicker than the idle crosshair so the two tell
  /// apart.
  final Color cursor;

  /// Color of the grid lines.
  final Color grid;

  /// Color used for the winning-side position overlay.
  final Color positionProfit;

  /// Color used for the losing-side position overlay.
  final Color positionLoss;

  /// The price line when the chart type is `ChartType.line`.
  final Color line;

  /// The colour a drawing is created in.
  final Color drawing;

  /// The colour a new Fibonacci drawing's level of each ratio is created
  /// in, the same in a retracement and an extension; a level whose ratio is
  /// not here takes the drawing's.
  final List<ChartFibLevel> fibLevels;

  /// Returns a copy of these colours with the given ones replaced.
  ChartColors copyWith({
    Color? background,
    Color? upCandle,
    Color? downCandle,
    Color? doji,
    Color? crosshair,
    Color? crosshairLabelBackground,
    Color? crosshairLabelText,
    Color? cursor,
    Color? grid,
    Color? positionProfit,
    Color? positionLoss,
    Color? line,
    Color? drawing,
    List<ChartFibLevel>? fibLevels,
  }) {
    return ChartColors(
      background: background ?? this.background,
      upCandle: upCandle ?? this.upCandle,
      downCandle: downCandle ?? this.downCandle,
      doji: doji ?? this.doji,
      crosshair: crosshair ?? this.crosshair,
      crosshairLabelBackground: crosshairLabelBackground ?? this.crosshairLabelBackground,
      crosshairLabelText: crosshairLabelText ?? this.crosshairLabelText,
      cursor: cursor ?? this.cursor,
      grid: grid ?? this.grid,
      positionProfit: positionProfit ?? this.positionProfit,
      positionLoss: positionLoss ?? this.positionLoss,
      line: line ?? this.line,
      drawing: drawing ?? this.drawing,
      fibLevels: fibLevels ?? this.fibLevels,
    );
  }

  @override
  List<Object> get props => [
    fibLevels,
    background,
    upCandle,
    downCandle,
    doji,
    crosshair,
    crosshairLabelBackground,
    crosshairLabelText,
    cursor,
    grid,
    positionProfit,
    positionLoss,
    line,
    drawing,
  ];
}

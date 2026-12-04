import 'package:candle_chart/candle_chart.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('copyWith replaces only the colours given', () {
    const base = ChartColors(upCandle: Color(0xFF000001), grid: Color(0xFF000002));
    final copy = base.copyWith(background: const Color(0xFF000003));
    expect(copy.background, const Color(0xFF000003));
    expect(copy.upCandle, base.upCandle);
    expect(copy.grid, base.grid);
    expect(copy, base.copyWith(background: const Color(0xFF000003)));
  });
}

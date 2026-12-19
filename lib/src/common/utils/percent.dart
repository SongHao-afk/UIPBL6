/// Same rounding as the backend's explanation text, so one score never shows as two numbers.
String formatPercent(double value) {
  final percent = value * 100;
  if (percent < .01) return 'dưới 0,01%';
  if (percent > 99.99) return 'trên 99,99%';
  final digits = percent < 1 || percent > 99 ? 2 : 0;
  return '${percent.toStringAsFixed(digits).replaceAll('.', ',')}%';
}

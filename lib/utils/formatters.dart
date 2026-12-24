/// Shortens large amounts without rounding: 1125 is 1.125K, not 1.1K, since
/// players bet exactly what is shown.
String formatChips(int amount) {
  if (amount >= 1000000 && amount % 1000 == 0) return '${_shorten(amount, 1000000)}M';
  if (amount >= 1000) return '${_shorten(amount, 1000)}K';
  return amount.toString();
}

String _shorten(int amount, int unit) =>
    (amount / unit).toStringAsFixed(3).replaceFirst(RegExp(r'\.?0+$'), '');

String formatDuration(int totalMinutes) {
  final h = totalMinutes ~/ 60;
  final m = totalMinutes % 60;
  if (h > 0) return m > 0 ? '${h}h ${m}m' : '${h}h';
  return '${m}m';
}

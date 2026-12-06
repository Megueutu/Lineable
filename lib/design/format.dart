/// Short relative time in pt-BR for list metadata: `agora`, `5 min`, `2h`,
/// `ontem`, `3d`, `12/05`, `12/05/25`.
String relativeTime(DateTime time, {DateTime? now}) {
  final current = now ?? DateTime.now();
  final diff = current.difference(time);
  if (diff.inMinutes < 1) return 'agora';
  if (diff.inMinutes < 60) return '${diff.inMinutes} min';
  if (diff.inHours < 24) return '${diff.inHours}h';
  final today = DateTime(current.year, current.month, current.day);
  final day = DateTime(time.year, time.month, time.day);
  final days = today.difference(day).inDays;
  if (days == 1) return 'ontem';
  if (days < 7) return '${days}d';
  String two(int v) => v.toString().padLeft(2, '0');
  final date = '${two(time.day)}/${two(time.month)}';
  return time.year == current.year ? date : '$date/${two(time.year % 100)}';
}

/// `1 nota` / `3 notas`.
String plural(int count, String singular, String pluralForm) =>
    '$count ${count == 1 ? singular : pluralForm}';

/// Stable (cross-run) hash of a string, for deterministic visuals.
int stableHash(String value) {
  var hash = 0x811C9DC5;
  for (final unit in value.codeUnits) {
    hash = ((hash ^ unit) * 0x01000193) & 0x7FFFFFFF;
  }
  return hash;
}

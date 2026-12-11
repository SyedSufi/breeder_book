// Pure Dart helpers (no Flutter imports, so they are easy to unit test).

String cap(String s) => s.isEmpty ? s : s[0].toUpperCase() + s.substring(1);

String toIso(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

String todayIso() => toIso(DateTime.now());

DateTime? parseIso(String? s) {
  if (s == null || s.isEmpty) return null;
  return DateTime.tryParse(s);
}

const List<String> _months = [
  'Jan',
  'Feb',
  'Mar',
  'Apr',
  'May',
  'Jun',
  'Jul',
  'Aug',
  'Sep',
  'Oct',
  'Nov',
  'Dec',
];

/// "2024-03-05" -> "5 Mar 2024". Returns "-" when empty/invalid.
String showDate(String? iso) {
  final d = parseIso(iso);
  if (d == null) return '-';
  return '${d.day} ${_months[d.month - 1]} ${d.year}';
}

/// Short age text from a hatch date: "20d", "5m", "2y 3m". Empty if unknown.
String ageText(String? hatchIso, {DateTime? now}) {
  final h = parseIso(hatchIso);
  if (h == null) return '';
  final n = now ?? DateTime.now();
  if (n.isBefore(h)) return '';
  var months = (n.year - h.year) * 12 + (n.month - h.month);
  if (n.day < h.day) months -= 1;
  if (months >= 12) {
    final y = months ~/ 12;
    final r = months % 12;
    return r == 0 ? '${y}y' : '${y}y ${r}m';
  }
  if (months >= 1) return '${months}m';
  return '${n.difference(h).inDays}d';
}

/// Whole percent of eggs that hatched; null when there are no eggs.
int? hatchRatePercent(int hatched, int totalEggs) =>
    totalEggs <= 0 ? null : (hatched * 100 / totalEggs).round();

/// Days from today (date only) until [dueIso]; negative if overdue; null if unknown.
int? daysUntil(String? dueIso, {DateTime? now}) {
  final d = parseIso(dueIso);
  if (d == null) return null;
  final n = now ?? DateTime.now();
  return DateTime(d.year, d.month, d.day)
      .difference(DateTime(n.year, n.month, n.day))
      .inDays;
}

/// True when an egg is due today, overdue, or within [withinDays] days.
bool isDueSoon(String? dueIso, {int withinDays = 3, DateTime? now}) {
  final days = daysUntil(dueIso, now: now);
  return days != null && days <= withinDays;
}

final RegExp _emailRe = RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]{2,}$');

bool isValidEmail(String s) => _emailRe.hasMatch(s.trim());

/// Minimum length only; Supabase enforces its own policy server-side.
const int kMinPasswordLength = 8;

/// Age as written in the design: "20 d", "9 mo 4 d", "1 yr 2 mo".
/// Empty if the hatch date is unknown or in the future.
String ageLabel(String? hatchIso, {DateTime? now}) {
  final h = parseIso(hatchIso);
  if (h == null) return '';
  final n = now ?? DateTime.now();
  if (n.isBefore(h)) return '';
  var months = (n.year - h.year) * 12 + (n.month - h.month);
  if (n.day < h.day) months -= 1;
  if (months >= 12) {
    final y = months ~/ 12;
    final r = months % 12;
    return r == 0 ? '$y yr' : '$y yr $r mo';
  }
  final afterMonths = DateTime(h.year, h.month + months, h.day);
  final days = n.difference(afterMonths).inDays;
  if (months >= 1) return days == 0 ? '$months mo' : '$months mo $days d';
  return '${n.difference(h).inDays} d';
}

/// "16 Oct" (no year), for captions like "age on 16 Oct".
String shortDay(DateTime d) => '${d.day} ${_months[d.month - 1]}';

import '../models/academic/student_performance.dart';
import '../theme/app_colors.dart';

export '../models/academic/student_performance.dart'
    show kMinimumAttendance, kMinimumGrade;

const _shortMonths = [
  'jan',
  'fev',
  'mar',
  'abr',
  'mai',
  'jun',
  'jul',
  'ago',
  'set',
  'out',
  'nov',
  'dez',
];

/// Data curta (ex.: "05 dez").
String formatShortDate(DateTime date) =>
    '${date.day.toString().padLeft(2, '0')} ${_shortMonths[date.month - 1]}';

/// Data completa (ex.: "05/12/2026").
String formatDate(DateTime date) =>
    '${date.day.toString().padLeft(2, '0')}/'
    '${date.month.toString().padLeft(2, '0')}/${date.year}';

/// Distância relativa em dias (ex.: "Hoje", "em 3 dias", "há 2 dias").
String relativeDays(DateTime date, DateTime now) {
  final a = DateTime(date.year, date.month, date.day);
  final b = DateTime(now.year, now.month, now.day);
  final days = a.difference(b).inDays;
  if (days == 0) return 'Hoje';
  if (days == 1) return 'Amanhã';
  if (days == -1) return 'Ontem';
  return days > 0 ? 'em $days dias' : 'há ${-days} dias';
}

String formatPercent(double value) => '${value.round()}%';

/// Nota com uma casa decimal e vírgula (ex.: "7,5").
String formatGrade(double value) =>
    value.toStringAsFixed(1).replaceAll('.', ',');

AppTone attendanceTone(double? rate) {
  if (rate == null) return AppTone.neutral;
  if (rate < kMinimumAttendance) return AppTone.danger;
  if (rate < 85) return AppTone.warning;
  return AppTone.success;
}

AppTone gradeTone(double? grade) {
  if (grade == null) return AppTone.neutral;
  if (grade < kMinimumGrade) return AppTone.danger;
  if (grade < 7) return AppTone.warning;
  return AppTone.success;
}

import '../../l10n/app_localizations.dart';

/// Human-friendly relative timestamps without pulling in a localization
/// dependency. The UI is English-only.
class RelativeTime {
  const RelativeTime._();

  static String short(DateTime? time, {DateTime? now}) {
    if (time == null) return '';
    final reference = now ?? DateTime.now();
    final difference = reference.difference(time);
    if (difference.isNegative || difference.inMinutes < 1) return 'now';
    if (difference.inHours < 1) return '${difference.inMinutes}m';
    if (difference.inDays < 1) return '${difference.inHours}h';
    if (difference.inDays < 30) return '${difference.inDays}d';
    if (difference.inDays < 365) return '${difference.inDays ~/ 30}mo';
    return '${difference.inDays ~/ 365}y';
  }

  static String long(DateTime? time, {DateTime? now}) {
    if (time == null) return '';
    final reference = now ?? DateTime.now();
    final difference = reference.difference(time);
    if (difference.isNegative || difference.inMinutes < 1) return l.timeJustNow;
    if (difference.inHours < 1) {
      final minutes = difference.inMinutes;
      return '$minutes ${minutes == 1 ? 'minute' : 'minutes'} ago';
    }
    if (difference.inDays < 1) {
      final hours = difference.inHours;
      return '$hours ${hours == 1 ? 'hour' : 'hours'} ago';
    }
    if (difference.inDays < 30) {
      final days = difference.inDays;
      return '$days ${days == 1 ? 'day' : 'days'} ago';
    }
    if (difference.inDays < 365) {
      final months = difference.inDays ~/ 30;
      return '$months ${months == 1 ? 'month' : 'months'} ago';
    }
    final years = difference.inDays ~/ 365;
    return '$years ${years == 1 ? 'year' : 'years'} ago';
  }

  static String compactCount(int value) {
    if (value < 1000) return '$value';
    if (value < 1000000) {
      final thousands = value / 1000;
      return thousands >= 10
          ? '${thousands.round()}k'
          : '${thousands.toStringAsFixed(1)}k';
    }
    final millions = value / 1000000;
    return millions >= 10
        ? '${millions.round()}m'
        : '${millions.toStringAsFixed(1)}m';
  }

  /// Localized long-form relative time ("3 hours ago" style).
  static String longLocalized(AppLocalizations l, DateTime? time) {
    if (time == null) return '';
    final diff = DateTime.now().difference(time);
    if (diff.isNegative || diff.inSeconds < 60) return l.timeJustNow;
    if (diff.inMinutes < 60) return l.timeMinutesAgo(diff.inMinutes);
    if (diff.inHours < 24) return l.timeHoursAgo(diff.inHours);
    if (diff.inDays < 30) return l.timeDaysAgo(diff.inDays);
    if (diff.inDays < 365) return l.timeMonthsAgo(diff.inDays ~/ 30);
    return l.timeYearsAgo(diff.inDays ~/ 365);
  }
}

import 'package:intl/intl.dart';

class AtelierFormatters057 {
  AtelierFormatters057._();

  static String readableSize(int bytes) {
    if (bytes <= 0) return '0 KB';
    if (bytes < 1024) return '$bytes B';
    final kb = bytes / 1024.0;
    if (kb < 1024) return '${kb.toStringAsFixed(1)} KB';
    return '${(kb / 1024.0).toStringAsFixed(2)} MB';
  }

  static String calendarDate(DateTime dt) =>
      DateFormat('MMM d, yyyy').format(dt);

  static String fullTimestamp(DateTime dt) =>
      DateFormat('MMM d, yyyy • h:mm a').format(dt);

  static String friendlyAgo(DateTime? dt) {
    if (dt == null) return 'Not opened yet';
    final delta = DateTime.now().difference(dt);
    if (delta.inMinutes < 1) return 'Moments ago';
    if (delta.inMinutes < 60) return '${delta.inMinutes} min ago';
    if (delta.inHours < 24) return '${delta.inHours} hr ago';
    if (delta.inDays < 7) return '${delta.inDays}d ago';
    return calendarDate(dt);
  }
}

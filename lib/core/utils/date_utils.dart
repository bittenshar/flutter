import 'package:intl/intl.dart';

String formatDateTime(DateTime? dateTime) {
  if (dateTime == null) return 'Never';
  return DateFormat('MMM d, y HH:mm').format(dateTime);
}

String formatDate(DateTime? date) {
  if (date == null) return 'N/A';
  return DateFormat('MMM d, y').format(date);
}

String formatTime(DateTime? time) {
  if (time == null) return 'N/A';
  return DateFormat('HH:mm').format(time);
}

String formatDuration(Duration? duration) {
  if (duration == null) return 'N/A';
  final hours = duration.inHours;
  final minutes = duration.inMinutes % 60;
  return '${hours}h ${minutes}m';
}

String formatTimeAgo(DateTime? dateTime) {
  if (dateTime == null) return 'N/A';
  final now = DateTime.now();
  final difference = now.difference(dateTime);

  if (difference.inDays > 365) {
    return '${(difference.inDays / 365).floor()}y ago';
  } else if (difference.inDays > 30) {
    return '${(difference.inDays / 30).floor()}mo ago';
  } else if (difference.inDays > 0) {
    return '${difference.inDays}d ago';
  } else if (difference.inHours > 0) {
    return '${difference.inHours}h ago';
  } else if (difference.inMinutes > 0) {
    return '${difference.inMinutes}m ago';
  } else {
    return 'just now';
  }
}

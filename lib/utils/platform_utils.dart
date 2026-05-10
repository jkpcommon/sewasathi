import 'dart:io' show Platform;
import 'package:flutter/foundation.dart' show kIsWeb;

/// Check if app is running on desktop or web
bool isDesktopOrWeb() {
  if (kIsWeb) {
    return true; // Web platform
  }
  try {
    // Check for Windows, macOS, or Linux
    return Platform.isWindows || Platform.isMacOS || Platform.isLinux;
  } catch (_) {
    // If Platform throws exception, assume mobile
    return false;
  }
}

/// Check if app is running on mobile (Android or iOS)
bool isMobile() {
  if (kIsWeb) {
    return false;
  }
  try {
    return Platform.isAndroid || Platform.isIOS;
  } catch (_) {
    return false;
  }
}

/// Get formatted date string (DD-MM-YY format)
String formatDate(DateTime? date) {
  if (date == null) return '-';
  final year = date.year.toString().substring(2); // Get last 2 digits of year
  return '${date.day.toString().padLeft(2, '0')}-${date.month.toString().padLeft(2, '0')}-$year';
}

/// Get formatted datetime string
String formatDateTime(DateTime? dateTime) {
  if (dateTime == null) return '-';
  final date = formatDate(dateTime);
  final time =
      '${dateTime.hour.toString().padLeft(2, '0')}:${dateTime.minute.toString().padLeft(2, '0')}';
  return '$date $time';
}

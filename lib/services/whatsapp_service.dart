import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../models/task_model.dart';

class WhatsAppService {
  /// Share task details on WhatsApp
  /// Copies the task details to clipboard
  static Future<void> shareTaskOnWhatsApp({
    required Task task,
    required String phoneNumber,
  }) async {
    try {
      // Validate phone number
      if (phoneNumber.isEmpty) {
        throw Exception('Phone number is required');
      }

      // Format the message
      final message = _formatTaskMessage(task);

      // Copy to clipboard
      await Clipboard.setData(ClipboardData(text: message));

      // Format phone for reference
      final formattedPhone = _formatPhoneNumber(phoneNumber);
      debugPrint('[WhatsApp] Phone: $phoneNumber -> $formattedPhone');
      debugPrint('[WhatsApp] Message copied to clipboard');
      debugPrint('[WhatsApp] Message: $message');
    } catch (e) {
      debugPrint('[WhatsApp] Error: $e');
      rethrow;
    }
  }

  /// Share asset details on WhatsApp
  /// Copies the asset details to clipboard
  static Future<void> shareAssetOnWhatsApp({
    required String assetName,
    required String assetId,
    required String phoneNumber,
  }) async {
    try {
      if (phoneNumber.isEmpty) {
        throw Exception('Phone number is required');
      }

      final message = _formatAssetMessage(assetName, assetId);

      // Copy to clipboard
      await Clipboard.setData(ClipboardData(text: message));

      // Format phone for reference
      final formattedPhone = _formatPhoneNumber(phoneNumber);
      debugPrint('[WhatsApp] Phone: $phoneNumber -> $formattedPhone');
      debugPrint('[WhatsApp] Asset message copied to clipboard');
      debugPrint('[WhatsApp] Message: $message');
    } catch (e) {
      debugPrint('[WhatsApp] Error: $e');
      rethrow;
    }
  }

  /// Format task message for WhatsApp
  static String _formatTaskMessage(Task task) {
    final buffer = StringBuffer();
    buffer.write('Task: ${task.taskName}');
    if (task.userName.isNotEmpty) {
      buffer.write(' Assigned to ${task.userName}');
    }
    buffer.writeln('.');
    if (task.priority.isNotEmpty) {
      buffer.writeln('Priority: ${task.priority}');
    }
    if (task.statusProgress.isNotEmpty) {
      buffer.writeln('Status: ${task.statusProgress}');
    }
    if (task.dateStart != null) {
      buffer.writeln(
        'Start Date: ${task.dateStart!.year}-${task.dateStart!.month.toString().padLeft(2, '0')}-${task.dateStart!.day.toString().padLeft(2, '0')}',
      );
    }
    if (task.dateEnd != null) {
      buffer.writeln(
        'End Date: ${task.dateEnd!.year}-${task.dateEnd!.month.toString().padLeft(2, '0')}-${task.dateEnd!.day.toString().padLeft(2, '0')}',
      );
    }
    if (task.project != null && task.project!.isNotEmpty) {
      buffer.writeln('(${task.project})');
    }

    return buffer.toString();
  }

  /// Format asset message for WhatsApp
  static String _formatAssetMessage(String assetName, String assetId) {
    final buffer = StringBuffer();
    buffer.writeln('📦 *Asset Details*\n');
    buffer.writeln('*Asset Name:* $assetName');
    buffer.writeln('*Asset ID:* $assetId');

    return buffer.toString();
  }

  /// Format phone number for WhatsApp API
  /// Handles formats like: "+91-9825582222", "+919825582222", "9825582222"
  /// Returns phone number as digits only (e.g., "919825582222")
  static String _formatPhoneNumber(String phoneNumber) {
    if (phoneNumber.isEmpty) return '';

    // Split by hyphen if present (e.g., "+91-9825582222")
    List<String> parts = phoneNumber.split('-');

    String countryCode = '';
    String number = '';

    if (parts.length == 2) {
      // Format: "+91-9825582222" or "91-9825582222"
      countryCode = parts[0].replaceAll(
        RegExp(r'[^\d]'),
        '',
      ); // Remove +, keep digits
      number = parts[1].replaceAll(
        RegExp(r'[^\d]'),
        '',
      ); // Remove any non-digits
    } else if (parts.length == 1) {
      // No hyphen - check if it starts with +
      if (phoneNumber.startsWith('+')) {
        // Extract country code and number
        // Format: "+919825582222"
        String digitsOnly = phoneNumber.replaceAll(RegExp(r'[^\d]'), '');

        // Assume Indian format if country code starts with 91 or no clear separation
        if (digitsOnly.startsWith('91') && digitsOnly.length > 10) {
          countryCode = '91';
          number = digitsOnly.substring(2); // Take remaining digits
        } else if (digitsOnly.length == 10) {
          // No country code, assume India
          countryCode = '91';
          number = digitsOnly;
        } else {
          // Try to guess based on typical country code lengths (usually 1-3 digits)
          if (digitsOnly.length > 12) {
            countryCode = digitsOnly.substring(
              0,
              2,
            ); // First 2 digits as country code
            number = digitsOnly.substring(2);
          } else {
            countryCode = digitsOnly.substring(
              0,
              1,
            ); // First digit as country code
            number = digitsOnly.substring(1);
          }
        }
      } else {
        // No + sign, assume Indian number without country code
        // Or could be just digits
        String digitsOnly = phoneNumber.replaceAll(RegExp(r'[^\d]'), '');
        if (digitsOnly.length == 10) {
          countryCode = '91'; // India
          number = digitsOnly;
        } else if (digitsOnly.length > 10) {
          // Could already have country code
          if (digitsOnly.startsWith('91') && digitsOnly.length == 12) {
            countryCode = '91';
            number = digitsOnly.substring(2);
          } else {
            countryCode = '91'; // Assume India
            number = digitsOnly;
          }
        }
      }
    }

    // If we couldn't extract a valid number, return assuming it's all a number with India country code
    if (number.isEmpty && countryCode.isEmpty) {
      String digitsOnly = phoneNumber.replaceAll(RegExp(r'[^\d]'), '');
      if (digitsOnly.length == 10) {
        return '91$digitsOnly'; // Assume India
      }
      return digitsOnly; // Return as-is
    }

    return countryCode + number;
  }
}

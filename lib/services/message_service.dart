import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'dart:async';
import '../models/message_model.dart';
import '../services/auth_service.dart';

class MessageService {
  static const String baseUrl = 'http://127.0.0.1:8000/api';
  static final MessageService _instance = MessageService._internal();

  factory MessageService() {
    return _instance;
  }

  MessageService._internal();

  Timer? _messageCheckTimer;
  final ValueNotifier<List<Message>> conversationNotifier = ValueNotifier([]);
  final ValueNotifier<int> unreadCountNotifier = ValueNotifier(0);
  final Map<int, Timer> _userConversationTimers = {};

  /// Send a message to a user
  Future<Message?> sendMessage(int recipientId, String messageText) async {
    try {
      final authToken = AuthService.token;
      if (authToken == null) {
        debugPrint('❌ No auth token available');
        return null;
      }

      final response = await http.post(
        Uri.parse('$baseUrl/messages/send'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $authToken',
        },
        body: jsonEncode({'receiver_id': recipientId, 'message': messageText}),
      );

      if (response.statusCode == 201) {
        final data = jsonDecode(response.body);
        debugPrint('✅ Message sent successfully');
        return Message.fromJson(data['data']);
      } else {
        debugPrint('❌ Failed to send message: ${response.statusCode}');
        return null;
      }
    } catch (e) {
      debugPrint('❌ Error sending message: $e');
      return null;
    }
  }

  /// Get conversation history with a specific user
  Future<List<Message>> getConversation(int userId, {int page = 1}) async {
    try {
      final authToken = AuthService.token;
      if (authToken == null) return [];

      final response = await http.get(
        Uri.parse('$baseUrl/messages/$userId?page=$page&limit=50'),
        headers: {'Authorization': 'Bearer $authToken'},
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final List<dynamic> messages = data['data'] ?? [];
        final List<Message> messageList =
            messages.map((m) => Message.fromJson(m)).toList();

        conversationNotifier.value = messageList;
        debugPrint('✅ Fetched ${messageList.length} messages');
        return messageList;
      } else {
        debugPrint('❌ Failed to fetch conversation: ${response.statusCode}');
        return [];
      }
    } catch (e) {
      debugPrint('❌ Error fetching conversation: $e');
      return [];
    }
  }

  /// Get unread messages grouped by sender
  Future<Map<int, dynamic>> getUnreadMessages() async {
    try {
      final authToken = AuthService.token;
      if (authToken == null) return {};

      final response = await http.get(
        Uri.parse('$baseUrl/messages-unread/list'),
        headers: {'Authorization': 'Bearer $authToken'},
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final List<dynamic> unread = data['data'] ?? [];

        Map<int, dynamic> unreadMap = {};
        for (var msg in unread) {
          unreadMap[msg['sender_id']] = msg;
        }

        debugPrint('✅ Fetched ${unreadMap.length} unread message senders');
        return unreadMap;
      } else {
        debugPrint('❌ Failed to fetch unread messages');
        return {};
      }
    } catch (e) {
      debugPrint('❌ Error fetching unread messages: $e');
      return {};
    }
  }

  /// Get total unread message count
  Future<int> getUnreadCount() async {
    try {
      final authToken = AuthService.token;
      if (authToken == null) return 0;

      final response = await http.get(
        Uri.parse('$baseUrl/messages-unread/count'),
        headers: {'Authorization': 'Bearer $authToken'},
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final count = data['unread_count'] as int? ?? 0;
        unreadCountNotifier.value = count;
        debugPrint('✅ Unread message count: $count');
        return count;
      }
      return 0;
    } catch (e) {
      debugPrint('❌ Error fetching unread count: $e');
      return 0;
    }
  }

  /// Mark message as read
  Future<bool> markAsRead(int messageId) async {
    try {
      final authToken = AuthService.token;
      if (authToken == null) return false;

      final response = await http.put(
        Uri.parse('$baseUrl/messages/$messageId/read'),
        headers: {'Authorization': 'Bearer $authToken'},
      );

      return response.statusCode == 200;
    } catch (e) {
      debugPrint('❌ Error marking message as read: $e');
      return false;
    }
  }

  /// Start polling for new messages every 5 seconds
  void startMessagePolling() {
    _messageCheckTimer?.cancel();
    _messageCheckTimer = Timer.periodic(
      const Duration(seconds: 5),
      (_) => _checkForNewMessages(),
    );
    debugPrint('💬 Message polling started');
  }

  /// Check for new messages
  Future<void> _checkForNewMessages() async {
    try {
      final unreadCount = await getUnreadCount();
      if (unreadCount > 0) {
        debugPrint('🔔 New messages detected: $unreadCount unread');
      }
    } catch (e) {
      debugPrint('⚠️ Error checking for messages: $e');
    }
  }

  /// Start polling for conversation with specific user
  void startConversationPolling(int userId) {
    // Cancel existing timer if any
    _userConversationTimers[userId]?.cancel();

    // Start new timer
    _userConversationTimers[userId] = Timer.periodic(
      const Duration(seconds: 3),
      (_) => getConversation(userId),
    );

    debugPrint('💬 Conversation polling started for user $userId');
  }

  /// Stop polling for conversation
  void stopConversationPolling(int userId) {
    _userConversationTimers[userId]?.cancel();
    _userConversationTimers.remove(userId);
    debugPrint('💬 Conversation polling stopped for user $userId');
  }

  /// Stop all message polling
  void stopAllPolling() {
    _messageCheckTimer?.cancel();
    _messageCheckTimer = null;

    for (var timer in _userConversationTimers.values) {
      timer.cancel();
    }
    _userConversationTimers.clear();

    debugPrint('💬 All message polling stopped');
  }

  /// Delete a message
  Future<bool> deleteMessage(int messageId) async {
    try {
      final authToken = AuthService.token;
      if (authToken == null) return false;

      final response = await http.delete(
        Uri.parse('$baseUrl/messages/$messageId'),
        headers: {'Authorization': 'Bearer $authToken'},
      );

      return response.statusCode == 200;
    } catch (e) {
      debugPrint('❌ Error deleting message: $e');
      return false;
    }
  }
}

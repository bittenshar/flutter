import 'package:flutter/foundation.dart';

/// Service to track which conversation is currently being viewed
class ConversationViewService {
  static final ConversationViewService _instance =
      ConversationViewService._internal();

  String? _currentConversationId;

  factory ConversationViewService() {
    return _instance;
  }

  ConversationViewService._internal();

  /// Set the currently open conversation
  void setCurrentConversation(String conversationId) {
    _currentConversationId = conversationId;
    if (kDebugMode) {
      print('📍 [CONV_VIEW] Set current conversation: $conversationId');
    }
  }

  /// Clear the current conversation (when user navigates away)
  void clearCurrentConversation() {
    _currentConversationId = null;
    if (kDebugMode) {
      print('📍 [CONV_VIEW] Cleared current conversation');
    }
  }

  /// Check if a conversation is currently being viewed
  bool isConversationOpen(String conversationId) {
    final isOpen = _currentConversationId == conversationId;
    if (kDebugMode) {
      print('📍 [CONV_VIEW-CHECK] isConversationOpen("$conversationId")');
      print('   _currentConversationId: "$_currentConversationId"');
      print('   Result: $isOpen');
    }
    return isOpen;
  }

  /// Get the current conversation ID
  String? getCurrentConversationId() {
    if (kDebugMode) {
      print(
          '📍 [CONV_VIEW-GET] getCurrentConversationId() → "$_currentConversationId"');
    }
    return _currentConversationId;
  }
}

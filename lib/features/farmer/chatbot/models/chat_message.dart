import 'dart:io';
import 'package:flutter/material.dart';

/// Message type enum
enum MessageType { text, image, voice, system }

/// Sender type enum
enum MessageSender { user, ai, system }

/// Chat message model
class ChatMessage {
  final String id;
  final String content;
  final MessageType type;
  final MessageSender sender;
  final DateTime timestamp;
  final File? imageFile;
  final String? imageUrl;
  final bool isLoading;
  final String? error;

  ChatMessage({
    required this.id,
    required this.content,
    required this.type,
    required this.sender,
    required this.timestamp,
    this.imageFile,
    this.imageUrl,
    this.isLoading = false,
    this.error,
  });

  /// Copy with method
  ChatMessage copyWith({
    String? id,
    String? content,
    MessageType? type,
    MessageSender? sender,
    DateTime? timestamp,
    File? imageFile,
    String? imageUrl,
    bool? isLoading,
    String? error,
  }) {
    return ChatMessage(
      id: id ?? this.id,
      content: content ?? this.content,
      type: type ?? this.type,
      sender: sender ?? this.sender,
      timestamp: timestamp ?? this.timestamp,
      imageFile: imageFile ?? this.imageFile,
      imageUrl: imageUrl ?? this.imageUrl,
      isLoading: isLoading ?? this.isLoading,
      error: error ?? this.error,
    );
  }

  /// Check if message is from user
  bool get isUser => sender == MessageSender.user;

  /// Check if message is from AI
  bool get isAI => sender == MessageSender.ai;

  /// Check if message has image
  bool get hasImage => imageFile != null || imageUrl != null;

  /// Check if message is error
  bool get hasError => error != null;

  @override
  String toString() {
    return 'ChatMessage(id: $id, sender: $sender, type: $type, content: ${content.substring(0, content.length > 50 ? 50 : content.length)}...)';
  }
}

/// Quick action model
class QuickAction {
  final String id;
  final String label;
  final String prompt;
  final IconData icon;
  final bool requiresImage;

  const QuickAction({
    required this.id,
    required this.label,
    required this.prompt,
    required this.icon,
    this.requiresImage = false,
  });
}

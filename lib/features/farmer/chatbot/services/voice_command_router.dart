import 'package:flutter/material.dart';
import 'dart:developer' as developer;

/// Voice Command Router
/// Routes voice commands to appropriate actions (navigation, search, queries, etc.)
class VoiceCommandRouter {
  // Navigation keywords
  static const navigationKeywords = [
    'open',
    'show',
    'go to',
    'navigate',
    'take me',
    'display',
  ];

  // Search keywords
  static const searchKeywords = [
    'find',
    'search',
    'locate',
    'where',
    'nearby',
    'near me',
  ];

  // Query keywords (questions for AI)
  static const queryKeywords = [
    'what',
    'why',
    'how',
    'when',
    'which',
    'tell me',
    'explain',
    'help',
  ];

  // Action keywords
  static const actionKeywords = [
    'play',
    'start',
    'stop',
    'call',
    'set',
    'reminder',
    'calculate',
  ];

  /// Analyze command and return command type and target
  static CommandAnalysis analyzeCommand(String command) {
    final lowerCommand = command.toLowerCase().trim();

    // Check for navigation commands
    for (final keyword in navigationKeywords) {
      if (lowerCommand.startsWith(keyword)) {
        final target = _extractTarget(lowerCommand, keyword);
        final screen = _mapToScreen(target);
        return CommandAnalysis(
          type: CommandType.navigation,
          target: target,
          screen: screen,
          originalCommand: command,
        );
      }
    }

    // Check for search commands
    for (final keyword in searchKeywords) {
      if (lowerCommand.contains(keyword)) {
        final searchQuery = _extractSearchQuery(lowerCommand, keyword);
        return CommandAnalysis(
          type: CommandType.search,
          target: searchQuery,
          originalCommand: command,
        );
      }
    }

    // Check for action commands
    for (final keyword in actionKeywords) {
      if (lowerCommand.startsWith(keyword)) {
        final target = _extractTarget(lowerCommand, keyword);
        return CommandAnalysis(
          type: CommandType.action,
          target: target,
          originalCommand: command,
        );
      }
    }

    // Default to query (AI question)
    return CommandAnalysis(
      type: CommandType.query,
      target: command,
      originalCommand: command,
    );
  }

  /// Extract target from command
  static String _extractTarget(String command, String keyword) {
    final regex = RegExp('$keyword\\s+(.+)', caseSensitive: false);
    final match = regex.firstMatch(command);
    return match?.group(1)?.trim() ?? '';
  }

  /// Extract search query
  static String _extractSearchQuery(String command, String keyword) {
    final parts = command.split(keyword);
    if (parts.length > 1) {
      return parts[1].trim();
    }
    return command;
  }

  /// Map target to screen route
  static String? _mapToScreen(String target) {
    final targetLower = target.toLowerCase();

    // Disease detection
    if (targetLower.contains('disease') ||
        targetLower.contains('crop health') ||
        targetLower.contains('plant health')) {
      return '/crop-health';
    }

    // Agri stores
    if (targetLower.contains('agri store') ||
        targetLower.contains('shop') ||
        targetLower.contains('store')) {
      return '/agri-store';
    }

    // Marketplace
    if (targetLower.contains('market') ||
        targetLower.contains('price') ||
        targetLower.contains('mandi')) {
      return '/marketplace';
    }

    // Weather
    if (targetLower.contains('weather') ||
        targetLower.contains('forecast') ||
        targetLower.contains('rain')) {
      return '/weather';
    }

    // Videos
    if (targetLower.contains('video') ||
        targetLower.contains('youtube') ||
        targetLower.contains('tutorial')) {
      return '/videos';
    }

    // Government schemes
    if (targetLower.contains('scheme') ||
        targetLower.contains('government') ||
        targetLower.contains('subsidy')) {
      return '/schemes';
    }

    // Finance
    if (targetLower.contains('finance') ||
        targetLower.contains('insurance') ||
        targetLower.contains('loan') ||
        targetLower.contains('emi')) {
      return '/finance';
    }

    // Chatbot
    if (targetLower.contains('chat') ||
        targetLower.contains('ai') ||
        targetLower.contains('assistant')) {
      return '/chatbot';
    }

    // Settings
    if (targetLower.contains('setting') ||
        targetLower.contains('profile') ||
        targetLower.contains('account')) {
      return '/settings';
    }

    return null;
  }

  /// Get user-friendly screen name
  static String getScreenName(String? route) {
    if (route == null) return 'Unknown';

    switch (route) {
      case '/crop-health':
        return 'Crop Health Detection';
      case '/agri-store':
        return 'Agricultural Stores';
      case '/marketplace':
        return 'Marketplace';
      case '/weather':
        return 'Weather Intelligence';
      case '/videos':
        return 'Video Library';
      case '/schemes':
        return 'Government Schemes';
      case '/finance':
        return 'Finance & Insurance';
      case '/chatbot':
        return 'AI Chatbot';
      case '/settings':
        return 'Settings';
      default:
        return route.replaceAll('/', '').replaceAll('-', ' ');
    }
  }

  /// Execute command
  static Future<CommandResult> executeCommand(
    BuildContext context,
    CommandAnalysis analysis,
  ) async {
    developer.log('Executing command: ${analysis.type} - ${analysis.target}');

    switch (analysis.type) {
      case CommandType.navigation:
        if (analysis.screen != null) {
          // Navigation handled by caller
          return CommandResult(
            success: true,
            message: 'Opening ${getScreenName(analysis.screen)}',
            action: CommandAction.navigate,
            data: analysis.screen,
          );
        } else {
          return CommandResult(
            success: false,
            message: 'Sorry, I couldn\'t find that screen',
            action: CommandAction.none,
          );
        }

      case CommandType.search:
        return CommandResult(
          success: true,
          message: 'Searching for "${analysis.target}"',
          action: CommandAction.search,
          data: analysis.target,
        );

      case CommandType.action:
        return CommandResult(
          success: true,
          message: 'Processing action: ${analysis.target}',
          action: CommandAction.execute,
          data: analysis.target,
        );

      case CommandType.query:
        // Query handled by Gemini AI
        return CommandResult(
          success: true,
          message: 'Processing your question...',
          action: CommandAction.query,
          data: analysis.originalCommand,
        );
    }
  }
}

/// Command type enum
enum CommandType {
  navigation, // Open screen
  search, // Search for something
  query, // Ask AI question
  action, // Perform action
}

/// Command action enum
enum CommandAction {
  navigate, // Navigate to screen
  search, // Search
  query, // Ask AI
  execute, // Execute action
  none, // No action
}

/// Command analysis result
class CommandAnalysis {
  final CommandType type;
  final String target;
  final String? screen;
  final String originalCommand;

  CommandAnalysis({
    required this.type,
    required this.target,
    this.screen,
    required this.originalCommand,
  });

  @override
  String toString() {
    return 'CommandAnalysis(type: $type, target: $target, screen: $screen)';
  }
}

/// Command execution result
class CommandResult {
  final bool success;
  final String message;
  final CommandAction action;
  final dynamic data;

  CommandResult({
    required this.success,
    required this.message,
    required this.action,
    this.data,
  });

  @override
  String toString() {
    return 'CommandResult(success: $success, message: $message, action: $action)';
  }
}

import 'package:flutter/widgets.dart';
import 'voice_assistant.dart';

/// Global navigation observer that stops any ongoing TTS
/// whenever a new route is pushed, replaced, removed or popped.
class VoiceAssistantNavObserver extends NavigatorObserver {
  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) {
    VoiceAssistant.instance.stop();
    super.didPush(route, previousRoute);
  }

  @override
  void didReplace({Route<dynamic>? newRoute, Route<dynamic>? oldRoute}) {
    VoiceAssistant.instance.stop();
    super.didReplace(newRoute: newRoute, oldRoute: oldRoute);
  }

  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) {
    VoiceAssistant.instance.stop();
    super.didPop(route, previousRoute);
  }

  @override
  void didRemove(Route<dynamic> route, Route<dynamic>? previousRoute) {
    VoiceAssistant.instance.stop();
    super.didRemove(route, previousRoute);
  }
}

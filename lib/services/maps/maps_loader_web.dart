// dart:html only available on web
// ignore_for_file: avoid_web_libraries_in_flutter, deprecated_member_use
import 'dart:html' as html;
import 'dart:async';
import 'dart:js_util' as js_util;
import 'dart:developer' as developer; // For structured logging instead of print
import '../config.dart';

Completer<bool>? _mapsLoadCompleter;
String? _mapsError;

bool _isGoogleMapsLoaded() {
  try {
    final win = html.window;
    if (js_util.hasProperty(win, 'google')) {
      final google = js_util.getProperty(win, 'google');
      if (google != null && js_util.hasProperty(google, 'maps')) {
        return true;
      }
    }
  } catch (_) {
    // ignore
  }
  return false;
}

/// Ensures that the Google Maps JS SDK is available on web.
///
/// Strategy:
/// 1. If already loaded -> fast success.
/// 2. If a script tag already exists (e.g. injected by a plugin like
///    google_maps_flutter_web) -> start polling until available or timeout.
/// 3. Otherwise we inject our own script using the configured API key and poll.
///
/// This avoids the previous behaviour that treated an existing script tag as
/// an immediate failure.
Future<bool> ensureGoogleMapsLoaded({
  Duration timeout = const Duration(seconds: 15),
  Duration pollInterval = const Duration(milliseconds: 300),
}) {
  if (_mapsLoadCompleter != null) return _mapsLoadCompleter!.future;
  _mapsLoadCompleter = Completer<bool>();

  // Fast path
  if (_isGoogleMapsLoaded()) {
    developer.log(
      'Google Maps already loaded (fast path).',
      name: 'maps_loader_web',
    );
    _mapsLoadCompleter!.complete(true);
    return _mapsLoadCompleter!.future;
  }

  final existing = html.document.querySelector(
    'script[src*="maps.googleapis.com"]',
  );

  if (existing != null) {
    developer.log(
      'Existing Google Maps script tag found. Will poll for readiness...',
      name: 'maps_loader_web',
    );
  } else {
    final src = _mapsApiSrc();
    developer.log(
      'Injecting Google Maps script: $src',
      name: 'maps_loader_web',
    );
    final script = html.ScriptElement()
      ..src = src
      ..type = 'text/javascript'
      ..async = true
      ..defer = true;
    script.onError.listen((e) {
      _mapsError =
          'Failed to load Google Maps JS API script (src: $src). See browser console for details.';
      if (!(_mapsLoadCompleter!.isCompleted)) {
        _mapsLoadCompleter!.complete(false);
      }
    });
    html.document.head!.append(script);
  }

  final start = DateTime.now();
  Timer.periodic(pollInterval, (timer) {
    if (_isGoogleMapsLoaded()) {
      timer.cancel();
      if (!(_mapsLoadCompleter!.isCompleted)) {
        developer.log(
          'Google Maps loaded successfully.',
          name: 'maps_loader_web',
        );
        _mapsLoadCompleter!.complete(true);
      }
      return;
    }
    if (DateTime.now().difference(start) > timeout) {
      timer.cancel();
      if (!(_mapsLoadCompleter!.isCompleted)) {
        _mapsError ??=
            'Timed out waiting for Google Maps to load after ${timeout.inSeconds}s. Check: API key validity, billing enabled, referrer restrictions, network, or console errors.';
        developer.log(_mapsError!, name: 'maps_loader_web', level: 1000);
        _mapsLoadCompleter!.complete(false);
      }
    }
  });

  return _mapsLoadCompleter!.future;
}

String _mapsApiSrc() {
  // Priority: dart-define (handled in AppConfig) -> AppConfig default -> no-key fallback.
  final key = AppConfig.googleMapsApiKey;
  developer.log(
    'Using Google Maps API key: ${_extractKeyPreview("key=$key")}',
    name: 'maps_loader_web',
    level: 800, // INFO level
  );
  if (key.isNotEmpty) {
    return 'https://maps.googleapis.com/maps/api/js?key=$key&libraries=geometry';
  }
  return 'https://maps.googleapis.com/maps/api/js?libraries=geometry';
}

String _extractKeyPreview(String srcOrKeyParam) {
  final match = RegExp(r'key=([^&]+)').firstMatch(srcOrKeyParam);
  if (match != null) {
    final key = match.group(1)!;
    if (key.length > 10) {
      return '${key.substring(0, 6)}...${key.substring(key.length - 4)}';
    }
    return key;
  }
  return 'none';
}

String? googleMapsLoadErrorMessage() => _mapsError;

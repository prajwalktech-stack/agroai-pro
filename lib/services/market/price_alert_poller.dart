import 'dart:async';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/timezone.dart' as tz;
import '../notification_helper.dart';
import 'market_facade.dart';
import 'models.dart';

/// Periodic poller that checks market price conditions while the app is active.
/// - Respects Smart Notifications > Market Price Alerts toggle
/// - Uses a lightweight watchlist from SharedPreferences
/// - Applies a cooldown to avoid repeated notifications for same condition
class MarketPriceAlertPoller {
  static final MarketPriceAlertPoller instance = MarketPriceAlertPoller._();
  MarketPriceAlertPoller._();

  Timer? _timer;
  Duration interval = const Duration(minutes: 15);
  Duration cooldown = const Duration(hours: 3);

  static const _kPrefAlertsToggle = 'pref_market_price_alerts';
  static const _kWatchlist = 'market_alert_watchlist';
  static const _kLastNotifiedPrefix =
      'market_alert_last_ts'; // key format: market_alert_last_ts|{kind}|{commodity}

  void start() {
    _timer?.cancel();
    _timer = Timer.periodic(interval, (_) => _tick());
    // Run immediately once
    _tick();
  }

  void stop() {
    _timer?.cancel();
    _timer = null;
  }

  Future<void> _tick() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final enabled = prefs.getBool(_kPrefAlertsToggle) ?? true;
      if (!enabled) return;

      final list =
          prefs.getStringList(_kWatchlist) ??
          const <String>['Tomato', 'Onion', 'Rice'];
      if (list.isEmpty) return;

      for (final commodity in list) {
        await _checkCommodity(commodity.trim());
      }
    } catch (_) {
      // swallow errors to keep timer alive
    }
  }

  Future<void> _checkCommodity(String commodity) async {
    // Fetch comparison
    final cmp = await MarketFacade.compareLocalVsInternational(
      commodity: commodity,
    );
    final (lv, _) = PriceConverter.toInrPerKg(cmp.local);
    final (iv, _) = PriceConverter.toInrPerKg(cmp.international);
    final now = DateTime.now();

    // Threshold example: 100 ₹/kg
    const double thresholdInrPerKg = 100.0;
    if (lv >= thresholdInrPerKg) {
      if (await _canNotify('thresh', commodity, now)) {
        final when = tz.TZDateTime.now(
          tz.local,
        ).add(const Duration(seconds: 1));
        await NotificationHelper.scheduleOnce(
          id: _idFor('thresh', commodity),
          when: when,
          title: 'Price alert: $commodity',
          body:
              'Local ₹${lv.toStringAsFixed(2)}/kg ≥ ₹${thresholdInrPerKg.toStringAsFixed(2)}/kg',
        );
        await _markNotified('thresh', commodity, now);
      }
    }

    // Spike example: >= 10% above international
    const double spikePct = 10.0;
    if (iv > 0) {
      final pct = ((lv - iv) / iv) * 100.0;
      if (pct >= spikePct) {
        if (await _canNotify('spike', commodity, now)) {
          final when = tz.TZDateTime.now(
            tz.local,
          ).add(const Duration(seconds: 1));
          await NotificationHelper.scheduleOnce(
            id: _idFor('spike', commodity),
            when: when,
            title: 'Spike alert: $commodity',
            body:
                'Local ₹${lv.toStringAsFixed(2)}/kg is +${pct.toStringAsFixed(1)}% vs Intl ₹${iv.toStringAsFixed(2)}/kg',
          );
          await _markNotified('spike', commodity, now);
        }
      }
    }
  }

  Future<bool> _canNotify(String kind, String commodity, DateTime now) async {
    final prefs = await SharedPreferences.getInstance();
    final key = _key(kind, commodity);
    final ts = prefs.getInt(key);
    if (ts == null) return true;
    final when = DateTime.fromMillisecondsSinceEpoch(ts);
    return now.difference(when) >= cooldown;
  }

  Future<void> _markNotified(
    String kind,
    String commodity,
    DateTime now,
  ) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_key(kind, commodity), now.millisecondsSinceEpoch);
  }

  String _key(String kind, String commodity) =>
      '$_kLastNotifiedPrefix|$kind|$commodity';
  int _idFor(String kind, String commodity) {
    final s = '$kind|$commodity';
    return s.codeUnits.fold<int>(0, (acc, c) => (acc * 31 + c) & 0x7fffffff);
  }
}

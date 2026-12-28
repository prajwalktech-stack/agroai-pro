import 'agmarknet_service.dart';
import 'fao_fpma_service.dart';
import 'models.dart';
import '../notification_helper.dart';
import 'package:timezone/timezone.dart' as tz;

class MarketFacade {
  static Future<PriceComparison> compareLocalVsInternational({
    required String commodity,
    String? state,
    String? market,
  }) async {
    // Fetch in parallel (errors handled individually)
    CommodityPrice? local;
    CommodityPrice? intl;
    final errors = <String>[];
    await Future.wait([
      () async {
        try {
          local = await AgmarknetClient.latestPrice(
            commodity: commodity,
            state: state,
            market: market,
          );
        } catch (e) {
          errors.add('Agmarknet: $e');
        }
      }(),
      () async {
        try {
          intl = await FaoFpmaClient.latestInternationalPrice(
            commodity: commodity,
          );
        } catch (e) {
          errors.add('FAO FPMA: $e');
        }
      }(),
    ]);

    if (local == null && intl == null) {
      throw Exception('All market providers failed: ${errors.join(' | ')}');
    }

    // Fill with placeholders if one side is missing
    local ??= CommodityPrice(
      commodity: commodity,
      unit: 'Rs/quintal',
      price: 0,
      date: DateTime.now(),
      market: market ?? 'Mandi',
      source: 'agmarknet',
    );
    intl ??= CommodityPrice(
      commodity: commodity,
      unit: 'USD/tonne',
      price: 0,
      date: DateTime.now(),
      market: 'International',
      source: 'fao-fpma',
    );

    return PriceComparison(local: local!, international: intl!);
  }

  // Convenience: Convert both sides to INR/kg for comparison
  static (double?, double?) asInrPerKg(PriceComparison cmp) {
    final (lv, _) = PriceConverter.toInrPerKg(cmp.local);
    final (iv, _) = PriceConverter.toInrPerKg(cmp.international);
    return (lv.isFinite ? lv : null, iv.isFinite ? iv : null);
  }

  // Alert hooks
  // - threshold: notify if local INR/kg crosses a given value
  // - spike: notify if local INR/kg is X% above intl INR/kg
  static Future<void> scheduleThresholdAlert({
    required String commodity,
    required double inrPerKgThreshold,
    String? state,
    String? market,
  }) async {
    final cmp = await compareLocalVsInternational(
      commodity: commodity,
      state: state,
      market: market,
    );
    final (lv, _) = PriceConverter.toInrPerKg(cmp.local);
    if (lv >= inrPerKgThreshold) {
      final when = tz.TZDateTime.now(tz.local).add(const Duration(seconds: 2));
      await NotificationHelper.scheduleOnce(
        id: _idFor('thresh', commodity),
        when: when,
        title: 'Price alert: $commodity',
        body:
            'Local price ₹${lv.toStringAsFixed(2)}/kg >= ₹${inrPerKgThreshold.toStringAsFixed(2)}/kg',
      );
    }
  }

  static Future<void> scheduleSpikeAlert({
    required String commodity,
    required double percentAboveIntl, // e.g., 10 for 10%
    String? state,
    String? market,
  }) async {
    final cmp = await compareLocalVsInternational(
      commodity: commodity,
      state: state,
      market: market,
    );
    final (lv, _) = PriceConverter.toInrPerKg(cmp.local);
    final (iv, _) = PriceConverter.toInrPerKg(cmp.international);
    if (iv > 0) {
      final deltaPct = ((lv - iv) / iv) * 100.0;
      if (deltaPct >= percentAboveIntl) {
        final when = tz.TZDateTime.now(
          tz.local,
        ).add(const Duration(seconds: 2));
        await NotificationHelper.scheduleOnce(
          id: _idFor('spike', commodity),
          when: when,
          title: 'Spike alert: $commodity',
          body:
              'Local ₹${lv.toStringAsFixed(2)}/kg is +${deltaPct.toStringAsFixed(1)}% vs Intl ₹${iv.toStringAsFixed(2)}/kg',
        );
      }
    }
  }

  static int _idFor(String kind, String commodity) {
    // Simple deterministic id hash
    final s = '$kind|$commodity';
    return s.codeUnits.fold<int>(0, (acc, c) => (acc * 31 + c) & 0x7fffffff);
  }
}

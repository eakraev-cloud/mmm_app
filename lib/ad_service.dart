import 'dart:io' show Platform;
import 'package:flutter/foundation.dart' show debugPrint, kIsWeb;
import 'package:yandex_mobileads/mobile_ads.dart';

class AdService {
  static final AdService _instance = AdService._();
  factory AdService() => _instance;
  AdService._();

  static const _adUnitId =
      'demo-rewarded-yandex'; // тестовый, всегда показывает рекламу

  /// Реклама доступна только на Android/iOS.
  /// Публичный геттер — пригодится для выбора «реальный баннер или заглушка».
  static bool get adsSupported =>
      !kIsWeb && (Platform.isAndroid || Platform.isIOS);

  final _adLoader = RewardedAdLoader();
  RewardedAd? _ad;

  /// Инициализация SDK и загрузка рекламы
  static Future<void> init() async {
    if (!adsSupported) {
      debugPrint('[Ad] Платформа не поддерживает рекламу — init пропущен');
      return;
    }
    YandexAds.initialize();
    await _instance._load();
  }

  Future<void> _load() async {
    if (_ad != null) return;
    try {
      _ad = await _adLoader.loadAd(adRequest: AdRequest(adUnitId: _adUnitId));
    } on AdRequestError catch (_) {
      // Не перезапрашивать из обработчика ошибки — так рекомендует документация
    }
  }

  /// Показывает rewarded-рекламу.
  /// Возвращает true, если пользователь досмотрел её и получил награду.
  static Future<bool> showRewardedAd() async {
    if (!adsSupported) {
      debugPrint('[Ad] Реклама недоступна на этой платформе');
      return false;
    }

    final ad = _instance._ad;
    if (ad == null) {
      await _instance._load(); // подгрузим к следующему разу
      return false;
    }

    ad.setAdEventListener(
      eventListener: RewardedAdEventListener(
        onAdDismissed: () {
          ad.destroy();
          _instance._ad = null;
          _instance._load();
        },
        onAdFailedToShow: (error) {
          ad.destroy();
          _instance._ad = null;
          _instance._load();
        },
      ),
    );

    await ad.show();
    final reward = await ad.waitForDismiss();
    return reward != null;
  }
}

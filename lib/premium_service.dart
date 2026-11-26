import 'dart:convert';
import 'package:crypto/crypto.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:mmm_app/premium_screen.dart';
import 'package:mmm_app/l10n/app_localizations.dart';

class PremiumService {
  static const _key = 'premium_until_ms';
  static const _secret = 'WorkCal_2026_s3cr3t_K3y';

  static const _trialKey = 'trial_start_ms';
  static const _trialReminderKey = 'trial_reminder_shown_at_ms';
  static const trialDuration = Duration(days: 30);
  static const allowedMonths = [1, 3, 6, 12];

  /// За сколько дней до конца триала показываем напоминание
  static const trialReminderWindowDays = 3;

  // ---------- Пробный период ----------
  static Future<DateTime> trialEnd() async {
    final prefs = await SharedPreferences.getInstance();
    final startMs = prefs.getInt(_trialKey);
    if (startMs == null) {
      final now = DateTime.now();
      await prefs.setInt(_trialKey, now.millisecondsSinceEpoch);
      return now.add(trialDuration);
    }
    return DateTime.fromMillisecondsSinceEpoch(startMs).add(trialDuration);
  }

  static Future<bool> isTrialActive() async =>
      DateTime.now().isBefore(await trialEnd());

  /// Сколько полных дней осталось до конца триала.
  /// null — триал не активен. 0 — заканчивается сегодня.
  static Future<int?> trialDaysLeft() async {
    if (!await isTrialActive()) return null;

    final end = await trialEnd();
    final diff = end.difference(DateTime.now());
    if (diff.isNegative) return null;

    // Округляем вверх: вечером последнего дня остаётся «1 день», а не «0»
    return (diff.inSeconds / 86400).ceil();
  }

  /// Нужно ли напоминать о конце триала прямо сейчас.
  /// Возвращает количество дней до конца (1–3) или null.
  /// Показывается не чаще одного раза в день.
  static Future<int?> shouldRemindTrial() async {
    final daysLeft = await trialDaysLeft();
    if (daysLeft == null ||
        daysLeft < 1 ||
        daysLeft > trialReminderWindowDays) {
      return null;
    }

    final prefs = await SharedPreferences.getInstance();
    final shownMs = prefs.getInt(_trialReminderKey);
    if (shownMs != null) {
      final shown = DateTime.fromMillisecondsSinceEpoch(shownMs);
      final now = DateTime.now();
      if (shown.year == now.year &&
          shown.month == now.month &&
          shown.day == now.day) {
        return null; // сегодня уже показывали
      }
    }
    return daysLeft;
  }

  /// Помечает, что напоминание показано (вызывать в момент показа диалога).
  static Future<void> markReminderShown() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(
      _trialReminderKey,
      DateTime.now().millisecondsSinceEpoch,
    );
  }

  // ---------- Премиум ----------
  static Future<bool> isPremium() async {
    final prefs = await SharedPreferences.getInstance();
    final untilMs = prefs.getInt(_key);
    if (untilMs == null) return false;
    return DateTime.now().isBefore(
      DateTime.fromMillisecondsSinceEpoch(untilMs),
    );
  }

  static Future<DateTime?> premiumUntil() async {
    final prefs = await SharedPreferences.getInstance();
    final untilMs = prefs.getInt(_key);
    if (untilMs == null) return null;
    final until = DateTime.fromMillisecondsSinceEpoch(untilMs);
    return until.isAfter(DateTime.now()) ? until : null;
  }

  static Future<void> activateForMonths(int months) async {
    assert(allowedMonths.contains(months));
    final prefs = await SharedPreferences.getInstance();
    final current = await premiumUntil();
    final base = (current != null && current.isAfter(DateTime.now()))
        ? current
        : DateTime.now();
    final until = DateTime(
      base.year,
      base.month + months,
      base.day,
      base.hour,
      base.minute,
    );
    await prefs.setInt(_key, until.millisecondsSinceEpoch);
  }

  // ---------- Проверка доступа ----------
  /// Возвращает true, если действие разрешено (премиум/триал).
  /// Если нет — показывает диалог: «Реклама» или «Премиум».
  /// Важно: этот метод НЕ запускает рекламу. Он только спрашивает пользователя.
  /// Показ реальной рекламы должен быть в виджете после получения true.
  static Future<bool> checkAndRequestAccess(BuildContext context) async {
    final hasPremium = await isPremium();
    final trialActive = await isTrialActive();

    if (hasPremium || trialActive) {
      return true;
    }

    // ignore: use_build_context_synchronously
    final l10n = AppLocalizations.of(context)!;

    final choice = await showDialog<String>(
      // ignore: use_build_context_synchronously
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(l10n.accessLimited),
        content: Text(l10n.accessLimitedMessage),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, 'ad'),
            child: Text(l10n.watchAd),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, 'premium'),
            child: Text(l10n.premiumLabel),
          ),
        ],
      ),
    );

    if (!context.mounted) return false;

    if (choice == 'premium') {
      await Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => const PremiumScreen()),
      );
      if (!context.mounted) return false;
      final newIsPremium = await isPremium();
      final newTrialActive = await isTrialActive();
      return newIsPremium || newTrialActive;
    } else if (choice == 'ad') {
      // Пользователь выбрал «Смотреть рекламу».
      // Мы НЕ показываем рекламу здесь. Мы просто сообщаем: «пользователь согласен».
      return true;
    }

    return false; // Пользователь закрыл диалог без выбора
  }

  // ---------- Активационные коды ----------
  static bool validateCode(String code) {
    final trimmed = code.trim().replaceAll(RegExp(r'\s'), '').toLowerCase();
    final parts = trimmed.split('-');
    if (parts.length != 3) return false;

    final months = int.tryParse(parts[0]);
    final num = int.tryParse(parts[1]);
    if (months == null ||
        num == null ||
        !allowedMonths.contains(months) ||
        num <= 0 ||
        num > 100000) {
      return false;
    }
    return _constantTimeEquals(parts[2], _hmac(months, num));
  }

  static String generateCode(int num, int months) =>
      '$months-$num-${_hmac(months, num)}';

  static String _hmac(int months, int num) {
    final bytes = utf8.encode('$_secret:$months:$num');
    return sha256.convert(bytes).toString().substring(0, 16);
  }

  static bool _constantTimeEquals(String a, String b) {
    if (a.length != b.length) return false;
    var result = 0;
    for (var i = 0; i < a.length; i++) {
      result |= a.codeUnitAt(i) ^ b.codeUnitAt(i);
    }
    return result == 0;
  }
}

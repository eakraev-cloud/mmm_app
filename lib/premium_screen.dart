import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'premium_service.dart';
import 'package:mmm_app/l10n/app_localizations.dart';

class PremiumScreen extends StatefulWidget {
  const PremiumScreen({super.key});

  @override
  State<PremiumScreen> createState() => _PremiumScreenState();
}

class _PremiumScreenState extends State<PremiumScreen> {
  static const _prices = {1: 149, 3: 349, 6: 599, 12: 999};
  static const _payUrls = {
    1: 'https://prodamus-link-1month', // ← замени на реальные ссылки
    3: 'https://prodamus-link-3months',
    6: 'https://prodamus-link-6months',
    12: 'https://prodamus-link-12months',
  };

  int _selectedMonths = 1;
  final _codeController = TextEditingController();
  bool _isPremium = false;
  DateTime? _premiumUntil;
  bool _trialActive = false;
  DateTime? _trialEnd;
  bool _checking = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadStatus();
  }

  Future<void> _loadStatus() async {
    final premium = await PremiumService.isPremium();
    final until = await PremiumService.premiumUntil();
    final trialActive = await PremiumService.isTrialActive();
    final trialEnd = await PremiumService.trialEnd();

    if (mounted) {
      setState(() {
        _isPremium = premium;
        _premiumUntil = until;
        _trialActive = trialActive;
        _trialEnd = trialEnd;
      });
    }
  }

  Future<void> _pay() async {
    final uri = Uri.parse(_payUrls[_selectedMonths]!);
    if (!await launchUrl(uri, mode: LaunchMode.externalApplication)) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(AppLocalizations.of(context)!.browserError)),
        );
      }
    }
  }

  Future<void> _activateCode() async {
    final code = _codeController.text;
    if (code.isEmpty) return;
    setState(() {
      _checking = true;
      _error = null;
    });
    await Future.delayed(const Duration(milliseconds: 600));
    if (!mounted) return;

    if (PremiumService.validateCode(code)) {
      // Месяцы зашиты в коде первой частью: "12-42-hash"
      final months = int.tryParse(code.trim().split('-').first) ?? 1;
      await PremiumService.activateForMonths(months);
      await _loadStatus();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(AppLocalizations.of(context)!.premiumActivated),
          ),
        );
      }
    } else {
      setState(() {
        _error = AppLocalizations.of(context)!.invalidCode;
      });
    }
    if (mounted) setState(() => _checking = false);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context)!;

    return Scaffold(
      appBar: AppBar(title: Text(l10n.premiumTitle)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (_isPremium) ...[
            Icon(Icons.verified, size: 64, color: theme.colorScheme.primary),
            const SizedBox(height: 16),
            Text(
              l10n.premiumActive,
              textAlign: TextAlign.center,
              style: theme.textTheme.headlineSmall,
            ),
            const SizedBox(height: 8),
            Text(
              l10n.validUntil(
                _premiumUntil != null ? _formatDate(_premiumUntil!) : '—',
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(l10n.premiumAllOpen, textAlign: TextAlign.center),
            const Divider(height: 40),
          ],
          if (!_isPremium && _trialActive) ...[
            const Icon(Icons.hourglass_top, size: 64),
            const SizedBox(height: 16),
            Text(
              l10n.trialActive,
              textAlign: TextAlign.center,
              style: theme.textTheme.headlineSmall,
            ),
            const SizedBox(height: 8),
            Text(
              l10n.trialFreeUntil(
                _trialEnd != null ? _formatDate(_trialEnd!) : '—',
              ),
              textAlign: TextAlign.center,
            ),
            const Divider(height: 40),
          ],
          Text(l10n.premiumWorkCal, style: theme.textTheme.headlineSmall),
          const SizedBox(height: 16),
          _feature(
            theme,
            Icons.workspace_premium,
            l10n.featureAdFreeEntry,
            l10n.featureAdFreeEntryDesc,
          ),
          _feature(
            theme,
            Icons.ad_units,
            l10n.featureNoAds,
            l10n.featureNoAdsDesc,
          ),
          _feature(
            theme,
            Icons.insights,
            l10n.featureStats,
            l10n.featureStatsDesc,
          ),
          const SizedBox(height: 24),
          Text(l10n.choosePeriod, style: theme.textTheme.titleSmall),
          const SizedBox(height: 8),
          SegmentedButton<int>(
            segments: [
              for (final m in PremiumService.allowedMonths)
                ButtonSegment(value: m, label: Text(l10n.monthsShort(m))),
            ],
            selected: {_selectedMonths},
            onSelectionChanged: (s) =>
                setState(() => _selectedMonths = s.first),
          ),
          const SizedBox(height: 12),
          Text(
            l10n.priceLine(_prices[_selectedMonths]!, _selectedMonths),
            textAlign: TextAlign.center,
            style: theme.textTheme.titleMedium,
          ),
          const SizedBox(height: 8),
          FilledButton.icon(
            onPressed: _pay,
            icon: const Icon(Icons.payment),
            label: Text(l10n.payButton),
          ),
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(
              l10n.prodamusNote,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 12),
            ),
          ),
          const Divider(height: 48),
          Text(
            _isPremium ? l10n.renewByCode : l10n.haveCode,
            style: theme.textTheme.titleSmall,
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _codeController,
            decoration: InputDecoration(
              labelText: l10n.activationCodeLabel,
              hintText: l10n.codeHint,
              border: const OutlineInputBorder(),
              errorText: _error,
            ),
            onSubmitted: (_) => _activateCode(),
          ),
          const SizedBox(height: 12),
          OutlinedButton(
            onPressed: _checking ? null : _activateCode,
            style: OutlinedButton.styleFrom(
              foregroundColor: _checking ? null : Colors.blue,
            ),
            child: _checking
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : Text(l10n.activateButton),
          ),
          const SizedBox(height: 8),
          Text(l10n.codePersistNote, style: const TextStyle(fontSize: 12)),
        ],
      ),
    );
  }

  String _formatDate(DateTime d) =>
      '${d.day.toString().padLeft(2, '0')}.'
      '${d.month.toString().padLeft(2, '0')}.${d.year}';

  Widget _feature(
    ThemeData theme,
    IconData icon,
    String title,
    String subtitle,
  ) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: theme.colorScheme.primary),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: theme.textTheme.titleSmall),
                Text(
                  subtitle,
                  style: theme.textTheme.bodySmall?.copyWith(height: 1.3),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    _codeController.dispose();
    super.dispose();
  }
}

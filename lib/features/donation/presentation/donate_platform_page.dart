import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';

import '../../../core/config/app_config.dart';
import '../../../core/localization/app_localizations.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/formatters.dart';
import '../../../shared/widgets/app_page_bar.dart';
import '../../../shared/widgets/primary_button.dart';

/// Fund B (Kantong B) platform operational support page (`/donate/platform`).
///
/// Kept strictly separate from Fund A (100% project donations).
class DonatePlatformPage extends StatefulWidget {
  const DonatePlatformPage({super.key});

  @override
  State<DonatePlatformPage> createState() => _DonatePlatformPageState();
}

class _DonatePlatformPageState extends State<DonatePlatformPage> {
  final _customController = TextEditingController();
  int? _selectedPreset = AppConfig.donationPresets[1];
  bool _monthly = false;
  bool _showAmountError = false;
  bool _submitted = false;
  int _submittedAmount = 0;

  @override
  void dispose() {
    _customController.dispose();
    super.dispose();
  }

  int get _resolvedAmount {
    if (_selectedPreset != null) return _selectedPreset!;
    return int.tryParse(_customController.text.trim()) ?? 0;
  }

  void _submit() {
    final amount = _resolvedAmount;
    if (amount < AppConfig.minDonationAmount) {
      setState(() => _showAmountError = true);
      return;
    }
    setState(() {
      _showAmountError = false;
      _submitted = true;
      _submittedAmount = amount;
    });
  }

  @override
  Widget build(BuildContext context) {
    final locale = Localizations.localeOf(context).languageCode;
    final minFormatted = Formatters.currency(AppConfig.minDonationAmount, locale);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppPageBar(title: Text(context.tr('donatePlatform.title'))),
      body: _submitted
          ? Padding(
              padding: const EdgeInsets.all(AppDimens.padding),
              child: Center(
                child: Card(
                  margin: EdgeInsets.zero,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppDimens.cardRadius),
                    side: const BorderSide(color: AppColors.border),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(AppDimens.spacingXL),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.check_circle_outline,
                          size: 56,
                          color: AppColors.success,
                        ),
                        const SizedBox(height: AppDimens.spacingMD),
                        Text(
                          context.tr('donatePlatform.successTitle'),
                          style: Theme.of(context).textTheme.titleLarge,
                        ),
                        const SizedBox(height: AppDimens.spacingSM),
                        Text(
                          context.tr('donatePlatform.successBody', {
                            'amount': Formatters.currency(
                              _submittedAmount,
                              locale,
                            ),
                            'frequency': _monthly
                                ? context.tr('donatePlatform.frequency.monthly')
                                : context.tr('donatePlatform.frequency.once'),
                          }),
                          textAlign: TextAlign.center,
                          style:
                              Theme.of(context).textTheme.bodyMedium?.copyWith(
                                    color: AppColors.textSecondary,
                                  ),
                        ),
                        const SizedBox(height: AppDimens.spacingXL),
                        PrimaryButton(
                          key: const ValueKey('donate-platform-done'),
                          label: context.tr('donatePlatform.backToTransparency'),
                          onPressed: () => context.pop(),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            )
          : ListView(
              padding: const EdgeInsets.all(AppDimens.padding),
              children: [
                Container(
                  padding: const EdgeInsets.all(AppDimens.padding),
                  decoration: BoxDecoration(
                    color: AppColors.ocean.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(AppDimens.cardRadius),
                    border: Border.all(
                      color: AppColors.ocean.withValues(alpha: 0.2),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        context.tr('donatePlatform.bannerTitle'),
                        style: Theme.of(context).textTheme.titleSmall?.copyWith(
                              color: AppColors.oceanDeep,
                            ),
                      ),
                      const SizedBox(height: AppDimens.spacingXS),
                      Text(
                        context.tr('donatePlatform.bannerBody'),
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: AppColors.textPrimary,
                            ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppDimens.spacingLG),
                SegmentedButton<bool>(
                  segments: [
                    ButtonSegment<bool>(
                      value: false,
                      label: Text(context.tr('donatePlatform.frequency.once')),
                    ),
                    ButtonSegment<bool>(
                      value: true,
                      label: Text(
                        context.tr('donatePlatform.frequency.monthly'),
                      ),
                    ),
                  ],
                  selected: {_monthly},
                  onSelectionChanged: (selection) =>
                      setState(() => _monthly = selection.first),
                ),
                const SizedBox(height: AppDimens.spacingLG),
                Text(
                  context.tr('donatePlatform.amountLabel'),
                  style: Theme.of(context).textTheme.titleSmall,
                ),
                const SizedBox(height: AppDimens.spacingSM),
                Wrap(
                  spacing: AppDimens.spacingSM,
                  runSpacing: AppDimens.spacingSM,
                  children: [
                    for (final preset in AppConfig.donationPresets)
                      ChoiceChip(
                        label: Text(Formatters.currency(preset, locale)),
                        selected: _selectedPreset == preset,
                        onSelected: (_) => setState(() {
                          _selectedPreset = preset;
                          _customController.clear();
                          _showAmountError = false;
                        }),
                      ),
                  ],
                ),
                const SizedBox(height: AppDimens.spacingMD),
                TextField(
                  controller: _customController,
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  decoration: InputDecoration(
                    prefixText: 'Rp ',
                    hintText: context.tr('donatePlatform.customHint', {
                      'min': minFormatted,
                    }),
                    errorText: _showAmountError
                        ? context.tr('donatePlatform.amountError', {
                            'min': minFormatted,
                          })
                        : null,
                  ),
                  onChanged: (_) => setState(() {
                    _selectedPreset = null;
                    _showAmountError = false;
                  }),
                ),
                const SizedBox(height: AppDimens.spacingXL),
                PrimaryButton(
                  key: const ValueKey('donate-platform-submit'),
                  label: context.tr('donatePlatform.cta'),
                  onPressed: _submit,
                ),
              ],
            ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/config/app_config.dart';
import '../../../core/localization/app_localizations.dart';
import '../../../core/router/routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/formatters.dart';
import '../../../shared/widgets/app_page_bar.dart';
import '../../../shared/widgets/offline_banner.dart';
import '../../../shared/widgets/primary_button.dart';
import '../../transparency/data/transparency_repository.dart';
import '../../transparency/presentation/widgets/transparency_cover.dart';

/// Fund B (Kantong B) platform operational support page (`/donate/platform`).
///
/// Kept strictly separate from Fund A (100% project donations).
class DonatePlatformPage extends StatefulWidget {
  const DonatePlatformPage({super.key});

  @override
  State<DonatePlatformPage> createState() => _DonatePlatformPageState();
}

class _DonatePlatformPageState extends State<DonatePlatformPage> {
  static final RegExp _digits = RegExp(r'^\d+$');
  static final RegExp _groupedDigits = RegExp(r'^\d{1,3}(\.\d{3})+$');

  final _customController = TextEditingController();
  int? _selectedPreset = AppConfig.donationPresets[1];
  bool _monthly = false;
  bool _showAmountError = false;
  bool _submitting = false;
  bool _submitted = false;
  int _submittedAmount = 0;

  @override
  void dispose() {
    _customController.dispose();
    super.dispose();
  }

  int get _resolvedAmount {
    if (_selectedPreset != null) return _selectedPreset!;
    final raw = _customController.text.trim();
    final normalized = _groupedDigits.hasMatch(raw)
        ? raw.replaceAll('.', '')
        : raw;
    return _digits.hasMatch(normalized) ? int.tryParse(normalized) ?? 0 : 0;
  }

  String _frequencyLabel(BuildContext context, {bool? monthly}) => context.tr(
    (monthly ?? _monthly)
        ? 'donatePlatform.frequency.monthly'
        : 'donatePlatform.frequency.once',
  );

  void _back() {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(Routes.transparency);
    }
  }

  Future<void> _submit() async {
    if (_submitting || _submitted) return;
    final amount = _resolvedAmount;
    if (!PlatformDonationStore.instance.canRecord(amount)) {
      setState(() => _showAmountError = true);
      return;
    }
    FocusScope.of(context).unfocus();
    setState(() {
      _showAmountError = false;
      _submitting = true;
    });
    await Future<void>.delayed(AppConfig.supportSubmitDelay);
    if (!mounted) return;
    PlatformDonationStore.instance.recordContribution(amount);
    setState(() {
      _submitting = false;
      _submitted = true;
      _submittedAmount = amount;
    });
  }

  @override
  Widget build(BuildContext context) {
    final locale = Localizations.localeOf(context).languageCode;
    final minFormatted = Formatters.currency(
      AppConfig.minDonationAmount,
      locale,
    );

    return Scaffold(
      backgroundColor: context.colorScheme.surfaceContainerLowest,
      appBar: AppPageBar(
        leading: BackButton(
          style: IconButton.styleFrom(side: BorderSide.none),
          onPressed: _back,
        ),
        title: Padding(
          padding: const EdgeInsetsDirectional.only(end: AppDimens.padding),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            alignment: AlignmentDirectional.centerStart,
            child: Text(context.tr('donatePlatform.title'), maxLines: 1),
          ),
        ),
      ),
      body: Column(
        children: [
          const OfflineBanner(),
          Expanded(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 640),
                child: _submitted
                    ? SingleChildScrollView(
                        padding: const EdgeInsets.all(AppDimens.padding),
                        child: Center(
                          child: Card(
                            margin: EdgeInsets.zero,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(
                                AppDimens.cardRadius,
                              ),
                              side: BorderSide(
                                color: context.colorScheme.outlineVariant,
                              ),
                            ),
                            child: Padding(
                              padding: const EdgeInsets.all(
                                AppDimens.spacingXL,
                              ),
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
                                    style: Theme.of(context)
                                        .textTheme
                                        .titleLarge,
                                  ),
                                  const SizedBox(height: AppDimens.spacingSM),
                                  Text(
                                    context.tr('donatePlatform.successBody', {
                                      'amount': Formatters.currency(
                                        _submittedAmount,
                                        locale,
                                      ),
                                      'frequency': _frequencyLabel(context),
                                    }),
                                    textAlign: TextAlign.center,
                                    style: Theme.of(context)
                                        .textTheme
                                        .bodyMedium
                                        ?.copyWith(
                                          color: context
                                              .colorScheme
                                              .onSurfaceVariant,
                                        ),
                                  ),
                                  const SizedBox(height: AppDimens.spacingXL),
                                  PrimaryButton(
                                    key: const ValueKey('donate-platform-done'),
                                    label: context.tr(
                                      'donatePlatform.backToTransparency',
                                    ),
                                    onPressed: () =>
                                        context.go(Routes.transparency),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      )
                    : SizedBox(
                        height: double.infinity,
                        child: SingleChildScrollView(
                          padding: const EdgeInsets.all(AppDimens.padding),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              TransparencyCover(
                                photo: 'transparency/review',
                                title: context.tr('donatePlatform.bannerTitle'),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                context.tr('donatePlatform.bannerBody'),
                                style: Theme.of(context).textTheme.bodyMedium
                                    ?.copyWith(
                                      color:
                                          context.colorScheme.onSurfaceVariant,
                                      height: 1.5,
                                    ),
                              ),
                              const SizedBox(height: AppDimens.spacingLG),
                              Text(
                                context.tr('donate.frequency'),
                                style: Theme.of(context).textTheme.titleMedium
                                    ?.copyWith(fontWeight: FontWeight.w700),
                              ),
                              const SizedBox(height: AppDimens.spacingSM),
                              Wrap(
                                spacing: AppDimens.spacingSM,
                                runSpacing: AppDimens.spacingSM,
                                children: [
                                  for (final monthly in [false, true])
                                    ChoiceChip(
                                      label: Text(
                                        _frequencyLabel(
                                          context,
                                          monthly: monthly,
                                        ),
                                      ),
                                      selected: _monthly == monthly,
                                      onSelected: _submitting
                                          ? null
                                          : (selected) {
                                              if (!selected) return;
                                              setState(
                                                () => _monthly = monthly,
                                              );
                                            },
                                    ),
                                ],
                              ),
                              const SizedBox(height: AppDimens.spacingLG),
                              Text(
                                context.tr('donatePlatform.amountLabel'),
                                style: Theme.of(context).textTheme.titleMedium
                                    ?.copyWith(fontWeight: FontWeight.w700),
                              ),
                              const SizedBox(height: AppDimens.spacingSM),
                              LayoutBuilder(
                                builder: (context, bounds) {
                                  final half = (bounds.maxWidth - 12) / 2;
                                  final width =
                                      half <
                                          MediaQuery.textScalerOf(context)
                                                  .scale(103) +
                                              32
                                      ? bounds.maxWidth
                                      : half;
                                  return Wrap(
                                    spacing: 12,
                                    runSpacing: 12,
                                    children: [
                                      for (final preset
                                          in AppConfig.donationPresets)
                                        SizedBox(
                                          width: width,
                                          child: Semantics(
                                            selected: _selectedPreset == preset,
                                            child: OutlinedButton(
                                              style: OutlinedButton.styleFrom(
                                                minimumSize: const Size(0, 54),
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                      horizontal: 8,
                                                    ),
                                                shape: RoundedRectangleBorder(
                                                  borderRadius:
                                                      BorderRadius.circular(12),
                                                ),
                                                foregroundColor:
                                                    _selectedPreset == preset
                                                    ? Colors.white
                                                    : AppColors.oceanDeep,
                                                backgroundColor:
                                                    _selectedPreset == preset
                                                    ? AppColors.oceanDeep
                                                    : context
                                                          .colorScheme
                                                          .surface,
                                              ),
                                              onPressed: _submitting
                                                  ? null
                                                  : () => setState(() {
                                                      _selectedPreset = preset;
                                                      _customController.clear();
                                                      _showAmountError = false;
                                                    }),
                                              child: Wrap(
                                                alignment: WrapAlignment.center,
                                                crossAxisAlignment:
                                                    WrapCrossAlignment.center,
                                                spacing: 6,
                                                children: [
                                                  if (_selectedPreset == preset)
                                                    const Icon(
                                                      Icons
                                                          .check_circle_outline,
                                                      size: 18,
                                                      color: Colors.white,
                                                    ),
                                                  Text(
                                                    Formatters.currency(
                                                      preset,
                                                      locale,
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ),
                                          ),
                                        ),
                                    ],
                                  );
                                },
                              ),
                              const SizedBox(height: AppDimens.spacingMD),
                              TextField(
                                controller: _customController,
                                keyboardType: TextInputType.number,
                                enabled: !_submitting,
                                decoration: InputDecoration(
                                  prefixText: 'Rp ',
                                  labelText: context.tr(
                                    'donatePlatform.customHint',
                                  ),
                                  helperText: context.tr(
                                    'donatePlatform.minimum',
                                    {'min': minFormatted},
                                  ),
                                  helperMaxLines: 2,
                                  errorMaxLines: 3,
                                  errorText: _showAmountError
                                      ? context.tr(
                                          'donatePlatform.amountError',
                                          {'min': minFormatted},
                                        )
                                      : null,
                                ),
                                onChanged: (_) => setState(() {
                                  _selectedPreset = null;
                                  _showAmountError = false;
                                }),
                              ),
                            ],
                          ),
                        ),
                      ),
              ),
            ),
          ),
        ],
      ),
      bottomNavigationBar: _submitted ? null : _buildBottomBar(context, locale),
    );
  }

  Widget _buildBottomBar(BuildContext context, String locale) {
    final scheme = context.colorScheme;
    final amount = _resolvedAmount;
    return Container(
      decoration: BoxDecoration(
        color: scheme.surface,
        border: Border(top: BorderSide(color: scheme.outlineVariant)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            AppDimens.padding,
            AppDimens.spacingMD,
            AppDimens.padding,
            AppDimens.padding,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              OverflowBar(
                alignment: MainAxisAlignment.spaceBetween,
                spacing: AppDimens.spacingSM,
                children: [
                  Text(
                    _frequencyLabel(context),
                    style: Theme.of(context).textTheme.labelLarge?.copyWith(
                      fontWeight: FontWeight.w600,
                      color: context.colorScheme.onSurfaceVariant,
                    ),
                  ),
                  Text(
                    PlatformDonationStore.instance.canRecord(amount)
                        ? Formatters.currency(amount, locale)
                        : '—',
                    key: const ValueKey('p07-amount-preview'),
                    style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                      color: AppColors.oceanDeep,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppDimens.spacingMD),
              PrimaryButton(
                color: AppColors.coralDeep,
                key: const ValueKey('donate-platform-submit'),
                label: context.tr('donatePlatform.cta'),
                loading: _submitting,
                onPressed: _submit,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

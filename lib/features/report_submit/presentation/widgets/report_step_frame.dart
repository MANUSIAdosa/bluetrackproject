import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/localization/app_localizations.dart';
import 'report_draft_banner.dart';

/// Shared frame for every step of the "Lapor Temuan" wizard.
///
/// Keeps the step counter, title, helper and progress in one place, so the
/// step widgets only describe their own content.
class ReportStepFrame extends StatelessWidget {
  const ReportStepFrame({
    super.key,
    required this.step,
    required this.title,
    required this.subtitle,
    required this.child,
    this.showDraftBanner = false,
  });

  /// 1-based active step, matching [ReportWizardDraft.currentStep].
  final int step;
  final String title;
  final String subtitle;
  final bool showDraftBanner;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final scheme = context.colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return LayoutBuilder(
      builder: (context, constraints) {
        final side = ((constraints.maxWidth - 640) / 2).clamp(
          0.0,
          double.infinity,
        );
        return SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(
            AppDimens.padding + side,
            AppDimens.spacingMD,
            AppDimens.padding + side,
            AppDimens.spacingXL,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                context.tr('report_step_progress', {'n': '$step'}),
                style: textTheme.labelSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.5,
                  color: scheme.primary,
                ),
              ),
              const SizedBox(height: AppDimens.spacingXS),
              Semantics(
                header: true,
                child: Text(
                  title,
                  style: textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: scheme.onSurface,
                  ),
                ),
              ),
              const SizedBox(height: AppDimens.spacingXS),
              Text(
                subtitle,
                style: textTheme.bodyMedium?.copyWith(
                  height: 1.5,
                  color: scheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: AppDimens.spacingMD),
              Semantics(
                label:
                    '${context.tr('report_step_progress', {'n': '$step'})}: $title',
                child: ExcludeSemantics(
                  child: Row(
                    children: [
                      for (var i = 1; i <= 4; i++) ...[
                        Expanded(
                          child: Container(
                            height: 4,
                            decoration: BoxDecoration(
                              color: i <= step
                                  ? scheme.primary
                                  : scheme.outline,
                              borderRadius: BorderRadius.circular(999),
                            ),
                          ),
                        ),
                        if (i < 4) const SizedBox(width: 4),
                      ],
                    ],
                  ),
                ),
              ),
              if (showDraftBanner) ...[
                const SizedBox(height: AppDimens.spacingLG),
                const ReportDraftBanner(),
              ],
              const SizedBox(height: AppDimens.spacingXL),
              child,
            ],
          ),
        );
      },
    );
  }
}

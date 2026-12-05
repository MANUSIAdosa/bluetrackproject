import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';

import '../../../../core/localization/app_localizations.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../shared/widgets/report_metadata_chip.dart';
import '../../../../shared/widgets/report_photo_image.dart';
import '../../../project/domain/report.dart';
import '../../../project/presentation/p04_format.dart';
import '../../../project/presentation/p04_report_visuals.dart';

/// Report card in My Reports.
///
/// The category, date, status and severity come from the P04 helpers so the
/// list never drifts from the report visuals used on project pages. The photo
/// leads the card; without one the category icon fills the same slot, keeping
/// every row aligned. The card remains a full-width tap target for its detail.
class MyReportCard extends StatelessWidget {
  const MyReportCard({
    super.key,
    required this.report,
    required this.onTap,
    this.onCompletionProofTap,
  });

  final Report report;
  final VoidCallback onTap;
  final VoidCallback? onCompletionProofTap;

  @override
  Widget build(BuildContext context) {
    final languageCode = Localizations.localeOf(context).languageCode;
    final textTheme = Theme.of(context).textTheme;
    final scheme = context.colorScheme;
    final categoryColor = context.p04CategoryColor(report.category);
    final statusColor = context.p04StatusColor(report.status);

    final hasProof =
        report.status == ReportStatus.completed && report.hasCompletionProof;
    final dateLabel = P04Format.date(report.reportedAt.toLocal(), languageCode);
    final semanticsLabel =
        '${context.p04StatusLabel(report.status)}, '
        '${context.p04CategoryLabel(report.category)}, '
        '$dateLabel. ${report.title}. '
        '${context.tr('my_reports.open_detail')}.';

    return Semantics(
      key: ValueKey('my-report-${report.id}'),
      container: true,
      button: true,
      label: semanticsLabel,
      onTap: onTap,
      customSemanticsActions: hasProof
          ? {
              CustomSemanticsAction(
                label: context.tr('my_reports.completion_proof_available'),
              ): onCompletionProofTap ?? onTap,
            }
          : null,
      child: ExcludeSemantics(
        child: Card(
          margin: EdgeInsets.zero,
          clipBehavior: Clip.antiAlias,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppDimens.cardRadius),
            side: BorderSide(color: scheme.outlineVariant),
          ),
          child: InkWell(
            // Semantics lives on the wrapper above so the card exposes one
            // focusable action (plus the proof custom action).
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.all(AppDimens.spacingLG),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(12),
                        child: SizedBox(
                          width: 88,
                          height: 88,
                          child: _LeadingVisual(
                            report: report,
                            categoryColor: categoryColor,
                          ),
                        ),
                      ),
                      const SizedBox(width: AppDimens.spacingMD),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Wrap(
                              alignment: WrapAlignment.spaceBetween,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              spacing: AppDimens.spacingMD,
                              runSpacing: AppDimens.spacingXS,
                              children: [
                                ReportMetadataChip(
                                  icon: context.p04StatusIcon(report.status),
                                  label: context.p04StatusLabel(report.status),
                                  color: statusColor,
                                  foregroundColor: context.p04StatusForeground(
                                    report.status,
                                  ),
                                  iconSize: 14,
                                  fontSize: 12,
                                ),
                                Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      Icons.calendar_today_outlined,
                                      size: 14,
                                      color: scheme.onSurfaceVariant,
                                    ),
                                    const SizedBox(width: AppDimens.spacingXS),
                                    Flexible(
                                      child: Text(
                                        P04Format.dateCompact(
                                          report.reportedAt.toLocal(),
                                          languageCode,
                                        ),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: textTheme.bodySmall?.copyWith(
                                          color: scheme.onSurfaceVariant,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                            const SizedBox(height: 6),
                            Text(
                              report.title,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: textTheme.titleSmall?.copyWith(
                                height: 1.35,
                                fontWeight: FontWeight.w700,
                                color: scheme.onSurface,
                              ),
                            ),
                            const SizedBox(height: AppDimens.spacingSM),
                            _ReportMeta(report: report),
                          ],
                        ),
                      ),
                    ],
                  ),
                  if (report.status == ReportStatus.completed &&
                      report.hasCompletionProof) ...[
                    const SizedBox(height: AppDimens.spacingMD),
                    _CompletionProofMarker(
                      onTap: onCompletionProofTap ?? onTap,
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Category and severity line shared by the card body.
class _ReportMeta extends StatelessWidget {
  const _ReportMeta({required this.report});

  final Report report;

  @override
  Widget build(BuildContext context) {
    final scheme = context.colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Wrap(
      spacing: AppDimens.spacingMD,
      runSpacing: 2,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              context.p04CategoryIcon(report.category),
              size: 14,
              color: scheme.onSurfaceVariant,
            ),
            const SizedBox(width: AppDimens.spacingXS),
            Flexible(
              child: Text(
                context.p04CategoryLabel(report.category),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: textTheme.labelMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: scheme.onSurfaceVariant,
                ),
              ),
            ),
          ],
        ),
        ReportMetadataChip(
          icon: Icons.speed_outlined,
          label: context.tr('my_reports.severity_chip', {
            'level': context.p04SeverityLabel(report.severity),
          }),
          color: scheme.onSurfaceVariant,
          foregroundColor: scheme.onSurfaceVariant,
          filled: false,
          padding: EdgeInsets.zero,
          iconSize: 14,
          fontSize: 12,
          fontWeight: FontWeight.w600,
        ),
      ],
    );
  }
}

/// Photo when the report has one, otherwise the category tile.
class _LeadingVisual extends StatelessWidget {
  const _LeadingVisual({required this.report, required this.categoryColor});

  final Report report;
  final Color categoryColor;

  @override
  Widget build(BuildContext context) {
    final placeholder = ColoredBox(
      color: categoryColor.withValues(alpha: 0.12),
      child: Center(
        child: Icon(
          context.p04CategoryIcon(report.category),
          size: 32,
          color: context.p04CategoryForeground(report.category),
        ),
      ),
    );

    if (!report.hasPhoto) return placeholder;

    return Semantics(
      image: true,
      label: context.tr('my_reports.card_photo_semantics'),
      child: ExcludeSemantics(
        child: reportPhotoImage(
          path: report.photoPaths.first,
          cacheWidth: (88 * MediaQuery.devicePixelRatioOf(context)).round(),
          fit: BoxFit.cover,
          errorBuilder: (_, _, _) => placeholder,
        ),
      ),
    );
  }
}

/// Shortcut on completed reports that carry proof.
///
/// It lives on its own full-width row under the status chips, so it never
/// wraps beside them, and it opens the detail page at the proof section.
class _CompletionProofMarker extends StatelessWidget {
  const _CompletionProofMarker({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final label = context.tr('my_reports.completion_proof_available');
    final textTheme = Theme.of(context).textTheme;
    final borderRadius = BorderRadius.circular(12);

    return Semantics(
      button: true,
      label: label,
      onTap: onTap,
      child: ExcludeSemantics(
        child: Material(
          color: AppColors.success.withValues(alpha: 0.08),
          borderRadius: borderRadius,
          child: InkWell(
            key: const ValueKey('my-report-proof-marker'),
            borderRadius: borderRadius,
            onTap: onTap,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 48),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.fact_check_outlined,
                      size: 16,
                      color: AppColors.successDeep,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        label,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: textTheme.bodySmall?.copyWith(
                          fontWeight: FontWeight.w700,
                          color: AppColors.successDeep,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

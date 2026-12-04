import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:go_router/go_router.dart';
import 'package:latlong2/latlong.dart';

import '../../../core/localization/app_localizations.dart';
import '../../../core/router/routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../shared/widgets/error_state.dart';
import '../../../shared/widgets/report_metadata_chip.dart';
import '../../../shared/widgets/zoomable_photo_viewer.dart';
import '../../project/data/project_data_repositories.dart';
import '../../project/data/report_repository.dart';
import '../../project/domain/report.dart';
import '../../project/presentation/p04_format.dart';
import '../../project/presentation/p04_report_visuals.dart';
import '../data/my_reports_store.dart';

/// Full-page detail of one of the user's reports.
///
/// The card opens this route instead of a modal sheet: the report is a whole
/// field record with its own status, photo and evidence, so it gets a real
/// back stack and room to breathe. The list passes the loaded [report] so the
/// page paints instantly; deep links resolve the id from the session store and
/// then the repository.
class MyReportDetailPage extends StatefulWidget {
  const MyReportDetailPage({
    super.key,
    required this.reportId,
    this.report,
    this.repository,
    this.mapTileProvider,
    this.openCompletionProof = false,
  });

  final String reportId;
  final Report? report;
  final ReportRepository? repository;
  final TileProvider? mapTileProvider;

  /// Scrolls the completion-proof section into view when the card's proof
  /// shortcut opens this page.
  final bool openCompletionProof;

  @override
  State<MyReportDetailPage> createState() => _MyReportDetailPageState();
}

class _MyReportDetailPageState extends State<MyReportDetailPage> {
  late final ReportRepository _repository =
      widget.repository ?? ProjectDataRepositories.reports;
  final _proofSectionKey = GlobalKey();
  Report? _report;
  bool _loading = false;
  bool _error = false;
  bool _scrolledToProof = false;

  @override
  void initState() {
    super.initState();
    _report = widget.report ?? _fromStore();
    if (_report == null) _load();
  }

  Report? _fromStore() {
    for (final report in MyReportsStore.instance.reports) {
      if (report.id == widget.reportId) return report;
    }
    return null;
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = false;
    });
    try {
      final report = await _repository.getReportById(widget.reportId);
      if (!mounted) return;
      MyReportsStore.instance.addAllIfMissing([report]);
      setState(() {
        _report = report;
        _loading = false;
        _error = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = true;
      });
    }
  }

  void _scheduleProofScroll() {
    if (!widget.openCompletionProof || _scrolledToProof || _report == null) {
      return;
    }
    _scrolledToProof = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final proofContext = _proofSectionKey.currentContext;
      if (proofContext == null) return;
      unawaited(
        Scrollable.ensureVisible(
          proofContext,
          alignment: 0.08,
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOut,
        ),
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final report = _report;
    _scheduleProofScroll();

    return Scaffold(
      backgroundColor: context.colorScheme.surfaceContainerLowest,
      appBar: AppBar(
        title: Text(
          context.tr('p04_detail_title'),
          style: Theme.of(context).textTheme.titleLarge
              ?.copyWith(fontWeight: FontWeight.w800),
        ),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error || report == null
          ? ErrorState(
              message: context.tr('my_reports.load_error'),
              onRetry: _load,
            )
          : Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 640),
                child: _MyReportDetailBody(
                  report: report,
                  mapTileProvider: widget.mapTileProvider,
                  proofSectionKey: _proofSectionKey,
                ),
              ),
            ),
    );
  }
}

class _MyReportDetailBody extends StatelessWidget {
  const _MyReportDetailBody({
    required this.report,
    required this.mapTileProvider,
    required this.proofSectionKey,
  });

  final Report report;
  final TileProvider? mapTileProvider;
  final GlobalKey proofSectionKey;

  bool get _showActionsAgenda =>
      report.status == ReportStatus.followedUp ||
      report.status == ReportStatus.completed;

  @override
  Widget build(BuildContext context) {
    final lang = Localizations.localeOf(context).languageCode;
    final textTheme = Theme.of(context).textTheme;

    return SingleChildScrollView(
      key: const ValueKey('my-report-detail-scroll'),
      physics: const AlwaysScrollableScrollPhysics(
        parent: ClampingScrollPhysics(),
      ),
      padding: EdgeInsets.fromLTRB(
        AppDimens.padding,
        AppDimens.spacingMD,
        AppDimens.padding,
        AppDimens.spacingXL + MediaQuery.paddingOf(context).bottom,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _ReportPhoto(photoPaths: report.photoPaths),
          const SizedBox(height: AppDimens.spacingMD),
          Text(
            report.title,
            style: textTheme.titleLarge?.copyWith(
              height: 1.3,
              fontWeight: FontWeight.w800,
              color: context.colorScheme.onSurface,
            ),
          ),
          const SizedBox(height: 6),
          _StatusSummary(report: report),
          const SizedBox(height: AppDimens.spacingMD),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              ReportMetadataChip(
                icon: context.p04CategoryIcon(report.category),
                label: context.p04CategoryLabel(report.category),
                color: context.p04CategoryColor(report.category),
                foregroundColor: context.p04CategoryForeground(report.category),
              ),
              ReportMetadataChip(
                icon: Icons.speed_outlined,
                label: context.tr('my_reports.severity_chip', {
                  'level': context.p04SeverityLabel(report.severity),
                }),
                color: context.p04SeverityColor(report.severity),
                foregroundColor: context.p04SeverityForeground(report.severity),
              ),
            ],
          ),
          const SizedBox(height: AppDimens.spacingLG),
          _SectionCard(
            icon: Icons.timeline,
            title: context.tr('my_reports.tracker'),
            child: _StatusTracker(
              status: report.status,
              completedAt: report.completionProof?.completedAt,
              languageCode: lang,
            ),
          ),
          if (report.status == ReportStatus.completed) ...[
            const SizedBox(height: AppDimens.spacingXL),
            KeyedSubtree(
              key: proofSectionKey,
              child: _SectionCard(
                key: const ValueKey('my-report-completion-proof-section'),
                icon: Icons.fact_check_outlined,
                title: context.tr('my_reports.completion_proof'),
                child: report.completionProof == null
                    ? const _CompletionProofEmptyState()
                    : _CompletionProofDetails(
                        proof: report.completionProof!,
                        languageCode: lang,
                      ),
              ),
            ),
          ],
          const SizedBox(height: AppDimens.spacingXL),
          _SectionCard(
            icon: Icons.notes_outlined,
            title: context.tr('p04_detail_description'),
            child: Text(
              report.description,
              style: textTheme.bodyMedium?.copyWith(
                height: 1.6,
                color: context.colorScheme.onSurface,
              ),
            ),
          ),
          const SizedBox(height: AppDimens.spacingXL),
          _SectionCard(
            icon: Icons.rate_review_outlined,
            title: context.tr('p04_detail_verifier_note'),
            child: _VerifierNote(
              note: report.verifierNote,
              status: report.status,
            ),
          ),
          const SizedBox(height: AppDimens.spacingXL),
          _SectionCard(
            icon: Icons.place_outlined,
            title: context.tr('p04_detail_location'),
            child: _LocationBlock(
              report: report,
              tileProvider: mapTileProvider,
            ),
          ),
          if (_showActionsAgenda) ...[
            const SizedBox(height: AppDimens.spacingXL),
            const _OpenActionsRow(),
          ],
        ],
      ),
    );
  }
}

class _ReportPhoto extends StatelessWidget {
  const _ReportPhoto({
    required this.photoPaths,
    this.photoKey = const ValueKey('my-report-photo'),
  });

  final List<String> photoPaths;
  final Key photoKey;

  void _openViewer(BuildContext context) {
    showDialog<void>(
      context: context,
      useSafeArea: false,
      barrierDismissible: false,
      barrierColor: AppColors.textPrimary,
      builder: (dialogContext) => Dialog.fullscreen(
        backgroundColor: AppColors.textPrimary,
        child: ZoomablePhotoViewer(
          photoPaths: photoPaths,
          closeLabel: dialogContext.tr('p04_photo_close'),
          errorLabel: dialogContext.tr('p04_photo_error'),
          counterLabel: (current, total) => dialogContext.tr(
            'p04_photo_counter',
            {'current': '${current + 1}', 'total': '$total'},
          ),
          zoomHint: dialogContext.tr('p04_zoom_hint'),
          onClose: () => Navigator.of(dialogContext).pop(),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    if (photoPaths.isEmpty) {
      return const AspectRatio(aspectRatio: 16 / 9, child: _PhotoPlaceholder());
    }

    return Semantics(
      key: photoKey,
      button: true,
      label: context.tr('p04_photo_open'),
      onTap: () => _openViewer(context),
      child: ExcludeSemantics(
        child: ClipRRect(
          borderRadius: BorderRadius.circular(AppDimens.cardRadius),
          child: AspectRatio(
            aspectRatio: 16 / 9,
            child: Stack(
              fit: StackFit.expand,
              children: [
                InkWell(
                  excludeFromSemantics: true,
                  onTap: () => _openViewer(context),
                  child: Image.asset(
                    photoPaths.first,
                    fit: BoxFit.cover,
                    cacheWidth: (640 * MediaQuery.devicePixelRatioOf(context))
                        .round(),
                    frameBuilder:
                        (context, child, frame, wasSynchronouslyLoaded) {
                          if (wasSynchronouslyLoaded || frame != null) {
                            return child;
                          }
                          return ColoredBox(
                            color: context.colorScheme.surfaceContainerHighest,
                          );
                        },
                    errorBuilder: (context, error, stackTrace) =>
                        const _PhotoPlaceholder(),
                  ),
                ),
                Positioned(
                  left: 8,
                  bottom: 8,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.textPrimary.withValues(alpha: 0.62),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.zoom_in,
                          size: 14,
                          color: AppColors.surface,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          context.tr('p04_photo_open'),
                          style: textTheme.bodySmall?.copyWith(
                            fontSize: 12,
                            color: AppColors.surface,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                if (photoPaths.length > 1)
                  Positioned(
                    right: 8,
                    bottom: 8,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.textPrimary.withValues(alpha: 0.72),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        context.tr('p04_photo_counter', {
                          'current': '1',
                          'total': '${photoPaths.length}',
                        }),
                        style: textTheme.bodySmall?.copyWith(
                          fontSize: 12,
                          color: AppColors.surface,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _PhotoPlaceholder extends StatelessWidget {
  const _PhotoPlaceholder();

  @override
  Widget build(BuildContext context) {
    return Container(
      color: context.colorScheme.surfaceContainerHighest,
      alignment: Alignment.center,
      padding: const EdgeInsets.all(AppDimens.padding),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.broken_image_outlined,
            color: context.colorScheme.onSurface,
            size: 32,
          ),
          const SizedBox(height: 8),
          Text(
            context.tr('p04_photo_error'),
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodyMedium
                ?.copyWith(color: context.colorScheme.onSurface),
          ),
        ],
      ),
    );
  }
}

/// Current report status and the steps leading to it in one tracker.
class _StatusTracker extends StatelessWidget {
  const _StatusTracker({
    required this.status,
    required this.languageCode,
    this.completedAt,
  });

  final ReportStatus status;
  final String languageCode;
  final DateTime? completedAt;

  @override
  Widget build(BuildContext context) {
    final steps = ReportStatus.values;
    final currentIndex = status.index;

    return Column(
      key: const ValueKey('my-report-tracker'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var i = 0; i < steps.length; i++)
          _TrackerRow(
            status: steps[i],
            index: i,
            total: steps.length,
            reached: i <= currentIndex,
            current: i == currentIndex,
            isLast: i == steps.length - 1,
            nextReached: i + 1 <= currentIndex,
            completedAt: i == steps.length - 1 ? completedAt : null,
            languageCode: languageCode,
          ),
      ],
    );
  }
}

class _TrackerRow extends StatelessWidget {
  const _TrackerRow({
    required this.status,
    required this.index,
    required this.total,
    required this.reached,
    required this.current,
    required this.isLast,
    required this.nextReached,
    required this.languageCode,
    this.completedAt,
  });

  final ReportStatus status;

  /// Zero-based position of this step and the number of steps, announced to
  /// screen readers as "step N of TOTAL".
  final int index;
  final int total;
  final bool reached;
  final bool current;
  final bool isLast;
  final bool nextReached;
  final DateTime? completedAt;
  final String languageCode;

  /// One spoken sentence per step: position, status and whether it is the
  /// current step, already reached or not reached yet. Reached, current and
  /// pending otherwise differ only by colour and icon, which a screen reader
  /// cannot convey, so the visual row is excluded and this label replaces it.
  @override
  Widget build(BuildContext context) {
    final stateKey = current
        ? 'my_reports.tracker_step_current'
        : reached
        ? 'my_reports.tracker_step_reached'
        : 'my_reports.tracker_step_pending';
    var semanticsLabel = context.tr(stateKey, {
      'step': '${index + 1}',
      'total': '$total',
      'status': context.p04StatusLabel(status),
    });
    if (isLast && reached && completedAt != null) {
      final completedLabel = context.tr('my_reports.completed_step_date', {
        'date': P04Format.dateTime(completedAt!.toLocal(), languageCode),
      });
      semanticsLabel = '$semanticsLabel. $completedLabel';
    }

    return Semantics(
      container: true,
      selected: current,
      label: semanticsLabel,
      child: ExcludeSemantics(child: _buildVisual(context)),
    );
  }

  Widget _buildVisual(BuildContext context) {
    final color = context.p04StatusColor(status);
    final foreground = context.p04StatusForeground(status);
    final progressColor = current ? color : AppColors.inactiveTab;
    final textTheme = Theme.of(context).textTheme;

    // The row grows with its content (larger text, the completion date line)
    // and the connector stretches to meet the next node, so no step needs a
    // fixed height.
    return IntrinsicHeight(
      child: Row(
        key: ValueKey('my-report-tracker-${status.id}'),
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: 24,
            child: Column(
              children: [
                Container(
                  width: 24,
                  height: 24,
                  decoration: BoxDecoration(
                    color: reached
                        ? progressColor.withValues(alpha: 0.42)
                        : AppColors.surface,
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: reached
                          ? progressColor.withValues(alpha: 0.75)
                          : AppColors.textSecondary,
                      width: 1.5,
                    ),
                    // A soft ring marks the step the report is at right now.
                    boxShadow: current
                        ? [
                            BoxShadow(
                              color: color.withValues(alpha: 0.22),
                              spreadRadius: 4,
                            ),
                          ]
                        : null,
                  ),
                  child: reached
                      ? Icon(
                          Icons.check,
                          size: 14,
                          color: current ? foreground : AppColors.textSecondary,
                        )
                      : null,
                ),
                if (!isLast)
                  Expanded(
                    child: Container(
                      width: 2,
                      color: nextReached
                          ? AppColors.inactiveTab.withValues(alpha: 0.55)
                          : AppColors.border,
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(top: 2, bottom: isLast ? 0 : 12),
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: current
                    ? BoxDecoration(
                        color: color.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(10),
                      )
                    : null,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (current)
                      Wrap(
                        spacing: 8,
                        runSpacing: 4,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Text(
                            context.p04StatusLabel(status),
                            style: textTheme.bodyMedium?.copyWith(
                              fontWeight: FontWeight.w800,
                              color: context.colorScheme.onSurface,
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: color.withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              context.tr('my_reports.current_status'),
                              style: textTheme.labelMedium?.copyWith(
                                fontWeight: FontWeight.w700,
                                color: foreground,
                              ),
                            ),
                          ),
                        ],
                      )
                    else
                      Text(
                        context.p04StatusLabel(status),
                        style: textTheme.bodyMedium?.copyWith(
                          fontWeight: FontWeight.w600,
                          color: current
                              ? AppColors.textPrimary
                              : AppColors.textSecondary,
                        ),
                      ),
                    if (isLast && reached && completedAt != null) ...[
                      const SizedBox(height: 2),
                      Text(
                        context.tr('my_reports.completed_step_date', {
                          'date': P04Format.dateTime(
                            completedAt!.toLocal(),
                            languageCode,
                          ),
                        }),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: textTheme.bodySmall?.copyWith(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: context.p04StatusForeground(
                            ReportStatus.completed,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _StatusSummary extends StatelessWidget {
  const _StatusSummary({required this.report});

  final Report report;

  @override
  Widget build(BuildContext context) {
    final lang = Localizations.localeOf(context).languageCode;
    final latest = report.completionProof?.completedAt ?? report.reportedAt;
    final completed = report.status == ReportStatus.completed;
    final nextKey = switch (report.status) {
      ReportStatus.submitted => 'my_reports.next_step_submitted',
      ReportStatus.verified => 'my_reports.next_step_verified',
      ReportStatus.followedUp => 'my_reports.next_step_followed_up',
      ReportStatus.completed => 'my_reports.next_step_completed',
    };
    final scheme = context.colorScheme;

    return Container(
      padding: const EdgeInsets.all(AppDimens.spacingMD),
      decoration: BoxDecoration(
        color: scheme.surface,
        borderRadius: BorderRadius.circular(AppDimens.cardRadius),
        border: Border.all(color: scheme.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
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
                color: context.p04StatusColor(report.status),
                foregroundColor: context.p04StatusForeground(report.status),
              ),
              Text(
                context.tr('my_reports.last_updated', {
                  'date': P04Format.dateTime(latest.toLocal(), lang),
                }),
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  fontWeight: FontWeight.w600,
                  color: scheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppDimens.spacingSM),
          Text(
            context.tr(nextKey),
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              fontWeight: FontWeight.w700,
              color: scheme.onSurface,
            ),
          ),
          if (!completed) ...[
            const SizedBox(height: 2),
            Text(
              context.tr('my_reports.expected_window'),
              style: Theme.of(context).textTheme.bodySmall
                  ?.copyWith(color: scheme.onSurfaceVariant),
            ),
          ],
          const SizedBox(height: AppDimens.spacingSM),
          _DateRow(
            label: context.tr('my_reports.report_date'),
            value: P04Format.date(report.reportedAt.toLocal(), lang),
          ),
        ],
      ),
    );
  }
}

class _DateRow extends StatelessWidget {
  const _DateRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Row(
      children: [
        const Icon(
          Icons.calendar_today_outlined,
          size: 14,
          color: AppColors.textSecondary,
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text.rich(
            TextSpan(
              children: [
                TextSpan(
                  text: '$label: ',
                  style: textTheme.bodySmall?.copyWith(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textSecondary,
                  ),
                ),
                TextSpan(
                  text: value,
                  style: textTheme.bodySmall?.copyWith(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _VerifierNote extends StatelessWidget {
  const _VerifierNote({required this.note, required this.status});

  final String? note;
  final ReportStatus status;

  @override
  Widget build(BuildContext context) {
    final trimmed = note?.trim();
    final noNote = trimmed == null || trimmed.isEmpty;
    final waiting = noNote && status == ReportStatus.submitted;
    final message = !noNote
        ? trimmed
        : waiting
        ? context.tr('my_reports.waiting_verification')
        : context.tr('my_reports.no_verifier_note');
    final color = waiting
        ? AppColors.warningDeep
        : noNote
        ? AppColors.textSecondary
        : AppColors.ocean;
    final textTheme = Theme.of(context).textTheme;

    return Container(
      key: const ValueKey('my-report-verifier-note'),
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: waiting
            ? AppColors.warning.withValues(alpha: 0.06)
            : noNote
            ? AppColors.background
            : AppColors.ocean.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.18)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            waiting
                ? Icons.schedule
                : noNote
                ? Icons.info_outline
                : Icons.verified_outlined,
            size: 18,
            color: color,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              message,
              key: waiting
                  ? const ValueKey('my-report-waiting-verification')
                  : noNote
                  ? const ValueKey('my-report-no-verifier-note')
                  : null,
              style: textTheme.bodyMedium?.copyWith(
                height: 1.5,
                fontWeight: FontWeight.w600,
                color: noNote ? AppColors.textSecondary : AppColors.textPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _LocationBlock extends StatelessWidget {
  const _LocationBlock({required this.report, required this.tileProvider});

  final Report report;
  final TileProvider? tileProvider;

  @override
  Widget build(BuildContext context) {
    final place = [report.areaName, report.locationDetail]
        .whereType<String>()
        .map((value) => value.trim())
        .where((value) => value.isNotEmpty)
        .join(' · ');
    final label = place.isEmpty
        ? '${report.latitude.toStringAsFixed(4)}, '
              '${report.longitude.toStringAsFixed(4)}'
        : place;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          label,
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
            fontWeight: FontWeight.w600,
            color: context.colorScheme.onSurface,
          ),
        ),
        const SizedBox(height: AppDimens.spacingSM),
        Semantics(
          image: true,
          label: context.tr('my_reports.location_map_semantics', {
            'place': label,
          }),
          child: ExcludeSemantics(
            child: _MiniMap(report: report, tileProvider: tileProvider),
          ),
        ),
      ],
    );
  }
}

class _MiniMap extends StatelessWidget {
  const _MiniMap({required this.report, required this.tileProvider});

  final Report report;
  final TileProvider? tileProvider;

  @override
  Widget build(BuildContext context) {
    final point = LatLng(report.latitude, report.longitude);

    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: SizedBox(
        height: 160,
        child: Stack(
          children: [
            Positioned.fill(
              child: FlutterMap(
                key: const ValueKey('my-report-map'),
                options: MapOptions(
                  initialCenter: point,
                  initialZoom: 13,
                  interactionOptions: const InteractionOptions(
                    flags: InteractiveFlag.none,
                  ),
                  backgroundColor: AppColors.ocean.withValues(alpha: 0.08),
                ),
                children: [
                  TileLayer(
                    urlTemplate:
                        'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                    userAgentPackageName: 'app.bluetrack',
                    tileProvider: tileProvider,
                  ),
                  MarkerLayer(
                    markers: [
                      Marker(
                        point: point,
                        width: 44,
                        height: 44,
                        child: const Icon(
                          Icons.location_on,
                          key: ValueKey('my-report-marker'),
                          size: 40,
                          color: AppColors.coralDeep,
                          shadows: [
                            Shadow(
                              color: Colors.black26,
                              blurRadius: 6,
                              offset: Offset(0, 2),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            Positioned(
              right: 6,
              bottom: 4,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                color: AppColors.surface.withValues(alpha: 0.94),
                child: Text(
                  '© OpenStreetMap',
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: context.colorScheme.onSurface,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _OpenActionsRow extends StatelessWidget {
  const _OpenActionsRow();

  @override
  Widget build(BuildContext context) {
    final borderRadius = BorderRadius.circular(AppDimens.cardRadius);

    return Material(
      color: AppColors.ocean.withValues(alpha: 0.06),
      borderRadius: borderRadius,
      child: InkWell(
        key: const ValueKey('my-report-open-actions'),
        borderRadius: borderRadius,
        onTap: () => context.go(Routes.actionAgenda),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            borderRadius: borderRadius,
            border: Border.all(color: AppColors.ocean.withValues(alpha: 0.2)),
          ),
          child: Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: AppColors.ocean.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(
                  Icons.volunteer_activism_outlined,
                  size: 18,
                  color: AppColors.ocean,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      context.tr('my_reports.open_actions'),
                      style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      context.tr('my_reports.open_actions_hint'),
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        fontSize: 12,
                        height: 1.35,
                        color: context.colorScheme.onPrimaryContainer,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              const Icon(Icons.chevron_right, size: 20, color: AppColors.ocean),
            ],
          ),
        ),
      ),
    );
  }
}

class _CompletionProofEmptyState extends StatelessWidget {
  const _CompletionProofEmptyState();

  @override
  Widget build(BuildContext context) {
    return Container(
      key: const ValueKey('my-report-completion-proof-empty'),
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.info_outline, color: AppColors.textSecondary),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              context.tr('my_reports.completion_proof_missing'),
              style: Theme.of(context).textTheme.bodyMedium
                  ?.copyWith(height: 1.45, color: AppColors.textSecondary),
            ),
          ),
        ],
      ),
    );
  }
}

class _CompletionProofDetails extends StatelessWidget {
  const _CompletionProofDetails({
    required this.proof,
    required this.languageCode,
  });

  final CompletionProof proof;
  final String languageCode;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (proof.photoPaths.isEmpty)
          const _CompletionProofPhotoMissing()
        else ...[
          Text(
            context.tr('my_reports.completion_proof_photo_caption'),
            style: textTheme.labelLarge?.copyWith(
              fontWeight: FontWeight.w700,
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 8),
          _ReportPhoto(
            photoPaths: proof.photoPaths,
            photoKey: const ValueKey('my-report-proof-photo'),
          ),
        ],
        const SizedBox(height: 12),
        Text(
          context.tr('my_reports.completion_proof_note'),
          style: textTheme.labelLarge?.copyWith(
            fontWeight: FontWeight.w700,
            color: AppColors.textSecondary,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          proof.note,
          style: textTheme.bodyMedium?.copyWith(
            height: 1.5,
            color: AppColors.textPrimary,
          ),
        ),
        const SizedBox(height: 12),
        _CompletionProofInfoRow(
          icon: Icons.calendar_today_outlined,
          label: context.tr('my_reports.completion_date'),
          value: P04Format.dateTime(proof.completedAt.toLocal(), languageCode),
        ),
        const SizedBox(height: 8),
        _CompletionProofInfoRow(
          icon: Icons.person_outline,
          label: context.tr('my_reports.completion_by'),
          value: proof.completedBy,
        ),
      ],
    );
  }
}

class _CompletionProofPhotoMissing extends StatelessWidget {
  const _CompletionProofPhotoMissing();

  @override
  Widget build(BuildContext context) {
    return AspectRatio(
      aspectRatio: 16 / 9,
      child: Container(
        alignment: Alignment.center,
        padding: const EdgeInsets.all(AppDimens.padding),
        decoration: BoxDecoration(
          color: context.colorScheme.surfaceContainerHighest,
          borderRadius: BorderRadius.circular(AppDimens.cardRadius),
        ),
        child: Text(
          context.tr('my_reports.completion_photo_missing'),
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.bodyMedium
              ?.copyWith(color: context.colorScheme.onSurface),
        ),
      ),
    );
  }
}

class _CompletionProofInfoRow extends StatelessWidget {
  const _CompletionProofInfoRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 16, color: AppColors.textSecondary),
        const SizedBox(width: 8),
        Text(
          '$label: ',
          style: Theme.of(context).textTheme.bodySmall
              ?.copyWith(fontSize: 12, color: AppColors.textSecondary),
        ),
        Expanded(
          child: Text(
            value,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: AppColors.textPrimary,
            ),
          ),
        ),
      ],
    );
  }
}

/// One titled section of the report dossier.
class _SectionCard extends StatelessWidget {
  const _SectionCard({
    super.key,
    required this.icon,
    required this.title,
    required this.child,
  });

  final IconData icon;
  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final scheme = context.colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Icon(icon, size: 18, color: scheme.primary),
            const SizedBox(width: AppDimens.spacingSM),
            Expanded(
              child: Text(
                title,
                style: Theme.of(context).textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w800,
                  color: scheme.onSurface,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: AppDimens.spacingSM),
        child,
      ],
    );
  }
}

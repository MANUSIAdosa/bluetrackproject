import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:go_router/go_router.dart';
import 'package:latlong2/latlong.dart';

import '../../../core/localization/app_localizations.dart';
import '../../../core/router/routes.dart';
import '../../../core/state/app_state.dart';
import '../../../core/theme/app_colors.dart';
import '../../../shared/widgets/empty_state.dart';
import '../../../shared/widgets/error_state.dart';
import '../../../shared/widgets/login_prompt_card.dart';
import '../../../shared/widgets/report_metadata_chip.dart';
import '../../../shared/widgets/report_photo_image.dart';
import '../../../shared/widgets/zoomable_photo_viewer.dart';
import '../../project/data/project_data_repositories.dart';
import '../../project/data/report_repository.dart';
import '../../project/domain/data_failure.dart';
import '../../project/domain/report.dart';
import '../../project/presentation/p04_format.dart';
import '../../project/presentation/p04_report_visuals.dart';
import '../data/my_reports_config.dart';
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
    this.userId = kMockCurrentUserId,
  });

  final String reportId;
  final Report? report;
  final ReportRepository? repository;
  final TileProvider? mapTileProvider;

  /// Owner used for the detail gate. Defaults to the mock session id; the
  /// router can pass the real authenticated user id once auth exposes one.
  final String userId;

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
  bool _notFound = false;
  bool _scrolledToProof = false;
  int _requestId = 0;

  @override
  void initState() {
    super.initState();
    AuthController.instance.addListener(_onAuthChanged);
    if (!AuthController.instance.signedIn) return;
    final passed = widget.report;
    if (passed != null && passed.reporterId != widget.userId) {
      _notFound = true;
      return;
    }
    _report = passed ?? _fromStore();
    if (_report == null) _load();
  }

  @override
  void dispose() {
    AuthController.instance.removeListener(_onAuthChanged);
    super.dispose();
  }

  void _onAuthChanged() {
    if (!mounted) return;
    if (!AuthController.instance.signedIn) {
      setState(() {
        _requestId++;
        _report = null;
        _loading = false;
        _error = false;
        _notFound = false;
      });
      return;
    }
    if (_report == null && !_loading && !_notFound && !_error) _load();
  }

  Report? _fromStore() {
    for (final report in MyReportsStore.instance.reports) {
      if (report.id == widget.reportId && report.reporterId == widget.userId) {
        return report;
      }
    }
    return null;
  }

  Future<void> _load() async {
    final requestId = ++_requestId;
    setState(() {
      // Pull-to-refresh keeps the dossier on screen; only a first load or a
      // retry after failure shows the full-page spinner.
      _loading = _report == null;
      _error = false;
      _notFound = false;
    });
    try {
      final report = await _repository.getReportById(widget.reportId);
      if (!mounted || requestId != _requestId) return;
      if (report.reporterId != widget.userId) {
        setState(() {
          _report = null;
          _loading = false;
          _notFound = true;
        });
        return;
      }
      MyReportsStore.instance.addAllIfMissing([report]);
      setState(() {
        _report = report;
        _loading = false;
        _error = false;
        _notFound = false;
      });
    } on ReportNotFoundException {
      if (!mounted || requestId != _requestId) return;
      setState(() {
        _report = null;
        _loading = false;
        _notFound = true;
      });
    } catch (_) {
      if (!mounted || requestId != _requestId) return;
      final hadReport = _report != null;
      setState(() {
        _loading = false;
        // A failed refresh keeps the cached dossier on screen; only a first
        // load with nothing to show becomes the error state.
        _error = !hadReport;
      });
      if (hadReport) {
        final messenger = ScaffoldMessenger.maybeOf(context);
        messenger
          ?..hideCurrentSnackBar()
          ..showSnackBar(
            SnackBar(
              content: Text(context.tr('my_reports.refresh_failed')),
              action: SnackBarAction(
                label: context.tr('common.retry'),
                onPressed: _load,
              ),
            ),
          );
      }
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
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: Theme.of(context).textTheme.titleLarge
              ?.copyWith(fontSize: 20, fontWeight: FontWeight.w800),
        ),
      ),
      body: ListenableBuilder(
        listenable: AuthController.instance,
        builder: (context, _) {
          if (!AuthController.instance.signedIn) {
            return SingleChildScrollView(
              padding: const EdgeInsets.all(AppDimens.padding),
              child: LoginPromptCard(
                returnLocation: Routes.myReportDetailUrl(widget.reportId),
              ),
            );
          }
          if (_loading) {
            return const Center(child: CircularProgressIndicator());
          }
          if (_notFound || (!_error && report == null)) {
            return EmptyState(
              icon: Icons.search_off,
              message: context.tr('p04_detail_not_found'),
              actionLabel: context.tr('common.back'),
              onAction: () => context.go(Routes.myReports),
            );
          }
          if (_error || report == null) {
            return ErrorState(
              message: context.tr('my_reports.load_error'),
              onRetry: _load,
            );
          }
          return RefreshIndicator(
            onRefresh: _load,
            child: Center(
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
        },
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
          // The dossier opens with identity and status, not the photo. A
          // citizen checking on a report sees the answer before the evidence.
          _ReportMasthead(report: report),
          const SizedBox(height: AppDimens.spacingXL),
          // The organization's response is the answer a returning citizen
          // came for; progress is supporting context.
          _SectionCard(
            icon: Icons.rate_review_outlined,
            title: context.tr('my_reports.verification_response'),
            child: _VerifierNote(report: report),
          ),
          const SizedBox(height: AppDimens.spacingXL),
          _SectionCard(
            icon: Icons.timeline,
            title: context.tr('my_reports.tracker'),
            child: _ProgressSummary(report: report),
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
          if (report.hasPhoto) ...[
            const SizedBox(height: AppDimens.spacingXL),
            Text(
              context.tr('p04_photo_label'),
              style: textTheme.labelMedium?.copyWith(
                fontWeight: FontWeight.w700,
                color: context.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              context.tr('my_reports.photo_provenance', {
                'name': report.reporterName,
              }),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: textTheme.bodySmall?.copyWith(
                color: context.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: AppDimens.spacingSM),
            _ReportPhoto(
              photoPaths: report.photoPaths,
              semanticLabel: [
                context.tr('my_reports.photo_evidence_semantics'),
                if (report.photoPaths.length > 1)
                  context.tr('p04_photo_counter', {
                    'current': '1',
                    'total': '${report.photoPaths.length}',
                  }),
              ].join(' '),
            ),
          ],
          const SizedBox(height: AppDimens.spacingXL),
          _SectionCard(
            icon: Icons.notes_outlined,
            title: context.tr('p04_detail_description'),
            child: Text(
              report.description,
              style: textTheme.bodyMedium?.copyWith(
                height: 1.5,
                color: context.colorScheme.onSurface,
              ),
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
    this.semanticLabel,
  });

  final List<String> photoPaths;
  final Key photoKey;

  /// Distinguishes the evidence photo from the completion-proof photo for
  /// screen readers; the visible overlay still names the zoom action.
  final String? semanticLabel;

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
      label: semanticLabel ?? context.tr('p04_photo_open'),
      onTap: () => _openViewer(context),
      child: ExcludeSemantics(
        child: ClipRRect(
          borderRadius: BorderRadius.circular(AppDimens.cardRadius),
          child: LayoutBuilder(
            builder: (context, constraints) {
              final photoHeight = constraints.maxWidth * 9 / 16;
              return SizedBox(
                height: photoHeight,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    InkWell(
                      excludeFromSemantics: true,
                      onTap: () => _openViewer(context),
                      child: reportPhotoImage(
                        path: photoPaths.first,
                        fit: BoxFit.cover,
                        cacheWidth:
                            ((MediaQuery.sizeOf(context).width -
                                            AppDimens.padding * 2)
                                        .clamp(0.0, 640.0) *
                                    MediaQuery.devicePixelRatioOf(context))
                                .round(),
                        frameBuilder:
                            (context, child, frame, wasSynchronouslyLoaded) {
                              if (wasSynchronouslyLoaded || frame != null) {
                                return child;
                              }
                              return ColoredBox(
                                color:
                                    context.colorScheme.surfaceContainerHighest,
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
                            color: AppColors.textPrimary.withValues(
                              alpha: 0.72,
                            ),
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
              );
            },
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
class _ProgressSummary extends StatelessWidget {
  const _ProgressSummary({required this.report});

  final Report report;

  @override
  Widget build(BuildContext context) {
    final scheme = context.colorScheme;
    final accent = context.p04StatusForeground(report.status);
    final index = report.status.index;
    final total = ReportStatus.values.length;
    final completion = report.completionProof?.completedAt;
    final lang = Localizations.localeOf(context).languageCode;
    final stageKeys = [
      'my_reports.stage_submitted',
      'my_reports.stage_verified',
      'my_reports.stage_followed_up',
      'my_reports.stage_completed',
    ];
    final stages = [for (final key in stageKeys) context.tr(key)];
    final position = context.tr('my_reports.progress_position', {
      'step': '${index + 1}',
      'total': '$total',
    });
    final completionLabel = completion == null
        ? null
        : context.tr('my_reports.completed_step_date', {
            'date': P04Format.dateTime(completion.toLocal(), lang),
          });
    final semanticsLabel = [
      position,
      stages.join(', '),
      context.p04StatusLabel(report.status),
      ?completionLabel,
    ].join('. ');
    return Semantics(
      label: semanticsLabel,
      child: ExcludeSemantics(
        child: Column(
          key: const ValueKey('my-report-progress'),
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // A position strip, not a history: no checkmarks or per-step dates
            // the model cannot support.
            Row(
              children: [
                for (var i = 0; i < total; i++) ...[
                  Expanded(
                    child: Container(
                      height: 4,
                      decoration: BoxDecoration(
                        color: i <= index ? accent : scheme.outline,
                        borderRadius: BorderRadius.circular(999),
                      ),
                    ),
                  ),
                  if (i < total - 1) const SizedBox(width: 4),
                ],
              ],
            ),
            const SizedBox(height: AppDimens.spacingSM),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (var i = 0; i < total; i++)
                  Expanded(
                    child: Text(
                      stages[i],
                      textAlign: TextAlign.center,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        fontWeight: i == index
                            ? FontWeight.w700
                            : FontWeight.w600,
                        color: i == index
                            ? scheme.onSurface
                            : scheme.onSurfaceVariant,
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: AppDimens.spacingSM),
            Text(
              position,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                fontWeight: FontWeight.w700,
                color: scheme.onSurface,
              ),
            ),
            if (completionLabel != null) ...[
              const SizedBox(height: 2),
              Text(
                completionLabel,
                style: Theme.of(context).textTheme.bodySmall
                    ?.copyWith(color: scheme.onSurfaceVariant),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

String _placeLabel(Report report) {
  final place = [report.areaName, report.locationDetail]
      .whereType<String>()
      .map((value) => value.trim())
      .where((value) => value.isNotEmpty)
      .join(' · ');
  return place.isEmpty
      ? '${report.latitude.toStringAsFixed(4)}, '
            '${report.longitude.toStringAsFixed(4)}'
      : place;
}

class _ReportMasthead extends StatelessWidget {
  const _ReportMasthead({required this.report});

  final Report report;

  @override
  Widget build(BuildContext context) {
    final lang = Localizations.localeOf(context).languageCode;
    final updatedAt = report.completionProof?.completedAt;
    final completed = report.status == ReportStatus.completed;
    final nextKey = completed && !report.hasCompletionProof
        ? 'my_reports.next_step_completed_no_proof'
        : switch (report.status) {
            ReportStatus.submitted => 'my_reports.next_step_submitted',
            ReportStatus.verified => 'my_reports.next_step_verified',
            ReportStatus.followedUp => 'my_reports.next_step_followed_up',
            ReportStatus.completed => 'my_reports.next_step_completed',
          };
    final scheme = context.colorScheme;
    final statusColor = context.p04StatusColor(report.status);
    final textTheme = Theme.of(context).textTheme;
    final metrics = [
      if (report.wasteKg != null)
        '${context.tr('p04_detail_waste')}: '
            '${P04Format.number(report.wasteKg!, lang)} kg',
      if (report.areaM2 != null)
        '${context.tr('p04_detail_area')}: '
            '${P04Format.number(report.areaM2!, lang)} m²',
    ].join(' · ');

    return Container(
      padding: const EdgeInsets.all(AppDimens.spacingLG),
      decoration: BoxDecoration(
        color: scheme.surface,
        borderRadius: BorderRadius.circular(AppDimens.cardRadius),
        border: Border.all(color: statusColor.withValues(alpha: 0.28)),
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
                color: statusColor,
                foregroundColor: context.p04StatusForeground(report.status),
                iconSize: 15,
                fontSize: 12,
                fontWeight: FontWeight.w800,
              ),
              Text(
                context.tr('my_reports.reference', {
                  'id': report.id.toUpperCase(),
                }),
                style: textTheme.labelSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.4,
                  color: scheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppDimens.spacingMD),
          Semantics(
            header: true,
            child: Text(
              report.title,
              style: textTheme.headlineSmall?.copyWith(
                height: 1.2,
                fontWeight: FontWeight.w800,
                color: scheme.onSurface,
              ),
            ),
          ),
          const SizedBox(height: AppDimens.spacingSM),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              ReportMetadataChip(
                icon: context.p04CategoryIcon(report.category),
                label: context.p04CategoryLabel(report.category),
                color: scheme.onSurfaceVariant,
                foregroundColor: scheme.onSurfaceVariant,
                filled: false,
                padding: EdgeInsets.zero,
                iconSize: 14,
                fontSize: 12,
                fontWeight: FontWeight.w600,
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
          ),
          const SizedBox(height: AppDimens.spacingMD),
          _FactRow(
            icon: Icons.person_outline,
            text:
                '${context.tr('p04_detail_reporter')}: ${report.reporterName}',
          ),
          const SizedBox(height: 4),
          _FactRow(
            icon: Icons.place_outlined,
            text:
                '${context.tr('p04_detail_location')}: ${_placeLabel(report)}',
            maxLines: 2,
          ),
          if (metrics.isNotEmpty) ...[
            const SizedBox(height: 4),
            _FactRow(icon: Icons.straighten, text: metrics, maxLines: 2),
          ],
          const SizedBox(height: AppDimens.spacingSM),
          _DateRow(
            label: context.tr('my_reports.report_date'),
            value: P04Format.date(report.reportedAt.toLocal(), lang),
          ),
          const SizedBox(height: AppDimens.spacingLG),
          // A hairline separates identity from progress. The old tinted panel
          // was a card inside the card; the dossier stays one surface.
          Divider(height: 1, color: scheme.outlineVariant),
          const SizedBox(height: AppDimens.spacingMD),
          if (updatedAt != null) ...[
            Text(
              context.tr('my_reports.last_updated', {
                'date': P04Format.dateTime(updatedAt.toLocal(), lang),
              }),
              style: textTheme.bodySmall?.copyWith(
                fontWeight: FontWeight.w600,
                color: scheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: AppDimens.spacingXS),
          ],
          Text(
            context.tr(nextKey),
            style: textTheme.bodyLarge?.copyWith(
              fontWeight: FontWeight.w700,
              color: scheme.onSurface,
            ),
          ),
        ],
      ),
    );
  }
}

class _FactRow extends StatelessWidget {
  const _FactRow({required this.icon, required this.text, this.maxLines = 1});

  final IconData icon;
  final String text;
  final int maxLines;

  @override
  Widget build(BuildContext context) {
    final scheme = context.colorScheme;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 1),
          child: Icon(icon, size: 14, color: scheme.onSurfaceVariant),
        ),
        const SizedBox(width: 6),
        Expanded(
          child: Text(
            text,
            maxLines: maxLines,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.bodySmall
                ?.copyWith(color: scheme.onSurfaceVariant),
          ),
        ),
      ],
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
                    fontWeight: FontWeight.w600,
                    color: AppColors.textSecondary,
                  ),
                ),
                TextSpan(
                  text: value,
                  style: textTheme.bodySmall?.copyWith(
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
  const _VerifierNote({required this.report});

  final Report report;

  @override
  Widget build(BuildContext context) {
    final scheme = context.colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final trimmed = report.verifierNote?.trim();
    final hasNote = trimmed != null && trimmed.isNotEmpty;
    final waiting = !hasNote && report.status == ReportStatus.submitted;
    final message = hasNote
        ? trimmed
        : waiting
        ? context.tr('my_reports.waiting_verification')
        : context.tr('my_reports.verified_without_note');
    final accent = hasNote
        ? scheme.onSecondaryContainer
        : scheme.onSurfaceVariant;
    final verifiedAt = report.verifiedAt;

    return Container(
      key: const ValueKey('my-report-verifier-note'),
      width: double.infinity,
      padding: const EdgeInsets.all(AppDimens.spacingMD),
      decoration: BoxDecoration(
        color: hasNote
            ? Color.alphaBlend(
                scheme.secondary.withValues(alpha: 0.05),
                scheme.surface,
              )
            : scheme.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: hasNote
              ? accent.withValues(alpha: 0.18)
              : scheme.outlineVariant,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(
                hasNote
                    ? Icons.verified_outlined
                    : waiting
                    ? Icons.schedule
                    : Icons.check_circle_outline,
                size: 18,
                color: accent,
              ),
              const SizedBox(width: AppDimens.spacingSM),
              Expanded(
                child: Text(
                  message,
                  key: waiting
                      ? const ValueKey('my-report-waiting-verification')
                      : !hasNote
                      ? const ValueKey('my-report-no-verifier-note')
                      : null,
                  style: textTheme.bodyMedium?.copyWith(
                    height: 1.6,
                    fontWeight: FontWeight.w400,
                    color: scheme.onSurface,
                  ),
                ),
              ),
            ],
          ),
          if (hasNote && (report.verifiedBy != null || verifiedAt != null)) ...[
            const SizedBox(height: AppDimens.spacingSM),
            Text(
              [
                if (report.verifiedBy != null)
                  context.tr('my_reports.verified_by', {
                    'name': report.verifiedBy!,
                  }),
                if (verifiedAt != null)
                  P04Format.dateTime(
                    verifiedAt.toLocal(),
                    Localizations.localeOf(context).languageCode,
                  ),
              ].join(' · '),
              style: textTheme.bodySmall?.copyWith(
                fontWeight: FontWeight.w600,
                color: scheme.onSurfaceVariant,
              ),
            ),
          ],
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
    final label = _placeLabel(report);
    final hasPlaceName =
        (report.areaName?.trim().isNotEmpty ?? false) ||
        (report.locationDetail?.trim().isNotEmpty ?? false);
    final visibleLabel = hasPlaceName
        ? label
        : '${context.tr('my_reports.coordinates')}: $label';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          visibleLabel,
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
        // `/actions` is a StatefulShellRoute branch, not a poppable page.
        // Pushing it from this root-level detail route leaves the router with
        // no valid page (red error screen), so switch to the Aksi tab instead.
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
            semanticLabel: context.tr('my_reports.photo_proof_semantics'),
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
              child: Semantics(
                header: true,
                child: Text(
                  title,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: scheme.onSurface,
                  ),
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

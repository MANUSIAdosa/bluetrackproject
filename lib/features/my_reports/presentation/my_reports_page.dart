import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/localization/app_localizations.dart';
import '../../../core/router/routes.dart';
import '../../../core/state/app_state.dart';
import '../../../core/theme/app_colors.dart';
import '../../../shared/widgets/empty_state.dart';
import '../../../shared/widgets/error_state.dart';
import '../../../shared/widgets/login_prompt_card.dart';
import '../../../shared/widgets/skeleton.dart';
import '../../project/data/project_data_repositories.dart';
import '../../project/data/report_repository.dart';
import '../../project/domain/report.dart';
import '../../project/presentation/p04_format.dart';
import '../../project/presentation/p04_report_visuals.dart';
import '../data/my_reports_config.dart';
import '../data/my_reports_store.dart';
import 'widgets/my_report_card.dart';

/// Widest the report list grows. On tablets the cards stay centred instead of
/// stretching edge to edge; on phones the normal page padding applies.
const double _kMaxListWidth = 640;

/// Padding shared by the report list and its skeleton, so the placeholder
/// lines up with the real cards. The bottom keeps the last card clear of the
/// floating action button and the system inset.
double _sideInset(BuildContext context) {
  final width = MediaQuery.sizeOf(context).width;
  return width > _kMaxListWidth + AppDimens.padding * 2
      ? (width - _kMaxListWidth) / 2
      : AppDimens.padding;
}

EdgeInsets _listPadding(BuildContext context) {
  final side = _sideInset(context);
  final bottom = 96 + MediaQuery.paddingOf(context).bottom;
  return EdgeInsets.fromLTRB(side, 12, side, bottom);
}

/// My Reports — the signed-in user's citizen reports.
///
/// The page is protected: signed-out visitors see the same login prompt as My
/// Impact and return here after signing in. The repository seeds the shared
/// session collection; both this page and the submit flow then read/write the
/// same [MyReportsStore]. The status filter is applied locally.
class MyReportsPage extends StatefulWidget {
  const MyReportsPage({
    super.key,
    this.repository,
    this.store,
    this.userId = kMockCurrentUserId,
  });

  /// Repository used to seed the session collection with bundled mock reports.
  final ReportRepository? repository;

  /// Session collection shared with the report submission flow.
  final MyReportsStore? store;

  /// Owner of the reports. Mock auth has no profile yet, so this defaults to
  /// the mock user id; [kMockCurrentUserId] documents the replacement point.
  final String userId;

  @override
  State<MyReportsPage> createState() => _MyReportsPageState();
}

class _MyReportsPageState extends State<MyReportsPage> {
  late final ReportRepository _repository =
      widget.repository ?? ProjectDataRepositories.reports;
  late final MyReportsStore _store = widget.store ?? MyReportsStore.instance;

  List<Report>? _reports;
  bool _loading = false;
  bool _error = false;
  ReportStatus? _selectedStatus;
  int _requestId = 0;

  @override
  void initState() {
    super.initState();
    AuthController.instance.addListener(_onAuthChanged);
    _store.addListener(_onStoreChanged);
    if (AuthController.instance.signedIn) {
      final cachedReports = _reportsForUser();
      if (cachedReports.isNotEmpty) _reports = cachedReports;
      _load();
    }
  }

  @override
  void dispose() {
    AuthController.instance.removeListener(_onAuthChanged);
    _store.removeListener(_onStoreChanged);
    super.dispose();
  }

  void _onAuthChanged() {
    if (!mounted) return;
    if (!AuthController.instance.signedIn) {
      setState(() {
        _reports = null;
        _loading = false;
        _error = false;
        _selectedStatus = null;
        _requestId++;
      });
      return;
    }
    if (_reports == null && !_loading) {
      final cachedReports = _reportsForUser();
      if (cachedReports.isNotEmpty) {
        setState(() => _reports = cachedReports);
      }
      _load();
    }
  }

  void _onStoreChanged() {
    if (!mounted || !AuthController.instance.signedIn) return;
    final reports = _reportsForUser();
    setState(() {
      _reports = reports;
      if (reports.isNotEmpty) {
        _loading = false;
        _error = false;
      }
    });
  }

  List<Report> _reportsForUser() {
    final reports =
        _store.reports
            .where((report) => report.reporterId == widget.userId)
            .toList()
          ..sort((a, b) => b.reportedAt.compareTo(a.reportedAt));
    return reports;
  }

  Future<void> _load({bool showSkeleton = true}) async {
    final requestId = ++_requestId;
    setState(() {
      _loading = showSkeleton && _reports == null;
      _error = false;
    });

    try {
      final seedReports = await _repository.getReportsByUser(widget.userId);
      if (!mounted || requestId != _requestId) return;
      _store.addAllIfMissing(seedReports);
      setState(() {
        _reports = _reportsForUser();
        _loading = false;
      });
    } catch (_) {
      if (!mounted || requestId != _requestId) return;
      final cachedReports = _reportsForUser();
      setState(() {
        _reports = cachedReports.isEmpty ? null : cachedReports;
        _loading = false;
        _error = cachedReports.isEmpty;
      });
    }
  }

  void _selectFilter(String id) {
    setState(() {
      _selectedStatus = id == 'all' ? null : ReportStatus.fromId(id);
    });
  }

  Future<void> _openReportForm() async {
    await context.push<void>(Routes.report);
  }

  void _openReport(Report report, {bool proof = false}) {
    final url = proof
        ? Routes.myReportDetailProofUrl(report.id)
        : Routes.myReportDetailUrl(report.id);
    context.push<void>(url, extra: report);
  }

  List<Report> _visibleReports(List<Report> reports) {
    final selected = _selectedStatus;
    if (selected == null) return reports;
    return reports.where((report) => report.status == selected).toList();
  }

  Widget _refreshableState(BuildContext context, Widget state) {
    return RefreshIndicator(
      onRefresh: () => _load(showSkeleton: false),
      child: LayoutBuilder(
        builder: (context, constraints) => ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          children: [SizedBox(height: constraints.maxHeight, child: state)],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: AuthController.instance,
      builder: (context, _) {
        final signedIn = AuthController.instance.signedIn;
        final textTheme = Theme.of(context).textTheme;
        final reports = signedIn ? _reports : null;
        final selected = _selectedStatus;
        final visible = reports == null ? null : _visibleReports(reports);
        // With no reports at all the empty state already owns the create
        // action; when a filter hides every report the page must not invite
        // another report, so the floating action stays out of both states.
        final showCreateAction = visible != null && visible.isNotEmpty;

        final subtitle = reports == null
            ? null
            : selected == null
            ? context.tr(
                reports.length == 1
                    ? 'my_reports.count_one'
                    : 'my_reports.count',
                {'n': '${reports.length}'},
              )
            : context.tr(
                visible!.length == 1
                    ? 'my_reports.filtered_count_one'
                    : 'my_reports.filtered_count',
                {
                  'status': context.p04StatusLabel(selected),
                  'n': '${visible.length}',
                },
              );

        final scheme = context.colorScheme;
        return Scaffold(
          backgroundColor: scheme.surfaceContainerLowest,
          appBar: AppBar(
            titleSpacing: AppDimens.padding,
            title: Text(
              context.tr('detail.myReports'),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w800,
                color: scheme.onSurface,
              ),
            ),
          ),
          floatingActionButton: showCreateAction
              ? FloatingActionButton(
                  key: const ValueKey('my-reports-create'),
                  tooltip: context.tr('my_reports.create'),
                  onPressed: _openReportForm,
                  child: const Icon(Icons.add),
                )
              : null,
          body: !signedIn
              ? SingleChildScrollView(
                  padding: const EdgeInsets.all(AppDimens.padding),
                  child: LoginPromptCard(returnLocation: Routes.myReports),
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (subtitle != null) _CountHeader(countLabel: subtitle),
                    if (reports != null && reports.isNotEmpty)
                      _StatusRail(
                        reports: reports,
                        selected: selected,
                        onSelected: _selectFilter,
                      ),
                    Expanded(child: _buildBody(context, reports)),
                  ],
                ),
        );
      },
    );
  }

  Widget _buildBody(BuildContext context, List<Report>? reports) {
    if (_loading) return const _MyReportsSkeleton();

    if (_error) {
      return ErrorState(
        message: context.tr('my_reports.load_error'),
        onRetry: _load,
      );
    }

    final all = reports ?? const <Report>[];
    if (all.isEmpty) {
      return _refreshableState(
        context,
        EmptyState(
          icon: Icons.waves,
          title: context.tr('my_reports.empty_title'),
          message: context.tr('my_reports.empty'),
          actionLabel: context.tr('my_reports.create'),
          onAction: _openReportForm,
        ),
      );
    }

    final selected = _selectedStatus;
    final visible = _visibleReports(all);

    // Reports exist but none match the active status: the user can clear the
    // filter, but nothing here invites another report.
    if (visible.isEmpty && selected != null) {
      return _refreshableState(
        context,
        EmptyState(
          icon: Icons.filter_alt_off_outlined,
          message: context.tr('my_reports.empty_filter', {
            'status': context.p04StatusLabel(selected),
          }),
          actionLabel: context.tr('my_reports.show_all'),
          onAction: () => _selectFilter('all'),
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: () => _load(showSkeleton: false),
      child: ListView.separated(
        key: const ValueKey('my-reports-list'),
        physics: const AlwaysScrollableScrollPhysics(),
        padding: _listPadding(context),
        itemCount: visible.length,
        separatorBuilder: (_, _) => const SizedBox(height: AppDimens.gap),
        itemBuilder: (context, index) {
          final report = visible[index];
          return MyReportCard(
            report: report,
            onTap: () => _openReport(report),
            onCompletionProofTap:
                report.status == ReportStatus.completed &&
                    report.hasCompletionProof
                ? () => _openReport(report, proof: true)
                : null,
          );
        },
      ),
    );
  }
}

class _StatusRail extends StatelessWidget {
  const _StatusRail({
    required this.reports,
    required this.selected,
    required this.onSelected,
  });

  final List<Report> reports;
  final ReportStatus? selected;
  final ValueChanged<String> onSelected;

  @override
  Widget build(BuildContext context) {
    final lang = Localizations.localeOf(context).languageCode;
    final scheme = context.colorScheme;
    final selectedId = selected?.id ?? 'all';
    final counts = <String, int>{
      'all': reports.length,
      for (final status in ReportStatus.values)
        status.id: reports.where((report) => report.status == status).length,
    };
    final options = <({String id, String label, int count})>[
      (
        id: 'all',
        label: context.tr('my_reports.filter_all'),
        count: counts['all']!,
      ),
      for (final status in ReportStatus.values)
        (
          id: status.id,
          label: context.p04StatusLabel(status),
          count: counts[status.id]!,
        ),
    ];
    final side = _sideInset(context);

    return Stack(
      children: [
        SingleChildScrollView(
          key: const ValueKey('my-reports-status-rail'),
          scrollDirection: Axis.horizontal,
          padding: EdgeInsets.fromLTRB(
            side,
            AppDimens.spacingSM,
            side,
            AppDimens.spacingXS,
          ),
          child: Row(
            children: [
              for (final option in options)
                if (option.count > 0 || option.id == selectedId)
                  Padding(
                    padding: const EdgeInsets.only(right: AppDimens.spacingSM),
                    child: ChoiceChip(
                      key: ValueKey('my-reports-status-${option.id}'),
                      label: Text(
                        '${option.label} '
                        '(${P04Format.integer(option.count, lang)})',
                      ),
                      selected: option.id == selectedId,
                      showCheckmark: false,
                      visualDensity: VisualDensity.compact,
                      labelPadding: const EdgeInsets.symmetric(horizontal: 4),
                      onSelected: option.count == 0
                          ? null
                          : (_) => onSelected(option.id),
                      selectedColor: scheme.primaryContainer,
                      backgroundColor: scheme.surface,
                      side: BorderSide(
                        color: option.id == selectedId
                            ? scheme.primary
                            : scheme.outlineVariant,
                      ),
                      labelStyle: Theme.of(context).textTheme.labelMedium
                          ?.copyWith(
                            fontWeight: FontWeight.w700,
                            color: option.id == selectedId
                                ? scheme.onPrimaryContainer
                                : scheme.onSurface,
                          ),
                    ),
                  ),
            ],
          ),
        ),
        // The fade makes the horizontal overflow read as "scroll" instead of
        // a chip cut off mid-label at the screen edge.
        Positioned(
          top: 0,
          bottom: 0,
          right: 0,
          width: 28,
          child: IgnorePointer(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.centerLeft,
                  end: Alignment.centerRight,
                  colors: [
                    scheme.surfaceContainerLowest.withValues(alpha: 0),
                    scheme.surfaceContainerLowest,
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// Count / active-filter line that lives in the body, not the app bar, so it
/// can grow with large text instead of being clipped by the 56dp toolbar.
class _CountHeader extends StatelessWidget {
  const _CountHeader({required this.countLabel});

  final String countLabel;

  @override
  Widget build(BuildContext context) {
    final side = _sideInset(context);
    return Padding(
      padding: EdgeInsets.fromLTRB(side, 12, side, 0),
      child: Text(
        countLabel,
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
        style: Theme.of(context).textTheme.bodySmall?.copyWith(
          fontWeight: FontWeight.w600,
          color: context.colorScheme.onSurfaceVariant,
        ),
      ),
    );
  }
}

/// Card-shaped placeholders that mirror the populated report list.
class _MyReportsSkeleton extends StatelessWidget {
  const _MyReportsSkeleton();

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: context.tr('my_reports.loading'),
      child: ListView(
        key: const ValueKey('my-reports-skeleton'),
        padding: _listPadding(context),
        children: [
          for (var i = 0; i < 4; i++) ...[
            const _MyReportCardSkeleton(),
            if (i < 3) const SizedBox(height: AppDimens.gap),
          ],
        ],
      ),
    );
  }
}

class _MyReportCardSkeleton extends StatelessWidget {
  const _MyReportCardSkeleton();

  @override
  Widget build(BuildContext context) {
    final scheme = context.colorScheme;
    return Card(
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppDimens.cardRadius),
        side: BorderSide(color: scheme.outlineVariant),
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppDimens.spacingLG),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Skeleton(width: 86, height: 24, radius: 999),
                const Spacer(),
                const Skeleton(width: 96, height: 12, radius: 6),
              ],
            ),
            const SizedBox(height: AppDimens.spacingMD),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Skeleton(width: 64, height: 64, radius: 14),
                const SizedBox(width: AppDimens.spacingMD),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Skeleton(width: 110, height: 12, radius: 6),
                      const SizedBox(height: AppDimens.spacingXS),
                      const Skeleton(height: 16, radius: 6),
                      const SizedBox(height: 5),
                      const Skeleton(width: 170, height: 16, radius: 6),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppDimens.spacingMD),
            const Skeleton(width: 120, height: 14, radius: 7),
          ],
        ),
      ),
    );
  }
}

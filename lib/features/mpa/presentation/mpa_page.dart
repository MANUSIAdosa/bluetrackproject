import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../core/localization/app_localizations.dart';
import '../../../core/router/routes.dart';
import '../../../shared/widgets/app_page_bar.dart';
import '../../../shared/widgets/empty_state.dart';
import '../../../shared/widgets/error_state.dart';
import '../../../shared/widgets/filter_chip_row.dart';
import '../../../core/theme/app_colors.dart';
import '../../../shared/widgets/offline_banner.dart';
import '../../../shared/widgets/skeleton.dart';
import '../../../shared/widgets/progress_bar.dart';
import '../../repositories.dart';
import '../data/mpa_repository.dart';
import '../domain/marine_protected_area.dart';

const _zones = {
  'core': 'mpa_core',
  'fishing': 'cat.perikanan',
  'limited': 'mpa_limited',
};
const _icons = {
  'mangrove': Icons.forest_outlined,
  'terumbu_karang': Icons.hub_outlined,
  'lamun': Icons.grass,
};

const _bandIcons = {
  'risk': Icons.warning_amber,
  'watch': Icons.visibility_outlined,
  'healthy': Icons.check_circle_outline,
};

class MpaPage extends ConsumerStatefulWidget {
  const MpaPage({super.key});

  @override
  ConsumerState<MpaPage> createState() => _MpaPageState();
}

class _MpaPageState extends ConsumerState<MpaPage> {
  final _search = TextEditingController();
  Timer? _timer;
  String _order = 'highest';
  String _query = '';
  String _zone = '';
  String _ecosystem = '';

  @override
  void dispose() {
    _timer?.cancel();
    _search.dispose();
    super.dispose();
  }

  void _reset() {
    _timer?.cancel();
    _search.clear();
    FocusScope.of(context).unfocus();
    setState(() {
      _query = '';
      _zone = '';
      _ecosystem = '';
    });
  }

  @override
  Widget build(BuildContext context) {
    final provider = areasProvider(
      Localizations.localeOf(context).languageCode,
    );
    final data = ref.watch(provider);
    return Scaffold(
      appBar: AppPageBar(
        leading: Center(
          child: BackButton(
            onPressed: () {
              if (Navigator.canPop(context)) {
                Navigator.pop(context);
              } else {
                context.go(Routes.explore);
              }
            },
          ),
        ),
        title: Padding(
          padding: const EdgeInsets.only(right: AppDimens.padding),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(context.tr('mpa_title')),
          ),
        ),
      ),
      body: SafeArea(
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 840),
            child: ListView(
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              children: [
                const OfflineBanner(),
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  child: data.when(
                    loading: () => Semantics(
                      label: context.tr('common.loading'),
                      child: const _Gutter(
                        child: Column(
                          spacing: 12,
                          children: [
                            SkeletonCard(),
                            SkeletonCard(),
                            SkeletonCard(),
                          ],
                        ),
                      ),
                    ),
                    error: (_, _) => _Gutter(
                      child: ErrorState(
                        message: context.tr('mpa_error'),
                        onRetry: () => ref.invalidate(provider),
                      ),
                    ),
                    skipLoadingOnRefresh: false,
                    data: _content,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _content(List<MarineProtectedArea> areas) {
    final results = MpaResults(
      areas,
      query: _query,
      zone: _zone,
      ecosystem: _ecosystem,
    );
    results.items.sort((a, b) {
      final score = a.healthScore.compareTo(b.healthScore);
      if (_order == 'name' || score == 0) return a.name.compareTo(b.name);
      return _order == 'highest' ? -score : score;
    });
    final numbers = NumberFormat.decimalPattern(
      Localizations.localeOf(context).languageCode,
    );
    final theme = Theme.of(context);
    final active =
        _query.isNotEmpty || _zone.isNotEmpty || _ecosystem.isNotEmpty;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _Gutter(
          child: Text(
            context.tr('monitoring_sampleData'),
            style: theme.textTheme.labelMedium,
          ),
        ),
        const SizedBox(height: 8),
        _Gutter(
          child: TextField(
            controller: _search,
            textInputAction: TextInputAction.search,
            decoration: InputDecoration(
              prefixIcon: const Icon(Icons.search),
              hintText: context.tr('mpa_search'),
              hintMaxLines: 2,
            ),
            onChanged: (text) {
              _timer?.cancel();
              _timer = Timer(
                const Duration(milliseconds: 300),
                () => setState(() => _query = text.trim()),
              );
            },
          ),
        ),
        const SizedBox(height: 16),
        _Gutter(
          child: Text(
            context.tr('mpa_zone'),
            style: theme.textTheme.titleSmall,
          ),
        ),
        _choices(_zones, _zone, (id) => setState(() => _zone = id)),
        const SizedBox(height: 4),
        _Gutter(
          child: Text(
            context.tr('mpa_ecosystem'),
            style: theme.textTheme.titleSmall,
          ),
        ),
        _choices(
          {for (final id in _icons.keys) id: 'cat.$id'},
          _ecosystem,
          (id) => setState(() => _ecosystem = id),
        ),
        const SizedBox(height: 8),
        _Gutter(
          child: _Summary(results: results, numbers: numbers),
        ),
        _Gutter(
          child: Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              PopupMenuButton<String>(
                initialValue: _order,
                onSelected: (value) => setState(() => _order = value),
                itemBuilder: (context) => [
                  for (final id in ['highest', 'lowest', 'name'])
                    PopupMenuItem(
                      value: id,
                      child: Text(context.tr('mpa_$id')),
                    ),
                ],
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 48),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.sort, size: 20),
                      const SizedBox(width: 6),
                      Flexible(child: Text(context.tr('mpa_$_order'))),
                      const Icon(Icons.arrow_drop_down, size: 20),
                    ],
                  ),
                ),
              ),
              if (active && results.items.isNotEmpty)
                TextButton(
                  onPressed: _reset,
                  child: Text(context.tr('p03_filter_reset')),
                ),
            ],
          ),
        ),
        if (results.items.isEmpty)
          _Gutter(
            child: EmptyState(
              title: context.tr('mpa_empty'),
              message: context.tr('mpa_suggestion'),
              actionLabel: context.tr('p03_filter_reset'),
              onAction: _reset,
            ),
          ),
        for (final area in results.items)
          _Gutter(
            child: _AreaCard(area: area, numbers: numbers),
          ),
      ],
    );
  }

  Widget _choices(
    Map<String, String> options,
    String selected,
    ValueChanged<String> onSelected,
  ) => FilterChipRow(
    selectedId: selected,
    onSelected: onSelected,
    options: [
      for (final option in {'': 'cat.semua', ...options}.entries)
        ChipOption(id: option.key, label: context.tr(option.value)),
    ],
  );
}

/// Page gutter. The chip rows skip it so they scroll to the screen edge.
class _Gutter extends StatelessWidget {
  const _Gutter({required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: AppDimens.padding),
    child: child,
  );
}

/// The average index leads because it answers how healthy the listed areas
/// are; the count and the protected area support it.
class _Summary extends StatelessWidget {
  const _Summary({required this.results, required this.numbers});

  final MpaResults results;
  final NumberFormat numbers;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = theme.colorScheme.onPrimaryContainer;
    final average = results.average;
    final band = average == null ? null : healthBand(average);
    final oneDecimal = NumberFormat.decimalPattern(
      Localizations.localeOf(context).languageCode,
    )..maximumFractionDigits = 1;
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
      decoration: BoxDecoration(
        color: theme.colorScheme.primaryContainer,
        borderRadius: BorderRadius.circular(AppDimens.cardRadius),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            context.tr('mpa_average'),
            style: theme.textTheme.titleSmall?.copyWith(color: color),
          ),
          Wrap(
            spacing: 12,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                average == null ? '—' : '${oneDecimal.format(average)}/100',
                style: theme.textTheme.headlineMedium?.copyWith(
                  color: color,
                  fontWeight: FontWeight.w800,
                ),
              ),
              if (band != null)
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(_bandIcons[band], size: 20, color: color),
                    const SizedBox(width: 4),
                    Flexible(
                      child: Text(
                        context.tr('mpa_$band'),
                        style: theme.textTheme.titleMedium?.copyWith(
                          color: color,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
            ],
          ),
          const SizedBox(height: 8),
          Semantics(
            liveRegion: true,
            child: Text(
              context.tr('mpa_summary', {
                'count': numbers.format(results.items.length),
                'area': numbers.format(results.totalKm2),
              }),
              style: theme.textTheme.bodyMedium?.copyWith(color: color),
            ),
          ),
          TextButton.icon(
            style: TextButton.styleFrom(padding: EdgeInsets.zero),
            onPressed: () => _legend(context),
            icon: const Icon(Icons.info_outline),
            label: Text(context.tr('mpa_legend')),
          ),
        ],
      ),
    );
  }
}

class _AreaCard extends StatelessWidget {
  const _AreaCard({required this.area, required this.numbers});

  final MarineProtectedArea area;
  final NumberFormat numbers;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return Card(
      shape: RoundedRectangleBorder(
        side: BorderSide(color: colors.outlineVariant),
        borderRadius: BorderRadius.circular(16),
      ),
      margin: const EdgeInsets.only(top: 12),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => _details(context, area),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                width: double.infinity,
                child: Wrap(
                  spacing: 12,
                  runSpacing: 4,
                  alignment: WrapAlignment.spaceBetween,
                  children: [
                    Text(
                      area.name,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      '${numbers.format(area.areaKm2)} km²',
                      style: theme.textTheme.titleMedium?.copyWith(
                        color: colors.onPrimaryContainer,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 4),
              Text(area.region, style: theme.textTheme.bodyMedium),
              const SizedBox(height: 12),
              Text(
                '${context.tr('mpa_zone')} · ${context.tr(_zones[area.zoneType]!)}',
                style: theme.textTheme.labelLarge,
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 16,
                runSpacing: 8,
                children: [
                  for (final id in area.ecosystems)
                    MergeSemantics(
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(_icons[id], size: 20, color: colors.secondary),
                          const SizedBox(width: 6),
                          Flexible(child: Text(context.tr('cat.$id'))),
                        ],
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 16),
              Wrap(
                spacing: 12,
                runSpacing: 6,
                children: [
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(_bandIcons[healthBand(area.healthScore)], size: 20),
                      const SizedBox(width: 4),
                      Flexible(
                        child: Text(
                          "${area.healthScore}/100 · ${context.tr('mpa_${healthBand(area.healthScore)}')}",
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(switch (area.healthTrend) {
                        'up' => Icons.trending_up,
                        'down' => Icons.trending_down,
                        _ => Icons.trending_flat,
                      }, size: 20),
                      const SizedBox(width: 4),
                      Flexible(
                        child: Text(context.tr('mpa_${area.healthTrend}')),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 8),
              ProgressBar(value: area.healthScore / 100),
              const SizedBox(height: 8),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    "${context.tr('mpa_survey')} · ${DateFormat.yMMMd(Localizations.localeOf(context).languageCode).format(area.lastSurvey)}",
                  ),
                  Text(
                    "${context.tr('mpa_pressure')} · ${context.tr('mpa_${area.pressureLevel}')}",
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

void _legend(BuildContext context) {
  showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (context) => SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            context.tr('mpa_legend'),
            style: Theme.of(context).textTheme.titleLarge,
          ),
          for (final (key, range) in [
            ('risk', '0–49'),
            ('watch', '50–69'),
            ('healthy', '70–100'),
          ])
            ListTile(
              leading: Icon(_bandIcons[key]),
              title: Text('${context.tr("mpa_$key")} $range'),
            ),
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(context.tr('common.close')),
          ),
        ],
      ),
    ),
  );
}

void _details(BuildContext context, MarineProtectedArea area) {
  final projects = Repositories.projects.getProjects();
  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (sheet) {
      final theme = Theme.of(sheet);
      void open(String route) {
        Navigator.pop(sheet);
        context.push(route);
      }

      return FractionallySizedBox(
        heightFactor: .9,
        child: SafeArea(
          child: Column(
            children: [
              const SizedBox(height: 8),
              Container(
                width: 36,
                height: 4,
                decoration: BoxDecoration(
                  color: theme.dividerColor,
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        area.name,
                        style: theme.textTheme.headlineSmall,
                      ),
                    ),
                    IconButton(
                      tooltip: context.tr('common.close'),
                      onPressed: () => Navigator.pop(sheet),
                      icon: const Icon(Icons.close),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                  children: [
                    const SizedBox(height: 12),
                    Text(
                      context.tr('monitoring_sampleData'),
                      style: theme.textTheme.labelMedium,
                    ),
                    Text(area.description),
                    for (final (key, icon, body) in [
                      (
                        'allow',
                        Icons.check_circle_outline,
                        area.allowed.join('\n'),
                      ),
                      (
                        'ban',
                        Icons.cancel_outlined,
                        area.prohibited.join('\n'),
                      ),
                      ('threat', Icons.warning_amber, area.threats.join('\n')),
                      ('patrol', Icons.shield_outlined, area.patrolStatus),
                    ])
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: Icon(icon),
                        title: Text(context.tr('mpa_$key')),
                        subtitle: Text(body),
                      ),
                    const Divider(),
                    Text(
                      context.tr('mpa_related'),
                      style: theme.textTheme.titleMedium,
                    ),
                    FutureBuilder(
                      future: projects,
                      builder: (context, snapshot) {
                        if (snapshot.hasError) {
                          return Text(context.tr('common.error'));
                        }
                        if (!snapshot.hasData) return const SkeletonCard();
                        return Column(
                          children: [
                            for (final project
                                in snapshot.requireData
                                    .where(
                                      (p) => area.projectIds.contains(p.id),
                                    )
                                    .take(3))
                              ListTile(
                                contentPadding: EdgeInsets.zero,
                                title: Text(project.title),
                                trailing: const Icon(Icons.chevron_right),
                                onTap: () =>
                                    open(Routes.projectDetailUrl(project.id)),
                              ),
                          ],
                        );
                      },
                    ),
                    const SizedBox(height: 16),
                    FilledButton.icon(
                      style: FilledButton.styleFrom(
                        minimumSize: const Size(0, 52),
                      ),
                      onPressed: () => open(Routes.report),
                      icon: const Icon(Icons.flag_outlined),
                      label: Text(context.tr('mpa_report')),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      );
    },
  );
}

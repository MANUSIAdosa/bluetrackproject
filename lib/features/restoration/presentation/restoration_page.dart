import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../core/localization/app_localizations.dart';
import '../../../core/router/routes.dart';
import '../../../shared/widgets/app_page_bar.dart';
import '../../../shared/widgets/empty_state.dart';
import '../../../shared/widgets/error_state.dart';
import '../../../shared/widgets/offline_banner.dart';
import '../../../shared/widgets/skeleton.dart';
import '../../../shared/widgets/progress_ring.dart';
import '../../../shared/widgets/verified_badge.dart';
import '../../../shared/widgets/zoomable_photo_viewer.dart';
import '../../repositories.dart';
import '../data/restoration_repository.dart';
import '../domain/restoration_program.dart';

extension _Copy on BuildContext {
  String get lang => Localizations.localeOf(this).languageCode;
  String pick(String id, String en) => lang == 'id' ? id : en;
  String number(num n) => NumberFormat.decimalPattern(lang).format(n);
  String name(RestorationProgram p) => switch (p.ecosystem) {
    'coral' => pick('Terumbu karang', 'Coral reef'),
    'seagrass' => pick('Lamun', 'Seagrass'),
    _ => 'Mangrove',
  };
  Widget heading(String text) => Padding(
    padding: const EdgeInsets.only(top: 16, bottom: 8),
    child: Text(
      text,
      style: Theme.of(this).textTheme.titleMedium
          ?.copyWith(fontWeight: FontWeight.bold),
    ),
  );
}

class RestorationPage extends ConsumerWidget {
  const RestorationPage({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final data = ref.watch(programsProvider);
    return Scaffold(
      appBar: AppPageBar(
        leading: Center(
          child: BackButton(
            onPressed: () {
              if (context.canPop()) {
                context.pop();
              } else {
                context.go(Routes.explore);
              }
            },
          ),
        ),
        title: FittedBox(child: Text(context.tr('restoration_title'))),
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: ListView(
              children: [
                const OfflineBanner(),
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: data.when(
                    skipLoadingOnRefresh: false,
                    loading: () => const Column(
                      spacing: 12,
                      children: [
                        SkeletonCard(),
                        SkeletonCard(),
                        SkeletonCard(),
                      ],
                    ),
                    error: (_, _) => ErrorState(
                      message: context.pick(
                        'Program gagal dimuat',
                        'Unable to load programs',
                      ),
                      onRetry: () => ref.invalidate(programsProvider),
                    ),
                    data: (list) => list.isEmpty
                        ? EmptyState(
                            message: context.pick(
                              'Belum ada program',
                              'No programs yet',
                            ),
                          )
                        : Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Text(
                                context.pick('Data contoh', 'Sample data'),
                                style: Theme.of(context).textTheme.labelMedium,
                              ),
                              context.heading(
                                context.pick(
                                  'Progres per ekosistem',
                                  'Progress by ecosystem',
                                ),
                              ),
                              for (final p in list) _ProgramCard(p),
                              context.heading(
                                context.pick('Cara membantu', 'How to help'),
                              ),
                              for (final action in [
                                (
                                  Icons.favorite_border,
                                  context.pick(
                                    'Dukung proyek',
                                    'Support a project',
                                  ),
                                  Routes.explore,
                                ),
                                (
                                  Icons.event_outlined,
                                  context.pick('Ikut aksi', 'Join an action'),
                                  Routes.actionAgenda,
                                ),
                                (
                                  Icons.add_a_photo_outlined,
                                  context.pick(
                                    'Lapor temuan',
                                    'Report a finding',
                                  ),
                                  Routes.report,
                                ),
                              ])
                                Card(
                                  margin: const EdgeInsets.only(bottom: 8),
                                  child: ListTile(
                                    minTileHeight:
                                        MediaQuery.textScalerOf(context)
                                                .scale(16) >
                                            24
                                        ? 112
                                        : 56,
                                    leading: Icon(action.$1),
                                    title: Text(action.$2),
                                    trailing: const Icon(Icons.chevron_right),
                                    onTap: () {
                                      if (action.$3 == Routes.report) {
                                        context.push(action.$3);
                                      } else {
                                        context.go(action.$3);
                                      }
                                    },
                                  ),
                                ),
                            ],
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

class _ProgramCard extends StatelessWidget {
  const _ProgramCard(this.p);
  final RestorationProgram p;
  @override
  Widget build(BuildContext context) {
    final name = context.name(p);
    final unit = switch (p.unit) {
      'seedlings' => context.pick('bibit', 'seedlings'),
      'fragments' => context.pick('fragmen', 'fragments'),
      _ => p.unit,
    };
    final a = context.number(p.achieved);
    final goal = p.progress == null
        ? context.pick(
            '$a $unit dipulihkan · Target belum tersedia',
            '$a $unit restored · Target unavailable',
          )
        : context.pick(
            '$a dari ${context.number(p.target!)} $unit dipulihkan',
            '$a of ${context.number(p.target!)} $unit restored',
          );
    final rate = '${context.number(p.survivalRate)}%';
    final icon = switch (p.ecosystem) {
      'coral' => Icons.hub_outlined,
      'seagrass' => Icons.grass,
      _ => Icons.forest_outlined,
    };
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => showModalBottomSheet<void>(
          context: context,
          isScrollControlled: true,
          useSafeArea: true,
          showDragHandle: false,
          builder: (_) =>
              FractionallySizedBox(heightFactor: .9, child: _Details(p)),
        ),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(
                    icon,
                    color: Theme.of(context).colorScheme.primary,
                    semanticLabel: name,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      name,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                  ),
                  const Icon(Icons.chevron_right),
                ],
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  MediaQuery.withClampedTextScaling(
                    maxScaleFactor: 1.35,
                    child: ProgressRing(
                      value: p.progress ?? 0,
                      size: 64,
                      label: p.progress == null
                          ? '—'
                          : NumberFormat.percentPattern(context.lang)
                                .format(p.progress),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(goal),
                        const SizedBox(height: 6),
                        Text(
                          context.pick(
                            'Tingkat hidup $rate',
                            'Survival rate $rate',
                          ),
                          style: TextStyle(
                            color: Theme.of(context).colorScheme.secondary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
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

class _Details extends StatelessWidget {
  const _Details(this.p);
  final RestorationProgram p;
  @override
  Widget build(BuildContext context) {
    final close = context.pick('Tutup', 'Close');
    return Column(
      children: [
        const OfflineBanner(),
        const SizedBox(height: 10),
        Container(
          width: 40,
          height: 4,
          decoration: BoxDecoration(
            color: Theme.of(context).dividerColor,
            borderRadius: BorderRadius.circular(8),
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  context.name(p),
                  style: Theme.of(context).textTheme.titleLarge,
                ),
              ),
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: Text(close),
              ),
            ],
          ),
        ),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
            children: [
              Text(context.pick('Data contoh', 'Sample data')),
              _Trend(p),
              context.heading(
                context.pick('Kegiatan pemulihan', 'Restoration activities'),
              ),
              for (final m in p.milestones.take(5))
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(switch (m.statusAt(DateTime.now())) {
                        StepStatus.done => Icons.check_circle_outline,
                        StepStatus.scheduled => Icons.schedule,
                        StepStatus.overdue => Icons.update,
                      }, color: Theme.of(context).colorScheme.secondary),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              context.pick(m.id, m.en),
                              style: Theme.of(context).textTheme.titleSmall,
                            ),
                            Text(
                              '${DateFormat.yMMMd(context.lang).format(m.date)} · ${switch (m.statusAt(DateTime.now())) {
                                StepStatus.done => context.pick("Selesai", "Completed"),
                                StepStatus.scheduled => context.pick("Terjadwal", "Scheduled"),
                                StepStatus.overdue => context.pick("Belum diperbarui", "Not yet updated"),
                              }}',
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              _Evidence(p),
            ],
          ),
        ),
      ],
    );
  }
}

class _Trend extends StatelessWidget {
  const _Trend(this.p);
  final RestorationProgram p;
  @override
  Widget build(BuildContext context) {
    final values = p.conditionSeries;
    String month(int i) =>
        DateFormat.MMM(context.lang)
            .format(DateTime(p.startMonth.year, p.startMonth.month + i));
    String label(int i) => '${month(i)} ${context.number(values[i])}%';
    final color = Theme.of(context).colorScheme.primary;
    return Card(
      margin: const EdgeInsets.only(top: 12),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            context.heading(
              context.pick('Tutupan ekosistem (%)', 'Ecosystem cover (%)'),
            ),
            Text(
              '${p.startMonth.year}  ·  ${label(0)} → ${label(11)}',
              style: TextStyle(color: color, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            Semantics(
              label: List.generate(12, label).join(', '),
              excludeSemantics: true,
              child: SizedBox(
                height: 158,
                child: Padding(
                  padding: const EdgeInsets.only(right: 14),
                  child: LineChart(
                    LineChartData(
                      minY: 0,
                      maxY: 100,
                      minX: 0,
                      maxX: 11,
                      gridData: const FlGridData(
                        drawVerticalLine: false,
                        horizontalInterval: 25,
                      ),
                      borderData: FlBorderData(show: false),
                      titlesData: FlTitlesData(
                        topTitles: const AxisTitles(),
                        rightTitles: const AxisTitles(),
                        leftTitles: AxisTitles(
                          sideTitles: SideTitles(
                            showTitles: true,
                            interval: 25,
                            reservedSize: 38,
                            getTitlesWidget: (v, _) => FittedBox(
                              fit: BoxFit.scaleDown,
                              alignment: Alignment.centerLeft,
                              child: Text(
                                context.number(v),
                                style: const TextStyle(fontSize: 11),
                              ),
                            ),
                          ),
                        ),
                        bottomTitles: AxisTitles(
                          sideTitles: SideTitles(
                            showTitles: true,
                            interval: 1,
                            reservedSize: 32,
                            getTitlesWidget: (v, meta) =>
                                [0, 3, 7, 11].contains(v.toInt())
                                ? SideTitleWidget(
                                    meta: meta,
                                    child: Text(
                                      month(v.toInt()),
                                      style: const TextStyle(fontSize: 10),
                                    ),
                                  )
                                : const SizedBox.shrink(),
                          ),
                        ),
                      ),
                      lineTouchData: const LineTouchData(enabled: false),
                      lineBarsData: [
                        LineChartBarData(
                          color: color,
                          barWidth: 3,
                          belowBarData: BarAreaData(
                            show: true,
                            color: color.withValues(alpha: .09),
                          ),
                          spots: [
                            for (int i = 0; i < 12; i++)
                              FlSpot(i.toDouble(), values[i].toDouble()),
                          ],
                        ),
                      ],
                    ),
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

class _Evidence extends StatelessWidget {
  const _Evidence(this.p);
  final RestorationProgram p;
  void _explain(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (c) => SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            c.heading(c.pick('Verifikasi program', 'Program verification')),
            Text(
              c.pick(
                'Dalam simulasi ini, pemeriksaan mencakup capaian terhadap target, tingkat hidup, dan urutan kegiatan. Status ini tidak memverifikasi organisasi atau foto lokasi.',
                'This simulation checks progress against the target, survival rate and activity dates. It does not verify the organization or site photos.',
              ),
            ),
            TextButton(
              onPressed: () => Navigator.pop(c),
              child: Text(c.pick('Tutup', 'Close')),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final before = context.pick('Sebelum', 'Before'),
        after = context.pick('Sesudah', 'After');
    final example = switch (p.ecosystem) {
      'mangrove' => 'assets/images/interests/mangrove.jpg',
      'coral' => 'assets/images/interests/coral_reef.jpg',
      _ => null,
    };
    final photos = [
      (before, p.beforePhoto),
      (after, p.afterPhoto),
      if (example != null && p.beforePhoto == null && p.afterPhoto == null)
        (context.pick('Ilustrasi', 'Illustration'), example),
    ];
    final available = photos.where((e) => e.$2 != null).toList();
    final paths = available.map((e) => e.$2!).toList();
    final missing = context.pick('Foto belum tersedia', 'Photo unavailable');
    Widget open(String label, String path, double height) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Semantics(
        button: true,
        image: true,
        label:
            '$label · ${context.name(p)} · ${context.pick('Ketuk untuk memperbesar', 'Tap to enlarge')}',
        excludeSemantics: true,
        child: InkWell(
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute<void>(
              builder: (c) => Theme(
                data: Theme.of(c)
                    .copyWith(iconButtonTheme: const IconButtonThemeData()),
                child: ZoomablePhotoViewer(
                  photoPaths: paths,
                  initialIndex: available.indexOf((label, path)),
                  closeLabel: c.pick('Tutup', 'Close'),
                  errorLabel: missing,
                  counterLabel: (n, total) => '${n + 1} / $total',
                ),
              ),
            ),
          ),
          child: Column(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: Image.asset(
                  path,
                  width: double.infinity,
                  height: height,
                  fit: BoxFit.cover,
                  errorBuilder: (_, _, _) => Text(missing),
                ),
              ),
              const SizedBox(height: 4),
              Row(
                children: [
                  const Icon(Icons.zoom_in, size: 20),
                  const SizedBox(width: 6),
                  Expanded(child: Text('$label · ${context.name(p)}')),
                ],
              ),
            ],
          ),
        ),
      ),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        context.heading(
          context.pick('Dokumentasi lokasi', 'Site documentation'),
        ),
        if (p.beforePhoto != null && p.afterPhoto != null) ...[
          Text(
            context.pick(
              'Ilustrasi simulasi, bukan foto lapangan',
              'Simulated illustration, not a site photo',
            ),
            style: Theme.of(context).textTheme.bodySmall,
          ),
          if (MediaQuery.textScalerOf(context).scale(14) > 21)
            for (final (label, path) in available) open(label, path!, 200)
          else
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 8,
              children: [
                for (final (label, path) in available)
                  Expanded(child: open(label, path!, 118)),
              ],
            ),
        ] else
          for (final (label, path) in photos)
            if (path == null)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 5),
                child: Text('$label · $missing'),
              )
            else
              open(label, path, 154),
        context.heading(context.pick('Status program', 'Program status')),
        if (p.verified)
          Semantics(
            button: true,
            label: context.pick(
              'Program terverifikasi. Lihat pemeriksaan',
              'Verified program. View checks',
            ),
            excludeSemantics: true,
            child: InkWell(
              onTap: () => _explain(context),
              child: Row(
                children: [
                  VerifiedBadge(compact: true, onTap: () => _explain(context)),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(context.pick('Terverifikasi', 'Verified')),
                  ),
                  const Icon(Icons.info_outline),
                ],
              ),
            ),
          )
        else
          Text(
            context.pick(
              'Program belum diverifikasi',
              'Program not yet verified',
            ),
          ),
        context.heading(context.pick('Proyek terkait', 'Related projects')),
        FutureBuilder(
          future: Repositories.projects.getProjects(),
          builder: (c, s) {
            if (s.hasError) {
              return Text(
                c.pick('Proyek gagal dimuat', 'Projects unavailable'),
              );
            }
            if (!s.hasData) return const SkeletonCard();
            final projects = s.data!
                .where((q) => p.projectIds.contains(q.id))
                .take(3);
            if (projects.isEmpty) {
              return Text(
                c.pick('Belum ada proyek terkait', 'No related projects yet'),
              );
            }
            return Column(
              children: [
                for (final project in projects)
                  Card(
                    margin: const EdgeInsets.only(bottom: 8),
                    child: ListTile(
                      title: Text(project.title),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () {
                        final router = GoRouter.of(c);
                        Navigator.pop(c);
                        router.push(Routes.projectDetailUrl(project.id));
                      },
                    ),
                  ),
              ],
            );
          },
        ),
      ],
    );
  }
}

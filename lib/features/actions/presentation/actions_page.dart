import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/localization/app_localizations.dart';
import '../../../core/router/routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_segmented_button_style.dart';
import '../../../shared/widgets/app_page_bar.dart';
import '../../../shared/widgets/empty_state.dart';
import '../../../shared/widgets/error_state.dart';
import '../data/action_participation_store.dart';
import '../data/action_repository.dart';
import '../domain/action_item.dart';
import 'widgets/action_calendar.dart';
import 'widgets/action_card.dart';
import 'widgets/action_card_skeleton.dart';

/// Action Agenda (Aksi).
///
/// Two sub-tabs share the same cards: the agenda of available actions and the
/// actions the user has registered for. Search, filters and map view still
/// belong to later parts.
class ActionsPage extends StatefulWidget {
  const ActionsPage({
    super.key,
    this.repository,
    this.participationStore,
    this.now,
  });

  /// Test/demo override; the router keeps constructing `const ActionsPage()`.
  final ActionRepository? repository;

  /// Test/demo override for joined-action state.
  final ActionParticipationStore? participationStore;

  /// Test/clock seam for activity status; defaults to [DateTime.now].
  final DateTime Function()? now;

  @override
  State<ActionsPage> createState() => _ActionsPageState();
}

class _ActionsPageState extends State<ActionsPage>
    with SingleTickerProviderStateMixin {
  late final ActionRepository _repository =
      widget.repository ?? const MockActionRepository();
  late final ActionParticipationStore _participationStore =
      widget.participationStore ?? const PrefsActionParticipationStore();
  late final TabController _tabController;

  DateTime get _now => (widget.now ?? DateTime.now)();

  List<ActionItem>? _items;
  Set<String> _joinedIds = const {};
  bool _loading = true;
  bool _error = false;
  int _tabIndex = 0;
  bool _calendarMode = false;
  bool _calendarBuilt = false;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this)
      ..addListener(_onTabChanged);
    _load();
  }

  @override
  void dispose() {
    _tabController
      ..removeListener(_onTabChanged)
      ..dispose();
    super.dispose();
  }

  void _onTabChanged() {
    if (_tabIndex == _tabController.index) return;
    _tabIndex = _tabController.index;
    if (_tabIndex == 1) _refreshJoined();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = false;
    });

    try {
      final items = await _repository.getActions();

      // A local storage failure must not hide the agenda; the joined tab just
      // stays empty until the next successful read.
      Set<String> joined;
      try {
        joined = await _participationStore.registeredIds();
      } catch (_) {
        joined = const {};
      }

      if (!mounted) return;
      setState(() {
        _items = items;
        _joinedIds = joined;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = true;
      });
    }
  }

  /// Re-reads local participation after a detail visit or a tab switch so a
  /// newly registered action appears without restarting the page.
  Future<void> _refreshJoined() async {
    Set<String> joined;
    try {
      joined = await _participationStore.registeredIds();
    } catch (_) {
      return;
    }
    if (!mounted) return;
    setState(() => _joinedIds = joined);
  }

  @override
  Widget build(BuildContext context) {
    final agendaLabel = context.tr('action.tab.agenda');
    final joinedLabel = context.tr('action.tab.joined');
    final gatePlacement = _placeCommunitiesGate(context, [
      agendaLabel,
      joinedLabel,
    ]);

    return Scaffold(
      appBar: AppPageBar(
        title: Text(context.tr('nav.aksi')),
        actions: gatePlacement == _GatePlacement.titleRow
            ? const [_CommunitiesGate(labelled: false)]
            : null,
        bottom: _TabRowWithGate(
          gate: switch (gatePlacement) {
            _GatePlacement.tabRowLabelled => const _CommunitiesGate(
              labelled: true,
            ),
            _GatePlacement.tabRowIcon => const _CommunitiesGate(
              labelled: false,
            ),
            _GatePlacement.titleRow => null,
          },
          tabBar: TabBar(
            controller: _tabController,
            isScrollable: true,
            tabAlignment: TabAlignment.start,
            tabs: [
              Tab(key: const ValueKey('actions.tab.agenda'), text: agendaLabel),
              Tab(key: const ValueKey('actions.tab.joined'), text: joinedLabel),
            ],
          ),
        ),
      ),
      body: _buildBody(context),
    );
  }

  Widget _buildBody(BuildContext context) {
    if (_loading) {
      return _list(
        key: const ValueKey('actions.loading'),
        itemCount: 6,
        itemBuilder: (_, _) => const ActionCardSkeleton(),
      );
    }

    if (_error) {
      return ErrorState(
        message: context.tr('action.unavailable'),
        onRetry: _load,
      );
    }

    final items = _items ?? const <ActionItem>[];
    return TabBarView(
      controller: _tabController,
      children: [_agendaTab(context, items), _joinedTab(context, items)],
    );
  }

  Widget _agendaTab(BuildContext context, List<ActionItem> items) {
    if (items.isEmpty) {
      return EmptyState(
        icon: Icons.event_busy_outlined,
        message: context.tr('action.empty'),
      );
    }
    return IndexedStack(
      index: _calendarMode ? 1 : 0,
      children: [
        _list(
          key: const ValueKey('actions.list'),
          itemCount: items.length,
          itemBuilder: (context, index) => _card(items[index]),
          header: _viewToggle(context),
        ),
        _calendarBuilt
            ? ActionCalendar(
                key: const ValueKey('actions.calendarView'),
                items: items,
                now: _now,
                joinedIds: _joinedIds,
                header: _viewToggle(context),
                onActionSelected: _openAction,
              )
            : const SizedBox.shrink(),
      ],
    );
  }

  /// Material 3 view switch at the top of the agenda.
  ///
  /// Follows the component defaults for colour, shape, height and the selected
  /// check icon instead of overriding them. At large text the labels collapse
  /// to labelled icons so the two segments still fit a 320dp phone; the native
  /// selected check and tooltips keep the state and name exposed.
  Widget _viewToggle(BuildContext context) {
    final textScale = MediaQuery.textScalerOf(context).scale(1);
    final compact = textScale >= 1.3;
    // Icons only when the labels still fit on one line beside them; otherwise
    // the segment stays text-only rather than truncating or wrapping a label.
    final showIcons =
        !compact && MediaQuery.sizeOf(context).width >= 380 && textScale <= 1.0;

    ButtonSegment<bool> segment({
      required bool value,
      required String text,
      required IconData icon,
      required Key key,
    }) {
      return ButtonSegment<bool>(
        value: value,
        // Icon + label when there is room; text-only on narrow phones; icon
        // only at large text. Never a truncated label.
        icon: compact
            ? Semantics(key: key, label: text, child: Icon(icon, size: 20))
            : showIcons
            ? Icon(icon, size: 20)
            : null,
        label: compact ? null : Text(text, key: key),
        tooltip: text,
      );
    }

    return Align(
      alignment: Alignment.centerLeft,
      child: SegmentedButton<bool>(
        segments: [
          segment(
            value: false,
            text: context.tr('action.view.list'),
            icon: Icons.view_agenda_outlined,
            key: const ValueKey('actions.view.list'),
          ),
          segment(
            value: true,
            text: context.tr('action.view.calendar'),
            icon: Icons.calendar_month_outlined,
            key: const ValueKey('actions.view.calendar'),
          ),
        ],
        selected: <bool>{_calendarMode},
        multiSelectionEnabled: false,
        showSelectedIcon: true,
        onSelectionChanged: (values) {
          if (values.isEmpty) return;
          setState(() {
            _calendarMode = values.first;
            if (_calendarMode) _calendarBuilt = true;
          });
        },
        style: buildAppSegmentedButtonStyle(context),
      ),
    );
  }

  Widget _joinedTab(BuildContext context, List<ActionItem> items) {
    final joined = items
        .where((item) => _joinedIds.contains(item.id))
        .toList(growable: false);

    if (joined.isEmpty) {
      return EmptyState(
        key: const ValueKey('actions.joinedEmpty'),
        icon: Icons.event_available_outlined,
        message: context.tr('action.joined.empty'),
        actionLabel: context.tr('action.joined.viewAgenda'),
        onAction: () => _tabController.animateTo(0),
      );
    }

    return _list(
      key: const ValueKey('actions.joinedList'),
      itemCount: joined.length,
      itemBuilder: (context, index) => _card(joined[index]),
    );
  }

  Widget _card(ActionItem item) {
    return ActionCard(
      key: ValueKey('actionCard.${item.id}'),
      item: item,
      registered: _joinedIds.contains(item.id),
      now: _now,
      onTap: () => _openAction(item.id),
    );
  }

  Future<void> _openAction(String id) async {
    await context.push(Routes.actionDetailUrl(id));
    if (!mounted) return;
    await _refreshJoined();
  }

  /// Responsive list: one column on phones, two from 600dp — the same
  /// breakpoint Explore uses. Rows hold two [Expanded] cards inside an
  /// [IntrinsicHeight] so both cards in a row share the taller content height
  /// and their action hints line up. No cell extent is computed by hand.
  Widget _list({
    required Key key,
    required int itemCount,
    required Widget Function(BuildContext, int) itemBuilder,
    Widget? header,
  }) {
    final twoColumns = MediaQuery.sizeOf(context).width >= 600;
    const padding = 12.0;
    const gap = 12.0;
    final rowCount = twoColumns ? (itemCount + 1) ~/ 2 : itemCount;
    final headerCount = header == null ? 0 : 1;

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 720),
        child: ListView.separated(
          key: key,
          padding: const EdgeInsets.all(padding),
          itemCount: rowCount + headerCount,
          separatorBuilder: (_, _) => const SizedBox(height: gap),
          itemBuilder: (context, index) {
            if (header != null && index == 0) return header;

            final row = index - headerCount;
            if (!twoColumns) {
              return IntrinsicHeight(child: itemBuilder(context, row));
            }

            final first = row * 2;
            return IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(child: itemBuilder(context, first)),
                  const SizedBox(width: gap),
                  Expanded(
                    child: first + 1 < itemCount
                        ? itemBuilder(context, first + 1)
                        : const SizedBox.shrink(),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

/// Where the Komunitas Pesisir gate fits on this screen.
enum _GatePlacement { tabRowLabelled, tabRowIcon, titleRow }

/// The gate belongs beside the Agenda / Aksi yang Diikuti tabs: communities
/// are where joined actions come from. Both tabs must stay fully visible, so
/// the gate measures the real tab labels (font, text scale and language) and
/// steps down: a labelled pill, then the same icon with a tooltip, and on
/// very narrow screens with large text the icon moves up into the title row.
_GatePlacement _placeCommunitiesGate(
  BuildContext context,
  List<String> tabLabels,
) {
  const tabPadding = 32.0; // Scrollable tab: 16dp label padding each side.
  const pillChrome = 12 + 18 + 8 + 12 + 2.0; // Padding, icon, gap, border.
  const iconWidth = 48.0;
  const rowSpacing = AppDimens.spacingSM + AppDimens.padding;

  final style = Theme.of(context).textTheme.labelLarge
      ?.copyWith(fontWeight: FontWeight.w700);
  double textWidth(String text) {
    final painter = TextPainter(
      text: TextSpan(text: text, style: style),
      textDirection: Directionality.of(context),
      textScaler: MediaQuery.textScalerOf(context),
      maxLines: 1,
    )..layout();
    final width = painter.width;
    painter.dispose();
    return width;
  }

  // AppPageBar centres its tabs in an 840dp column on wide windows.
  final available = math.min(MediaQuery.sizeOf(context).width, 840.0);
  final tabs = tabLabels.fold<double>(
    0,
    (sum, label) => sum + textWidth(label) + tabPadding,
  );
  final pill = textWidth(context.tr('community_entry')) + pillChrome;

  if (tabs + pill + rowSpacing <= available) {
    return _GatePlacement.tabRowLabelled;
  }
  if (tabs + iconWidth + rowSpacing <= available) {
    return _GatePlacement.tabRowIcon;
  }
  return _GatePlacement.titleRow;
}

/// The tab bar with the gate at the end of the same row. Without a [gate]
/// (it moved to the title row) the tabs get the full width.
class _TabRowWithGate extends StatelessWidget implements PreferredSizeWidget {
  const _TabRowWithGate({required this.tabBar, this.gate});

  final TabBar tabBar;
  final Widget? gate;

  @override
  Size get preferredSize => tabBar.preferredSize;

  @override
  Widget build(BuildContext context) {
    final gate = this.gate;
    if (gate == null) return tabBar;
    return Row(
      children: [
        Expanded(child: tabBar),
        const SizedBox(width: AppDimens.spacingSM),
        gate,
        const SizedBox(width: AppDimens.padding),
      ],
    );
  }
}

/// Entry to Komunitas Pesisir. A page link, not a third tab: an outlined
/// pill with an icon, so it never looks selectable like the tabs beside it.
class _CommunitiesGate extends StatelessWidget {
  const _CommunitiesGate({required this.labelled});

  final bool labelled;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final tooltip = context.tr('community_entry_tooltip');
    void open() => context.push(Routes.communities);

    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(AppDimens.cardRadius),
    );
    final side = BorderSide(color: scheme.outlineVariant);

    if (!labelled) {
      return IconButton(
        key: const ValueKey('actions.communities'),
        tooltip: tooltip,
        onPressed: open,
        icon: const Icon(Icons.diversity_3_outlined, size: 20),
        style: IconButton.styleFrom(
          minimumSize: const Size(40, 36),
          tapTargetSize: MaterialTapTargetSize.padded,
          backgroundColor: scheme.surface,
          foregroundColor: scheme.primary,
          side: side,
          shape: shape,
        ),
      );
    }

    return Tooltip(
      message: tooltip,
      child: OutlinedButton.icon(
        key: const ValueKey('actions.communities'),
        onPressed: open,
        icon: const Icon(Icons.diversity_3_outlined, size: 18),
        label: Text(context.tr('community_entry'), maxLines: 1),
        style: OutlinedButton.styleFrom(
          // 36dp pill inside the 48dp tab row; the padded tap target keeps
          // the touch area at 48dp.
          minimumSize: const Size(0, 36),
          tapTargetSize: MaterialTapTargetSize.padded,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          backgroundColor: scheme.surface,
          // Deep ocean label: bright ocean text is under 4.5:1.
          foregroundColor: scheme.onPrimaryContainer,
          iconColor: scheme.primary,
          side: side,
          shape: shape,
          textStyle: Theme.of(context).textTheme.labelLarge
              ?.copyWith(fontWeight: FontWeight.w700),
        ),
      ),
    );
  }
}

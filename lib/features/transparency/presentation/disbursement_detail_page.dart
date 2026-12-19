import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/localization/app_localizations.dart';
import '../../../core/router/routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/formatters.dart';
import '../../../shared/widgets/app_page_bar.dart';
import '../../../shared/widgets/empty_state.dart';
import '../../../shared/widgets/error_state.dart';
import '../../../shared/widgets/primary_button.dart';
import '../../../shared/widgets/zoomable_photo_viewer.dart';
import '../data/transparency_repository.dart';
import '../domain/disbursement.dart';
import 'widgets/disbursement_status_badge.dart';

class DisbursementDetailPage extends StatefulWidget {
  const DisbursementDetailPage({super.key, required this.id, this.item});

  final String id;
  final Disbursement? item;

  static Widget fromRoute(BuildContext context, GoRouterState state) {
    final id = state.pathParameters['id']!;
    final extra = state.extra;
    return DisbursementDetailPage(
      key: ValueKey(id),
      id: id,
      item: extra is Disbursement && extra.id == id ? extra : null,
    );
  }

  @override
  State<DisbursementDetailPage> createState() => _DisbursementDetailPageState();
}

class _DisbursementDetailPageState extends State<DisbursementDetailPage> {
  late Future<TransparencyOverview> overview =
      const MockTransparencyRepository().loadOverview();

  AppPageBar _appBar(BuildContext context) {
    return AppPageBar(
      leading: BackButton(
        style: IconButton.styleFrom(side: BorderSide.none),
        onPressed: () =>
            context.canPop() ? context.pop() : context.go(Routes.transparency),
      ),
      title: Padding(
        padding: const EdgeInsetsDirectional.only(end: AppDimens.padding),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(context.tr('transparency.detail')),
        ),
      ),
    );
  }

  Widget _shell(
    BuildContext context,
    Widget body, {
    Widget? bottomNavigationBar,
  }) {
    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surfaceContainerLowest,
      appBar: _appBar(context),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 640),
            child: body,
          ),
        ),
      ),
      bottomNavigationBar: bottomNavigationBar,
    );
  }

  @override
  Widget build(BuildContext context) {
    final item = widget.item;
    if (item != null) return _page(context, item);
    return FutureBuilder<TransparencyOverview>(
      future: overview,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return _shell(
            context,
            ErrorState(
              message: context.tr('transparency.error'),
              onRetry: () => setState(() {
                overview = const MockTransparencyRepository().loadOverview();
              }),
            ),
          );
        }
        if (!snapshot.hasData) {
          return _shell(
            context,
            const Center(child: CircularProgressIndicator()),
          );
        }
        final match = snapshot.data!.disbursements
            .where((d) => d.id == widget.id)
            .firstOrNull;
        if (match == null) {
          return _shell(
            context,
            EmptyState(message: context.tr('transparency.notFound')),
          );
        }
        return _page(context, match);
      },
    );
  }

  Widget _page(BuildContext context, Disbursement item) {
    return _shell(
      context,
      _details(context, item),
      bottomNavigationBar: item.locationId.isEmpty
          ? null
          : _BottomCta(
              label: context.tr('transparency.viewProject'),
              onPressed: () =>
                  context.push(Routes.projectDetailUrl(item.locationId)),
            ),
    );
  }

  Widget _details(BuildContext context, Disbursement item) {
    final locale = Localizations.localeOf(context).languageCode;
    final dateText = Formatters.shortDate(item.dueDate, locale);
    final paid = item.isDisbursed;
    return ListView(
      padding: const EdgeInsets.symmetric(
        horizontal: AppDimens.padding,
        vertical: AppDimens.spacingLG,
      ),
      children: [
        _SummaryCard(item: item, locale: locale),
        const SizedBox(height: AppDimens.spacingXL),
        if (paid) ...[
          _SectionTitle(context.tr('transparency.proofTitle')),
          const SizedBox(height: AppDimens.spacingSM),
          _proofSection(context, item),
        ] else ...[
          _SectionTitle(context.tr('transparency.pendingTitle')),
          const SizedBox(height: AppDimens.spacingSM),
          _ScheduleCard(item: item, dateText: dateText),
        ],
        const SizedBox(height: AppDimens.spacingXL),
        _SectionTitle(context.tr('transparency.infoTitle')),
        const SizedBox(height: AppDimens.spacingSM),
        _InfoCard(item: item, dateText: dateText, paid: paid),
        if (item.activityPhoto.isNotEmpty) ...[
          const SizedBox(height: AppDimens.spacingXL),
          _SectionTitle(context.tr('transparency.activityTitle')),
          const SizedBox(height: AppDimens.spacingSM),
          _ZoomablePhotoCard(
            key: const ValueKey('p07-detail-activity'),
            photo: item.activityPhoto,
            fit: BoxFit.cover,
            zoomLabel: context.tr('transparency.zoomActivity'),
            errorLabel: context.tr('transparency.activityError'),
            caption: context.tr('transparency.illustration'),
            onOpen: () => _openPhoto(
              context,
              item.activityPhoto,
              context.tr('transparency.activityError'),
            ),
          ),
        ],
      ],
    );
  }

  Widget _proofSection(BuildContext context, Disbursement item) {
    if (item.proofPhoto.isEmpty) {
      return _DetailCard(
        key: const ValueKey('p07-detail-proof'),
        padding: const EdgeInsets.symmetric(
          horizontal: AppDimens.padding,
          vertical: AppDimens.spacingXL,
        ),
        child: _ProofNotice(
          icon: Icons.image_not_supported_outlined,
          message: context.tr('transparency.proofEmpty'),
        ),
      );
    }
    return _ZoomablePhotoCard(
      key: const ValueKey('p07-detail-proof'),
      photo: item.proofPhoto,
      fit: BoxFit.contain,
      zoomLabel: context.tr('transparency.zoom'),
      errorLabel: context.tr('transparency.proofError'),
      onOpen: () => _openPhoto(
        context,
        item.proofPhoto,
        context.tr('transparency.proofError'),
      ),
    );
  }

  void _openPhoto(BuildContext context, String photo, String errorLabel) {
    showDialog<void>(
      context: context,
      builder: (context) => Dialog.fullscreen(
        child: ZoomablePhotoViewer(
          photoPaths: [photo],
          closeLabel: context.tr('p04_photo_close'),
          errorLabel: errorLabel,
          counterLabel: (current, total) => context.tr('p04_photo_counter', {
            'current': '${current + 1}',
            'total': '$total',
          }),
          zoomHint: context.tr('p04_zoom_hint'),
        ),
      ),
    );
  }
}

class _ZoomablePhotoCard extends StatelessWidget {
  const _ZoomablePhotoCard({
    super.key,
    required this.photo,
    required this.fit,
    required this.zoomLabel,
    required this.errorLabel,
    required this.onOpen,
    this.caption,
  });

  final String photo;
  final BoxFit fit;
  final String zoomLabel;
  final String errorLabel;
  final VoidCallback onOpen;
  final String? caption;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final cacheWidth =
        ((MediaQuery.sizeOf(context).width.clamp(0.0, 640.0) -
                    AppDimens.padding * 2) *
                MediaQuery.devicePixelRatioOf(context))
            .round()
            .clamp(1, 1600)
            .toInt();
    return _DetailCard(
      padding: EdgeInsets.zero,
      child: Column(
        children: [
          Image.asset(
            photo,
            fit: fit,
            cacheWidth: cacheWidth,
            errorBuilder: (_, _, _) => AspectRatio(
              aspectRatio: 3 / 2,
              child: _ProofNotice(
                icon: Icons.broken_image_outlined,
                message: errorLabel,
              ),
            ),
            frameBuilder: (context, child, frame, _) {
              if (frame == null) {
                return AspectRatio(
                  aspectRatio: 3 / 2,
                  child: ColoredBox(
                    color: scheme.surfaceContainerHighest,
                    child: Center(
                      child: Icon(
                        Icons.image_outlined,
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                );
              }
              return Semantics(
                button: true,
                label: zoomLabel,
                onTap: onOpen,
                excludeSemantics: true,
                child: InkWell(
                  onTap: onOpen,
                  child: Column(
                    children: [
                      AspectRatio(
                        aspectRatio: 3 / 2,
                        child: Stack(
                          fit: StackFit.expand,
                          children: [
                            ColoredBox(
                              color: scheme.surfaceContainerHighest,
                              child: child,
                            ),
                            PositionedDirectional(
                              top: AppDimens.spacingMD,
                              end: AppDimens.spacingMD,
                              child: DecoratedBox(
                                decoration: BoxDecoration(
                                  color: scheme.inverseSurface,
                                  shape: BoxShape.circle,
                                ),
                                child: Padding(
                                  padding: const EdgeInsets.all(
                                    AppDimens.spacingSM,
                                  ),
                                  child: Icon(
                                    Icons.zoom_in,
                                    size: 20,
                                    color: scheme.onInverseSurface,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      ColoredBox(
                        color: scheme.primaryContainer,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppDimens.padding,
                            vertical: AppDimens.spacingMD,
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                Icons.zoom_in,
                                size: 20,
                                color: scheme.onPrimaryContainer,
                              ),
                              const SizedBox(width: AppDimens.spacingSM),
                              Flexible(
                                child: Text(
                                  zoomLabel,
                                  textAlign: TextAlign.center,
                                  style: text.labelLarge?.copyWith(
                                    fontWeight: FontWeight.w600,
                                    color: scheme.onPrimaryContainer,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
          if (caption != null)
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppDimens.padding,
                vertical: AppDimens.spacingMD,
              ),
              child: Text(
                caption!,
                style: text.bodySmall?.copyWith(color: scheme.onSurfaceVariant),
              ),
            ),
        ],
      ),
    );
  }
}

class _SummaryCard extends StatelessWidget {
  const _SummaryCard({required this.item, required this.locale});

  final Disbursement item;
  final String locale;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    return _DetailCard(
      key: const ValueKey('p07-detail-summary'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          DisbursementStatusBadge(isDisbursed: item.isDisbursed),
          const SizedBox(height: AppDimens.spacingMD),
          Semantics(
            header: true,
            child: Text(
              item.category,
              style: text.titleLarge?.copyWith(
                fontWeight: FontWeight.w700,
                height: 1.3,
              ),
            ),
          ),
          const SizedBox(height: AppDimens.spacingSM),
          FittedBox(
            alignment: AlignmentDirectional.centerStart,
            fit: BoxFit.scaleDown,
            child: Text(
              Formatters.currency(item.amount, locale),
              maxLines: 1,
              style: text.headlineMedium?.copyWith(
                color: scheme.primary,
                fontWeight: FontWeight.w800,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _InfoCard extends StatelessWidget {
  const _InfoCard({
    required this.item,
    required this.dateText,
    required this.paid,
  });

  final Disbursement item;
  final String dateText;
  final bool paid;

  @override
  Widget build(BuildContext context) {
    return _DetailCard(
      key: const ValueKey('p07-detail-info'),
      child: Column(
        children: [
          _InfoRow(
            icon: Icons.business_outlined,
            label: context.tr('transparency.executor'),
            value: item.executor,
          ),
          if (paid) ...[
            const SizedBox(height: AppDimens.spacingMD),
            _InfoRow(
              icon: Icons.event_outlined,
              label: context.tr('transparency.pendingTitle'),
              value: dateText,
            ),
          ],
        ],
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Icon(icon, size: 20, color: Theme.of(context).colorScheme.primary),
        const SizedBox(width: AppDimens.spacingMD),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: text.labelMedium?.copyWith(
                  color: context.colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                value,
                style: text.bodyLarge?.copyWith(
                  fontWeight: FontWeight.w600,
                  height: 1.35,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _ScheduleCard extends StatelessWidget {
  const _ScheduleCard({required this.item, required this.dateText});

  final Disbursement item;
  final String dateText;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    return _DetailCard(
      key: const ValueKey('p07-detail-schedule'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: scheme.secondaryContainer,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.event_outlined,
                  color: scheme.onSecondaryContainer,
                ),
              ),
              const SizedBox(width: AppDimens.spacingMD),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      context.tr('transparency.scheduleLabel'),
                      style: text.labelMedium?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      dateText,
                      style: text.titleLarge?.copyWith(
                        fontWeight: FontWeight.w700,
                        height: 1.25,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: AppDimens.spacingMD),
          Text(
            context.tr('transparency.scheduled'),
            style: text.bodyMedium?.copyWith(
              height: 1.55,
              color: scheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}

class _ProofNotice extends StatelessWidget {
  const _ProofNotice({required this.icon, required this.message});

  final IconData icon;
  final String message;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 32, color: scheme.onSurfaceVariant),
          const SizedBox(height: AppDimens.spacingSM),
          Text(
            message,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodyMedium
                ?.copyWith(height: 1.5, color: scheme.onSurfaceVariant),
          ),
        ],
      ),
    );
  }
}

class _DetailCard extends StatelessWidget {
  const _DetailCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(AppDimens.padding),
  });

  final Widget child;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Card(
      margin: EdgeInsets.zero,
      elevation: 0,
      color: scheme.surfaceContainerLow,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppDimens.cardRadius),
        side: BorderSide(color: scheme.outlineVariant.withValues(alpha: 0.65)),
      ),
      child: Padding(padding: padding, child: child),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.label);

  final String label;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      header: true,
      child: Text(
        label,
        style: Theme.of(context).textTheme.titleMedium
            ?.copyWith(fontWeight: FontWeight.w700),
      ),
    );
  }
}

class _BottomCta extends StatelessWidget {
  const _BottomCta({required this.label, required this.onPressed});

  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: scheme.surface,
        border: Border(top: BorderSide(color: scheme.outlineVariant)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            AppDimens.padding,
            AppDimens.spacingSM,
            AppDimens.padding,
            AppDimens.spacingMD,
          ),
          child: Align(
            heightFactor: 1,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 640),
              child: PrimaryButton(label: label, onPressed: onPressed),
            ),
          ),
        ),
      ),
    );
  }
}

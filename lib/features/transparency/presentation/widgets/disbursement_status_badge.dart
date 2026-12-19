import 'package:flutter/material.dart';

import '../../../../core/localization/app_localizations.dart';
import '../../../../core/theme/app_colors.dart';

class DisbursementStatusBadge extends StatelessWidget {
  const DisbursementStatusBadge({super.key, required this.isDisbursed});

  final bool isDisbursed;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppDimens.spacingSM,
        vertical: AppDimens.spacingXS,
      ),
      decoration: ShapeDecoration(
        shape: const StadiumBorder(),
        color: (isDisbursed ? AppColors.success : AppColors.warning).withValues(
          alpha: 0.14,
        ),
      ),
      child: Text(
        context.tr(
          isDisbursed
              ? 'transparency.status.disbursed'
              : 'transparency.status.pending',
        ),
        style: Theme.of(context).textTheme.labelMedium?.copyWith(
          color: isDisbursed ? AppColors.successDeep : AppColors.warningDeep,
          fontWeight: FontWeight.w600,
          height: 1.3,
          letterSpacing: 0.15,
        ),
      ),
    );
  }
}

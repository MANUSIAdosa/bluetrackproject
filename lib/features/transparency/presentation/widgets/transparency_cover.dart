import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';

class TransparencyCover extends StatelessWidget {
  const TransparencyCover({
    super.key,
    required this.photo,
    required this.title,
    this.amount,
  });

  final String photo;
  final String title;
  final String? amount;

  @override
  Widget build(BuildContext context) {
    final type = Theme.of(context).textTheme;
    return ClipRRect(
      borderRadius: BorderRadius.circular(AppDimens.cardRadius),
      child: SizedBox(
        width: double.infinity,
        height: 180,
        child: ColoredBox(
          color: AppColors.oceanDeep,
          child: Stack(
            fit: StackFit.expand,
            children: [
              Image.asset(
                'assets/images/$photo.jpg',
                fit: BoxFit.cover,
                excludeFromSemantics: true,
                errorBuilder: (_, _, _) => const SizedBox.shrink(),
              ),
              const DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [Colors.black12, Colors.black54, Colors.black87],
                    stops: [0, 0.45, 1],
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(AppDimens.padding),
                child: Align(
                  alignment: AlignmentDirectional.bottomStart,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: type.titleMedium?.copyWith(
                          color: Colors.white,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      if (amount != null) ...[
                        const SizedBox(height: 4),
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            amount!,
                            maxLines: 1,
                            style: type.headlineLarge?.copyWith(
                              color: Colors.white,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

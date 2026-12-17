import 'package:flutter/material.dart';
import 'package:opennutritracker/core/presentation/widgets/app_card.dart';
import 'package:opennutritracker/core/styles/app_palette.dart';
import 'package:opennutritracker/core/styles/dimens.dart';

/// A destination, not a tab. A summary is optional and is never a full list.
class OverviewLinkCard extends StatelessWidget {
  final String identifier;
  final IconData icon;
  final String title;
  final String? subtitle;
  final VoidCallback onTap;
  final Widget? action;

  const OverviewLinkCard({
    super.key,
    required this.identifier,
    required this.icon,
    required this.title,
    this.subtitle,
    required this.onTap,
    this.action,
  });

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final text = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: Dimens.spacing16, vertical: Dimens.spacing4),
      child: Semantics(
        identifier: identifier,
        child: AppCard(
          borderRadius: Dimens.radiusM,
          onTap: onTap,
          padding: const EdgeInsets.all(Dimens.spacing12),
          child: Row(
            children: [
              Icon(icon, size: 24, color: palette.accent),
              const SizedBox(width: Dimens.spacing12),
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: text.titleMedium, maxLines: 2, overflow: TextOverflow.ellipsis),
                    if (subtitle != null) ...[
                      const SizedBox(height: Dimens.spacing4),
                      Text(subtitle!, style: text.bodySmall?.copyWith(color: palette.textMuted)),
                    ],
                  ],
                ),
              ),
              if (action != null) action!,
              const SizedBox(width: Dimens.spacing8),
              Icon(Icons.chevron_right_rounded, color: palette.textMuted),
            ],
          ),
        ),
      ),
    );
  }
}

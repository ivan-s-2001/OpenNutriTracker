import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_cache_manager/flutter_cache_manager.dart';
import 'package:opennutritracker/core/presentation/widgets/app_card.dart';
import 'package:opennutritracker/core/presentation/widgets/meal_value_unit_text.dart';
import 'package:opennutritracker/core/styles/app_palette.dart';
import 'package:opennutritracker/core/styles/app_design.dart';
import 'package:opennutritracker/core/utils/energy_display.dart';
import 'package:opennutritracker/core/styles/dimens.dart';
import 'package:opennutritracker/core/utils/locator.dart';
import 'package:opennutritracker/core/utils/navigation_options.dart';
import 'package:opennutritracker/features/add_meal/domain/entity/meal_entity.dart';
import 'package:opennutritracker/features/add_meal/presentation/log_tray.dart';
import 'package:opennutritracker/features/add_meal/presentation/add_meal_type.dart';
import 'package:opennutritracker/features/add_meal/presentation/widgets/favourite_toggle_button.dart';
import 'package:opennutritracker/features/add_meal/util/food_emoji_resolver.dart';
import 'package:opennutritracker/features/meal_detail/meal_detail_screen.dart';
import 'package:opennutritracker/generated/l10n.dart';
import 'package:opennutritracker/core/utils/extensions.dart';

class MealItemCard extends StatelessWidget {
  final DateTime day;
  final AddMealType addMealType;
  final MealEntity mealEntity;
  final bool usesImperialUnits;
  final String? favouriteSemanticsIdentifier;

  /// The add-food screen's "To log" list. With one, opening the food adds
  /// to it instead of logging, and [onQuickAdd] answers the +.
  final LogTray? logTray;

  /// What the + does when there is a list: add the food at its default
  /// amount without opening it. Null keeps the + opening the detail screen.
  final VoidCallback? onQuickAdd;

  const MealItemCard({
    super.key,
    required this.day,
    required this.mealEntity,
    required this.addMealType,
    required this.usesImperialUnits,
    this.favouriteSemanticsIdentifier,
    this.logTray,
    this.onQuickAdd,
  });

  @override
  Widget build(BuildContext context) {

    final palette = AppPalette.of(context);
    final accent = Theme.of(context).colorScheme.primary;
    final isRecipe = mealEntity.source == MealSourceEntity.recipe;
    final compact = !AppDesignTokens.of(context).isOriginal;
    final brand = mealEntity.brands?.trim();
    final energy = mealEntity.nutriments.energyKcal100;
    final energyLabel = energy != null && energy.isFinite && energy >= 0
        ? '${EnergyDisplay.formatWithUnit(context, energy)} · ${S.of(context).per100gmlLabel}' : null;
    final subtitle = [if (energyLabel != null) energyLabel, if (brand != null && brand.isNotEmpty) brand].join(' · ');
    // Colored emoji is reserved for FDC base-food items where the head
    // noun reliably identifies the food ("Milk, fluid, nonfat..." → milk).
    // OFF products are branded, so a head-noun match would often be
    // misleading; they keep the outline icon as a placeholder.
    final emoji = (mealEntity.thumbnailImageUrl == null && mealEntity.source == MealSourceEntity.fdc)
        ? resolveFoodEmoji(mealEntity.name)
        : null;
    return Padding(
      padding: EdgeInsets.symmetric(vertical: compact ? 2 : Dimens.spacing8),
      child: AppCard(
        onTap: () => _onItemPressed(context),
        borderRadius: compact ? Dimens.radiusS : Dimens.radiusL,
        padding: EdgeInsets.symmetric(horizontal: compact ? 12 : 12, vertical: compact ? 8 : 12),
        child: Row(
          children: [
            if (!compact) ...[
              _buildThumbnail(context, palette, accent, isRecipe, emoji, Dimens.mealThumb),
              const SizedBox(width: Dimens.spacing16),
            ],
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    mealEntity.name ?? '?',
                    style: (compact ? Theme.of(context).textTheme.bodyLarge : Theme.of(context).textTheme.titleSmall)?.copyWith(
                      fontWeight: compact ? FontWeight.w400 : FontWeight.w600,
                      color: palette.textStrong,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  if (compact && subtitle.isNotEmpty) ...[
                    const SizedBox(height: 3),
                    Text(subtitle, maxLines: 2, overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: palette.textMuted)),
                  ],
                  if (!compact && brand != null && brand.isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Text(brand, maxLines: 1, overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(color: palette.textMuted)),
                  ],
                  if (!compact && energy != null && energy.isFinite && energy >= 0) ...[
                    const SizedBox(height: 3),
                    Text(
                      '${EnergyDisplay.formatWithUnit(context, energy)} · ${S.of(context).per100gmlLabel}',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(color: palette.textMuted),
                    ),
                  ],
                  if (isRecipe || (!compact && mealEntity.mealQuantity != null)) ...[
                    const SizedBox(height: 2),
                    _buildSubtitle(context, palette, accent, isRecipe),
                  ],
                ],
              ),
            ),
            const SizedBox(width: Dimens.spacing8),
            // A builder row leaves the identifier out and its list carries
            // one (AGENTS.md, "Dynamic lists"); the add-item sheet's fixed
            // recent rows pass their own.
            FavouriteToggleButton(
              meal: mealEntity,
              semanticsIdentifier: favouriteSemanticsIdentifier,
            ),
            Semantics(
              identifier: 'meal-item-add',
              child: IconButton(
                style: IconButton.styleFrom(
                  foregroundColor: compact ? accent : Theme.of(context).colorScheme.onPrimary,
                  backgroundColor: compact ? palette.surfaceMuted : accent,
                  shape: const CircleBorder(),
                ),
                icon: const Icon(Icons.add_rounded, size: 24),
                onPressed: onQuickAdd ?? () => _onItemPressed(context),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildThumbnail(
    BuildContext context,
    AppPalette palette,
    Color accent,
    bool isRecipe,
    String? emoji,
    double size,
  ) {
    final radius = BorderRadius.circular(AppDesignTokens.of(context).radiusFor(Dimens.radiusS));
    if (mealEntity.thumbnailImageUrl != null) {
      return ClipRRect(
        borderRadius: radius,
        child: CachedNetworkImage(
          cacheManager: locator<CacheManager>(),
          fit: BoxFit.cover,
          width: size,
          height: size,
          imageUrl: mealEntity.thumbnailImageUrl ?? "",
        ),
      );
    }
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        borderRadius: radius,
        color: isRecipe ? accent.withValues(alpha: 0.16) : palette.surfaceMuted,
      ),
      child: emoji != null
          ? ExcludeSemantics(
              child: Text(emoji, style: const TextStyle(fontSize: 30)),
            )
          : Icon(
              isRecipe ? Icons.menu_book_rounded : Icons.restaurant_rounded,
              size: 26,
              color: isRecipe ? accent : palette.textMuted,
            ),
    );
  }

  Widget _buildSubtitle(BuildContext context, AppPalette palette, Color accent, bool isRecipe) {
    if (isRecipe) {
      return _labelChip(
        context,
        S.of(context).additionalInfoLabelRecipe,
        background: accent.withValues(alpha: 0.16),
        foreground: accent,
      );
    }

    // Do not show the provider name in everyday search results. The
    // existing detail-page attribution and provider metadata stay intact.
    final quantity = mealEntity.mealQuantity != null
        ? MealValueUnitText(
            value: mealEntity.mealQuantity?.toLenientDoubleOrNull() ?? 0,
            meal: mealEntity,
            usesImperialUnits: usesImperialUnits,
          )
        : null;
    return quantity ?? const SizedBox();
  }

  Widget _labelChip(
    BuildContext context,
    String label, {
    required Color background,
    required Color foreground,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: Dimens.spacing8, vertical: Dimens.spacing4),
      decoration: BoxDecoration(
        color: background,
        borderRadius: Dimens.borderRadiusS,
      ),
      child: Text(
        label,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
          color: foreground,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }

  void _onItemPressed(BuildContext context) {
    Navigator.of(context).pushNamed(
      NavigationOptions.mealDetailRoute,
      arguments: MealDetailScreenArguments(
        mealEntity,
        addMealType.getIntakeType(),
        day,
        usesImperialUnits,
        logTray: logTray,
      ),
    );
  }
}

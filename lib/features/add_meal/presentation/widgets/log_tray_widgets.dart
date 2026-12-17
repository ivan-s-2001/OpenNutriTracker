import 'package:flutter/material.dart';
import 'package:opennutritracker/core/presentation/widgets/app_card.dart';
import 'package:opennutritracker/core/styles/app_palette.dart';
import 'package:opennutritracker/core/utils/energy_display.dart';
import 'package:opennutritracker/features/add_meal/presentation/log_tray.dart';
import 'package:opennutritracker/generated/l10n.dart';

/// A single, compact review surface for the pending meal.
class LogTrayList extends StatelessWidget {
  final LogTray tray;

  const LogTrayList({super.key, required this.tray});

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final text = Theme.of(context).textTheme;
    final items = tray.items;
    final total = EnergyDisplay.formatSumWithUnit(
      context, items.map((item) => item.kcal),
    );
    return AppCard(
      key: const ValueKey('log-tray-card'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(12, 4, 4, 4),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(S.of(context).logTrayTitle(items.length),
                        style: text.titleMedium?.copyWith(fontWeight: FontWeight.w600)),
                      Text(total, key: const ValueKey('log-tray-total'),
                        style: text.bodySmall?.copyWith(color: palette.textMuted)),
                    ],
                  ),
                ),
                Semantics(
                  identifier: 'add-meal-tray-clear',
                  child: TextButton(
                    onPressed: tray.clear,
                    child: Text(S.of(context).profileTargetWeightClearAction),
                  ),
                ),
              ],
            ),
          ),
          Semantics(
            identifier: 'add-meal-tray-list',
            container: true,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (var i = 0; i < items.length; i++)
                  _LogTrayRow(
                    item: items[i],
                    onRemove: () => tray.removeAt(i),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 4),
        ],
      ),
    );
  }
}

class _LogTrayRow extends StatelessWidget {
  final LogTrayItem item;
  final VoidCallback onRemove;

  const _LogTrayRow({required this.item, required this.onRemove});

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final text = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(12, 4, 4, 4),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(item.meal.name ?? '?', maxLines: 2,
                  overflow: TextOverflow.ellipsis, style: text.titleSmall),
                const SizedBox(height: 2),
                Text(item.amountLabel, style: text.bodySmall?.copyWith(color: palette.textMuted)),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Flexible(
            child: Text(logTrayKcalLabel(context, item.kcal),
              textAlign: TextAlign.end,
              style: text.titleSmall?.copyWith(color: palette.textStrong)),
          ),
          Semantics(
            identifier: 'add-meal-tray-remove',
            child: IconButton(
              onPressed: onRemove,
              tooltip: S.of(context).logTrayRemoveLabel,
              icon: Icon(Icons.close_rounded, color: palette.textMuted, size: 20),
            ),
          ),
        ],
      ),
    );
  }
}

/// The one button that writes the whole list to the diary.
class LogTrayLogButton extends StatelessWidget {
  final LogTray tray;
  final VoidCallback? onPressed;

  const LogTrayLogButton({
    super.key,
    required this.tray,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    final label = S.of(context).bulkAddSubmitLabel(tray.length);
    // The sum of the rows as shown above it, not the rounded exact sum,
    // so the list adds up on screen (#1469).
    final kcal = EnergyDisplay.formatSumWithUnit(
      context,
      tray.items.map((item) => item.kcal),
    );
    return Semantics(
      identifier: 'add-meal-tray-log',
      child: FilledButton(
        onPressed: onPressed,
        style: FilledButton.styleFrom(
          minimumSize: const Size.fromHeight(54),
          padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 8),
          shape: const StadiumBorder(),
        ),
        // Label and total share the line where they fit; at large text
        // sizes the total wraps under the label rather than squeezing it.
        child: Wrap(
          alignment: WrapAlignment.center,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 12,
          children: [
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.check_rounded),
                const SizedBox(width: 8),
                Flexible(child: Text(label)),
              ],
            ),
            Text(kcal, style: const TextStyle(fontWeight: FontWeight.w600)),
          ],
        ),
      ),
    );
  }
}

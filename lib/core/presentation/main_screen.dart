import 'dart:async';

import 'package:flutter/material.dart';
import 'package:opennutritracker/app/navigation/module_registry.dart';
import 'package:opennutritracker/core/presentation/widgets/app_card.dart';
import 'package:opennutritracker/core/presentation/widgets/content_width.dart';
import 'package:opennutritracker/core/styles/dimens.dart';
import 'package:opennutritracker/core/utils/health_rationale_service.dart';
import 'package:opennutritracker/core/utils/navigation_options.dart';
import 'package:opennutritracker/generated/l10n.dart';

/// App-level dashboard. Feature screens and their state are mounted only
/// when their module is opened.
class MainScreen extends StatefulWidget {
  const MainScreen({super.key});

  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> with WidgetsBindingObserver {
  bool _checkingHealthRationale = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) unawaited(_maybeOpenHealthRationale());
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    super.didChangeAppLifecycleState(state);
    if (state == AppLifecycleState.resumed) {
      unawaited(_maybeOpenHealthRationale());
    }
  }

  // This is an app-level Android intent, not a feature tile action.
  Future<void> _maybeOpenHealthRationale() async {
    if (_checkingHealthRationale) return;
    _checkingHealthRationale = true;
    final bool requested;
    try {
      requested = await HealthRationaleService.consumePendingRequest();
    } finally {
      _checkingHealthRationale = false;
    }
    if (!requested || !mounted) return;
    await Navigator.of(context).pushNamed(NavigationOptions.healthSyncRoute);
  }

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(s.homeLabel)),
      body: ContentWidth(
        child: ListView(
          padding: const EdgeInsets.all(Dimens.spacing16),
          children: [
            // Wrap allows further modules without changing the route shell.
            Wrap(
              spacing: Dimens.spacing12,
              runSpacing: Dimens.spacing12,
              children: [
                for (final module in appModules)
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 192),
                  child: Semantics(
                    identifier: 'module-${module.id}',
                    button: true,
                    child: AppCard(
                      width: double.infinity,
                      onTap: () => Navigator.of(context).pushNamed(
                        module.entryRoute,
                      ),
                      padding: const EdgeInsets.all(Dimens.spacing16),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(
                            module.icon,
                            size: 32,
                            color: theme.colorScheme.primary,
                          ),
                          const SizedBox(height: Dimens.spacing24),
                          Text(module.title(context), style: theme.textTheme.titleMedium),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

import 'package:opennutritracker/features/add_meal/data/data_sources/external_food_data_source.dart';
import 'package:flutter/material.dart';
import 'package:opennutritracker/core/domain/entity/config_entity.dart';
import 'package:opennutritracker/core/domain/usecase/add_config_usecase.dart';
import 'package:opennutritracker/core/domain/usecase/get_config_usecase.dart';
import 'package:opennutritracker/core/utils/locator.dart';
import 'package:opennutritracker/core/utils/off_const.dart';
import 'package:opennutritracker/features/add_meal/data/dto/sp/sp_const.dart';
import 'package:opennutritracker/generated/l10n.dart';
import 'package:opennutritracker/core/utils/safe_url_launcher.dart';
import 'package:url_launcher/url_launcher.dart';

/// Settings → Food databases: lets the user pick which food databases the
/// search screens draw from. State is persisted on
/// [ConfigEntity.foodSourceToggles]; a source not present in the map
/// defaults to enabled, so users who never visit this screen search every
/// database. Open Food Facts powers the product and barcode search and is
/// shown as a fixed, always-on entry.
class FoodSourcesScreen extends StatefulWidget {
  const FoodSourcesScreen({super.key});

  @override
  State<FoodSourcesScreen> createState() => _FoodSourcesScreenState();
}

class _FoodSourcesScreenState extends State<FoodSourcesScreen> {
  Map<String, bool> _toggles = <String, bool>{};
  bool _loading = true;
  final _configuredExternal = <ExternalFoodSource>{};

  @override
  void initState() {
    super.initState();
    _loadToggles();
  }

  Future<void> _loadToggles() async {
    final config = await locator<GetConfigUsecase>().getConfig();
    final configured = <ExternalFoodSource>{};
    if (locator.isRegistered<ExternalFoodCredentials>()) {
      for (final source in ExternalFoodSource.values) {
        try {
          final value = await locator<ExternalFoodCredentials>().read(source);
          if (value?.isNotEmpty == true) configured.add(source);
        } catch (_) {
          // Secure storage unavailable; keep the original screen usable.
        }
      }
    }
    if (!mounted) return;
    setState(() {
      _configuredExternal..clear()..addAll(configured);
      _toggles = Map<String, bool>.from(config.foodSourceToggles);
      _loading = false;
    });
  }

  Future<void> _toggle(String sourceCode, bool enabled) async {
    setState(() => _toggles[sourceCode] = enabled);
    await locator<AddConfigUsecase>().setConfigFoodSourceToggles(_toggles);
  }

  /// Opens the database's public website in the in-app browser (Custom
  /// Tabs / SFSafariViewController) so the user stays inside the app.
  Future<void> _openSourceInfo(String url) async {
    final messenger = ScaffoldMessenger.of(context);
    final errorText = S.of(context).errorOpeningBrowser;
    if (await tryLaunchExternalUrl(url, mode: LaunchMode.inAppBrowserView)) {
      return;
    }
    messenger.showSnackBar(SnackBar(content: Text(errorText)));
  }

  Widget _infoButton(String url) => IconButton(
        icon: const Icon(Icons.info_outline_rounded),
        onPressed: () => _openSourceInfo(url),
      );

  Future<void> _configureExternal(ExternalFoodSource source) async {
    final s = S.of(context);
    final store = locator<ExternalFoodCredentials>();
    final messenger = ScaffoldMessenger.of(context);
    final controller = TextEditingController();
    try {
      final existing = await store.read(source);
      if (!mounted) return;
      final value = await showDialog<String>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(SPConst.foodSourceDisplayNames[source.code] ?? source.name),
          content: SingleChildScrollView(child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(source == ExternalFoodSource.yazio
                  ? s.externalYazioHelp : s.externalUsdaHelp),
              const SizedBox(height: 12),
              TextField(
                controller: controller,
                obscureText: true,
                autocorrect: false,
                enableSuggestions: false,
                decoration: InputDecoration(labelText: s.externalFoodCredentialLabel),
              ),
            ],
          )),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context),
              child: Text(MaterialLocalizations.of(context).cancelButtonLabel)),
            if (existing?.isNotEmpty == true)
              TextButton(onPressed: () => Navigator.pop(context, ''),
                child: Text(s.externalFoodDisconnectLabel)),
            FilledButton(onPressed: () {
              final value = controller.text.trim();
              if (value.isNotEmpty) Navigator.pop(context, value);
            }, child: Text(s.buttonSaveLabel)),
          ],
        ),
      );
      if (value == null || !mounted) return;
      await store.write(source, value);
      if (!mounted) return;
      setState(() {
        if (value.isEmpty) {
          _configuredExternal.remove(source);
        } else {
          _configuredExternal.add(source);
        }
      });
    } catch (_) {
      if (mounted) messenger.showSnackBar(SnackBar(content: Text(s.externalFoodCredentialError)));
    } finally {
      controller.dispose();
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(s.settingsFoodSourcesLabel)),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 16.0, vertical: 8.0),
                  child: Text(
                    s.foodSourcesHelpText,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ),
                SwitchListTile(
                  secondary: _infoButton(OFFConst.offWebsiteUrl),
                  title: const Text(OFFConst.offSourceName),
                  subtitle: Text(s.foodSourcesAlwaysEnabledLabel),
                  value: true,
                  onChanged: null,
                ),
                for (final sourceCode in SPConst.settingsSelectableFoodSources)
                  SwitchListTile(
                    secondary: _infoButton(
                      SPConst.foodSourceWebsites[sourceCode]!,
                    ),
                    title: Text(
                      SPConst.foodSourceDisplayNames[sourceCode] ?? sourceCode,
                    ),
                    value: _toggles[sourceCode] ?? true,
                    onChanged: (value) => _toggle(sourceCode, value),
                  ),
                if (locator.isRegistered<ExternalFoodCredentials>()) ...[
                  const Divider(),
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: Text(s.externalFoodSourcesLabel,
                      style: Theme.of(context).textTheme.titleMedium),
                  ),
                  for (final source in ExternalFoodSource.values)
                    ListTile(
                      title: Text(SPConst.foodSourceDisplayNames[source.code] ?? source.name),
                      subtitle: Text(_configuredExternal.contains(source)
                          ? s.externalFoodConfiguredLabel : s.externalFoodNotConfiguredLabel),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () => _configureExternal(source),
                    ),
                ],
              ],
            ),
    );
  }
}

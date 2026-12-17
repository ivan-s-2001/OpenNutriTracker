import 'package:flutter/material.dart';
import 'package:opennutritracker/app/navigation/app_module.dart';
import 'package:opennutritracker/modules/food/food_module.dart';

// Only working modules are registered. No placeholder fitness/recovery pages.
final List<AppModule> appModules = List.unmodifiable([foodModule]);

final Map<String, WidgetBuilder> moduleRoutes = collectModuleRoutes(appModules);

Map<String, WidgetBuilder> collectModuleRoutes(Iterable<AppModule> modules) {
  final routes = <String, WidgetBuilder>{};
  final ids = <String>{};
  for (final module in modules) {
    if (!ids.add(module.id)) {
      throw StateError('Duplicate module id: ${module.id}');
    }
    if (!module.routes.containsKey(module.entryRoute)) {
      throw StateError('Missing entry route for module ${module.id}');
    }
    for (final entry in module.routes.entries) {
      if (routes.containsKey(entry.key)) {
        throw StateError('Duplicate module route: ${entry.key}');
      }
      routes[entry.key] = entry.value;
    }
  }
  return Map.unmodifiable(routes);
}

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:opennutritracker/app/navigation/app_module.dart';
import 'package:opennutritracker/app/navigation/module_registry.dart';
import 'package:opennutritracker/core/utils/navigation_options.dart';

void main() {
  AppModule module(String id, String route) => AppModule(
        id: id,
        entryRoute: route,
        icon: Icons.restaurant,
        title: (_) => id,
        routes: {route: (_) => const SizedBox()},
      );

  test('only implemented modules are exposed and Food owns its routes', () {
    expect(appModules.map((m) => m.id), ['food']);
    expect(moduleRoutes.keys, containsAll([
      NavigationOptions.foodRoute,
      NavigationOptions.addMealRoute,
      NavigationOptions.recipeBuilderRoute,
      NavigationOptions.trendsRoute,
    ]));
    expect(moduleRoutes.containsKey(NavigationOptions.mainRoute), isFalse);
    expect(moduleRoutes.containsKey(NavigationOptions.profileRoute), isFalse);
    expect(moduleRoutes.containsKey(NavigationOptions.healthSyncRoute), isFalse);
  });

  test('duplicate module IDs or route names cannot shadow each other', () {
    expect(() => collectModuleRoutes([module('a', 'one'), module('a', 'two')]),
        throwsStateError);
    expect(() => collectModuleRoutes([module('a', 'one'), module('b', 'one')]),
        throwsStateError);
  });
}

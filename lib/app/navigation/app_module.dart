import 'package:flutter/material.dart';

/// The app shell sees only the module entry point and its registered routes.
/// A module does not own the global profile, theme or device services.
class AppModule {
  final String id;
  final String entryRoute;
  final IconData icon;
  final String Function(BuildContext) title;
  final Map<String, WidgetBuilder> routes;

  const AppModule({
    required this.id,
    required this.entryRoute,
    required this.icon,
    required this.title,
    required this.routes,
  });
}

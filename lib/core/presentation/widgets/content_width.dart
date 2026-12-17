import 'package:flutter/material.dart';

/// Keep real phone-sized content readable on a wide browser without
/// duplicating the mobile layout or pinning it to a fixed phone viewport.
class ContentWidth extends StatelessWidget {
  final Widget child;
  const ContentWidth({super.key, required this.child});

  @override
  Widget build(BuildContext context) => Center(
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 720),
      child: child,
    ),
  );
}

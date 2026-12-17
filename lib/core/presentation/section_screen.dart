import 'package:flutter/material.dart';
import 'package:opennutritracker/core/presentation/widgets/content_width.dart';

/// A secondary destination with normal back navigation. The content is the
/// existing feature page rather than a second version of its UI.
class SectionScreen extends StatelessWidget {
  final String title;
  final Widget child;
  const SectionScreen({super.key, required this.title, required this.child});

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(title)),
    body: ContentWidth(child: child),
  );
}

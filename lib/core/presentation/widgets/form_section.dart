import 'package:flutter/material.dart';
import 'package:opennutritracker/core/presentation/widgets/app_card.dart';
import 'package:opennutritracker/core/styles/app_palette.dart';

/// One semantic form section, with a single surface and no decorative border.
class FormSection extends StatelessWidget {
  final String? title;
  final String? description;
  final List<Widget> children;

  const FormSection({super.key, this.title, this.description, required this.children});

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final palette = AppPalette.of(context);
    return AppCard(
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          if (title != null)
            Text(title!, style: text.titleMedium?.copyWith(fontWeight: FontWeight.w600)),
          if (description != null) ...[
            if (title != null) const SizedBox(height: 4),
            Text(description!, style: text.bodySmall?.copyWith(color: palette.textMuted)),
          ],
          if (title != null || description != null) const SizedBox(height: 12),
          for (var index = 0; index < children.length; index++) ...[
            if (index > 0) const SizedBox(height: 12),
            children[index],
          ],
        ],
      ),
    );
  }
}

/// Keep related fields on one line only while each field has enough space.
/// Large accessibility fonts and narrow screens automatically stack.
class ResponsiveFormFields extends StatelessWidget {
  final List<Widget> children;
  final double minFieldWidth;

  const ResponsiveFormFields({super.key, required this.children, this.minFieldWidth = 100});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, constraints) {
      final scale = MediaQuery.textScalerOf(context).scale(14) / 14;
      final requiredWidth = children.length * minFieldWidth * scale +
          (children.length - 1) * 8;
      if (constraints.maxWidth < requiredWidth) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            for (var index = 0; index < children.length; index++) ...[
              if (index > 0) const SizedBox(height: 8),
              children[index],
            ],
          ],
        );
      }
      return Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (var index = 0; index < children.length; index++) ...[
            if (index > 0) const SizedBox(width: 8),
            Expanded(child: children[index]),
          ],
        ],
      );
    });
  }
}

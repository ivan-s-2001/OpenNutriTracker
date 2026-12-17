import 'package:flutter/material.dart';
import 'package:opennutritracker/core/styles/app_palette.dart';
import 'package:opennutritracker/core/styles/dimens.dart';
import 'package:opennutritracker/core/utils/custom_icons.dart';
import 'package:opennutritracker/generated/l10n.dart';

class MealSearchBar extends StatefulWidget {
  final ValueNotifier<String> searchStringListener;
  final Function(String) onSearchSubmit;
  // Fired on every keystroke for debounced search-as-you-type. Optional so
  // callers that only want submit-on-enter can omit it.
  final Function(String)? onSearchChanged;
  // Nullable so callers that don't surface a barcode flow (e.g. the recipe
  // ingredient picker) can omit the suffix icon entirely.
  final Function()? onBarcodePressed;

  const MealSearchBar({
    super.key,
    required this.searchStringListener,
    required this.onSearchSubmit,
    required this.onBarcodePressed,
    this.onSearchChanged,
  });

  @override
  State<MealSearchBar> createState() => _MealSearchBarState();
}

class _MealSearchBarState extends State<MealSearchBar> {
  // Owned by the State so it survives parent rebuilds. The add-meal screen
  // switches search source on the first keystroke, which rebuilds this widget;
  // a controller created per build would be replaced and would swallow that
  // first character (the "first input ignored" bug).
  final _searchTextController = TextEditingController();

  @override
  void dispose() {
    _searchTextController.dispose();
    super.dispose();
  }

  void _changed(String input) {
    widget.searchStringListener.value = input;
    widget.onSearchChanged?.call(input);
  }

  void _submit() {
    FocusManager.instance.primaryFocus?.unfocus();
    widget.onSearchSubmit(_searchTextController.text);
  }

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final s = S.of(context);
    return Semantics(
      identifier: 'meal-search-field',
      child: TextField(
        controller: _searchTextController,
        textInputAction: TextInputAction.search,
        style: Theme.of(context).textTheme.bodyLarge,
        onChanged: _changed,
        onSubmitted: widget.onSearchSubmit,
        decoration: InputDecoration(
          hintText: s.searchLabel,
          hintStyle: Theme.of(context).textTheme.bodyLarge?.copyWith(color: palette.textMuted),
          prefixIcon: Semantics(
            identifier: 'meal-search-submit',
            container: true,
            child: IconButton(
              onPressed: _submit,
              tooltip: s.searchLabel,
              icon: Icon(Icons.search_rounded, size: 22, color: palette.accent),
            ),
          ),
          suffixIcon: ValueListenableBuilder<TextEditingValue>(
            valueListenable: _searchTextController,
            builder: (context, value, _) => Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (value.text.isNotEmpty)
                  IconButton(
                    tooltip: MaterialLocalizations.of(context).deleteButtonTooltip,
                    icon: const Icon(Icons.close_rounded, size: 20),
                    color: palette.textMuted,
                    onPressed: () {
                      _searchTextController.clear();
                      _changed('');
                      // Submit-only callers still need the empty query.
                      if (widget.onSearchChanged == null) widget.onSearchSubmit('');
                    },
                  ),
                if (widget.onBarcodePressed != null)
                  Semantics(
                    identifier: 'meal-search-barcode',
                    container: true,
                    child: IconButton(
                      icon: Icon(CustomIcons.barcode_scan, size: 22, color: palette.accent),
                      tooltip: s.scanProductLabel,
                      onPressed: widget.onBarcodePressed,
                    ),
                  ),
              ],
            ),
          ),
          filled: true,
          fillColor: palette.surface,
          border: const OutlineInputBorder(borderRadius: BorderRadius.all(Radius.circular(28)), borderSide: BorderSide.none),
          enabledBorder: const OutlineInputBorder(borderRadius: BorderRadius.all(Radius.circular(28)), borderSide: BorderSide.none),
          focusedBorder: OutlineInputBorder(borderRadius: const BorderRadius.all(Radius.circular(28)), borderSide: BorderSide(color: palette.accent, width: 2)),
          contentPadding: const EdgeInsets.symmetric(
            vertical: Dimens.spacing12,
            horizontal: Dimens.spacing12,
          ),
        ),
      ),
    );
  }
}

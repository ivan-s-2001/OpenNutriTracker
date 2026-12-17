import 'package:flutter/material.dart';
import 'package:opennutritracker/core/utils/navigation_options.dart';
import 'package:opennutritracker/generated/l10n.dart';

/// One standard app bar built on the existing Material theme.
/// Root/module screens expose the shared profile; detail screens keep
/// their contextual actions and normal back navigation.
AppBar appHeader(
  BuildContext context, {
  required String title,
  bool showProfile = false,
  Color? backgroundColor,
  List<Widget> actions = const [],
}) => AppBar(
  title: Text(title),
  backgroundColor: backgroundColor,
  actions: [
    ...actions,
    if (showProfile)
      Semantics(
        identifier: 'nav-you',
        child: IconButton(
          tooltip: S.of(context).youLabel,
          icon: const Icon(Icons.account_circle_outlined),
          onPressed: () => Navigator.of(context).pushNamed(
            NavigationOptions.profileRoute,
          ),
        ),
      ),
  ],
);

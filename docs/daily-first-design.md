# Daily-first navigation and design system

The primary destination is Home. No persistent bottom tab bar or IndexedStack.
From the date row, users open the calendar/history route. From the profile
button, users open personal data and settings. Meals, activity, trends and the
recipe/custom-food library are reached through overview cards. The add button
opens the existing add-item sheet. After saving, the nearest daily context
remains on the stack. A profile switch still replaces the entire navigation
stack, as before.

Feature pages keep their existing BLoCs, repositories, persisted models and
edit/import/share flows. Home and its meal/activity detail routes observe the
same HomeBloc. Historical diary detail remains in the existing detailed list
layout for now. Secondary overview destinations mount when opened.

Design tokens:
- app_palette.dart: semantic colour roles and active palette ThemeExtension
- app_design.dart: original/custom presets, radius and control tokens
- typography.dart: text roles using existing bundled Nunito
- app_theme.dart: Material widget themes
- AppCard: reusable surface treatment
- Dimens: spacing and common layout constants

Custom is the default in the app. In profile -> appearance -> Design preview,
the original style can be selected for the current session. No additional Hive
field or migration is needed. The blue accent and cool neutral surface values
are a proposed starting design, not a frozen visual specification. Light/dark
and existing user accent preferences still work. Some individual widgets still
have local geometry; replace these with role-based tokens as they are revised.

After updating this branch, regenerate localizations before compiling:
```powershell
flutter gen-l10n
flutter build web --release --no-web-resources-cdn --optimization-level=1 --no-tree-shake-icons
```

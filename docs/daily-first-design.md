# Daily-first navigation and design system

One daily overview on main. The calendar date bar steps between days;
tapping its date opens the existing calendar picker with logged-day markers.
The previous diary route is a legacy URL alias for MainScreen, not a second
destination. The old DiaryPage is no longer mounted by the application.

Today uses HomeBloc for current goals and native widget publication. Historical
days use CalendarDayBloc with explicit date labels, stored targets and the
entries for that day. Both use HomeOverview, the same dashboard, meal cards,
meal detail, activity detail and nutrient panel. The historical add button
receives the selected date, and edits/deletes bind the date at the time the
action starts. Historical copies explicitly target today. The current-day
water/weight/fasting controls are hidden for past days, rather than showing
current figures or changing today's records from a historical view.

Legacy diary widgets and their regression tests have not yet been removed.
The underlying BLoCs, storage, QR formats, persisted sort preferences and
calculation APIs remain compatible. No schema migration.

Design tokens:
- app_palette.dart: semantic colour roles and active palette ThemeExtension
- app_design.dart: original/custom presets, radius and control tokens
- typography.dart: text roles using existing bundled Nunito
- app_theme.dart: Material widget themes
- AppCard: reusable surface treatment
- Dimens: spacing and common layout constants

Custom is the default in the app. In profile -> appearance -> Design preview,
the original style can be selected for the current session.

Local web verification:
```powershell
flutter gen-l10n
flutter build web --release --no-web-resources-cdn --optimization-level=1 --no-tree-shake-icons
```

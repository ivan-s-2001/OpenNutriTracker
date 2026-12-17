# Daily-first navigation and design system

The app dashboard (`main`) currently contains only the Food module tile.
It is generated from `app/navigation/module_registry.dart`; Food registers
its route builders in `modules/food/food_module.dart`. The current route names
are retained until navigation is migrated as a single verified change.
The existing daily overview lives on `food`, with its existing contextual
meal, activity, profile, library and trends destinations. Logging returns
to the nearest food context instead of the module dashboard.
The calendar date bar steps between days;
tapping its date opens the existing calendar picker with logged-day markers.
There is no second diary route or compatibility alias.

Today uses HomeBloc for current goals and native widget publication. Historical
days use CalendarDayBloc with explicit date labels, stored targets and the
entries for that day. Both use HomeOverview, the same dashboard, meal cards,
meal detail, activity detail and nutrient panel. The historical add button
receives the selected date, and edits/deletes bind the date at the time the
action starts. Historical copies explicitly target today. The current-day
water/weight/fasting controls are hidden for past days, rather than showing
current figures or changing today's records from a historical view.

The obsolete diary screen and day-list composition are removed. Calendar and
historical-entry services are shared by the remaining daily screen. Storage,
QR formats and persisted sort preferences are unchanged. No schema migration.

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

## Shared dashboard and food boundaries

The shared app header is `appHeader` (native Material app bar and existing
theme). Dashboard and module entry screens expose the same profile action;
detail/form screens retain their contextual actions and back navigation.

Main owns the weight summary, quick weight editor, weight history and activity
journal entry. The activity journal uses the same DailyDateBar as Food and
supports prior days. Weight projections and charts live on WeightHistoryScreen.
Health workout import runs from the application dashboard lifecycle, not Food.
Food shows intake, goal, macros, meal summaries, water, fasting, micronutrients,
nutrition trends and recipes/products. Activity energy still contributes to the
existing calorie-goal calculation according to the existing policy; it is not
a separate input on the Food screen. Food's add sheet contains no activity.
The shared HomeBloc and existing persistence are intentionally retained until
the domain/DI split; global vs. Food settings still need separation.

## Surface and focus rule

Cards, list containers, inactive fields, chips, switches and resting buttons
have no decorative perimeter stroke. Use semantic surface fills, spacing and
text contrast for hierarchy. Active text entry may use a 2 logical-pixel
accent outline; focused invalid fields use the semantic error colour. Unfocused
invalid fields use the error label and tinted fill. Preserve visible keyboard
focus and meaningful chart marks, separators and selection indicators. Product
search and food/recipe forms inherit input styling from buildAppTheme rather
than inventing per-screen border styles.


## Active visual direction: MyFitnessPal Today-inspired

Reference: https://support.myfitnesspal.com/hc/en-us/articles/39985611667341-Your-Today-tab
The custom preset is the app-wide reference direction, not a copy of proprietary
assets or a claim to have the original internal design tokens.

- Cool blue-gray canvas, white surface, ink foreground, muted secondary text.
- Light default action blue #005FE0; fixed nutrition roles: carbs #007572,
  fat #7825A5, protein #986009, water #006FBF. Dark theme has independent
  contrast-adjusted values. Explicit user accent and Material You overrides
  remain valid; neither changes nutrition/hydration roles.
- Native Material sans-serif typography in custom mode. Existing Nunito in
  the original preview is retained. No new font assets or network dependencies.
- Card radius 14 dp, smaller surfaces 12 dp, controls 48 dp, pill-shaped
  buttons, app bar 56 dp. Borderless resting surfaces and no decorative shadow.
- Ordinary section/meal icons are unboxed; text communicates structure.
  Focused fields retain an accessible 2 dp accent outline.
- Daily nutrition: calorie amount and target, linear energy progress, water
  circle on the right, and three full-width macro columns beneath. No second
  water card, no extra nutrition navigation, no fitness placeholders.

This is a visual-system change. Existing routes, storage, user preferences,
logging and data calculations stay unchanged. Screen-by-screen visual review
is still needed for feature widgets with local styles.

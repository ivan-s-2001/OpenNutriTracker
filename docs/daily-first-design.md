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


## Active visual reference: MyFitnessPal Today (2026)

Use the actual screenshots, not a generic card-based interpretation.

- Today: https://support.myfitnesspal.com/hc/en-us/articles/39985611667341-Your-Today-tab
- Food search: https://support.myfitnesspal.com/hc/article_attachments/38621827493389
- Food detail: https://support.myfitnesspal.com/hc/article_attachments/38621827495949

The color values are approximations of the public images, not original
MyFitnessPal design tokens. Today alone uses the light blue-to-neutral
gradient; working screens use a neutral gray canvas. White overview cards
use 16 dp rounding; compact result rows use 8 dp. Search is a white pill
with a blue magnifier, and source filters are text tabs with a short active
indicator, not filled chips. Meal headers have unboxed blue meal icons.
Empty collapsed meals are one-line rows with the Add action.
Food results prioritize name, energy basis and brand over illustrations.

Explicit project differences: one daily nutrition card with water on the
right; expand meal rows inline; retain the shared app header and module
routing; no decorative outlines (a meaningful focus outline is allowed).
Do not introduce a subscription flow, remove source filters, or copy
features unrelated to the user's diary.

The detail and product editor require a separate screen-by-screen visual
comparison; passing layout and interaction tests is not visual approval.
Keep the existing data validation and normalization fixes. Do not spread
new local styling to recipes/settings until the reference screen matches.

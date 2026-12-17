# Unified fitness platform — implementation scope

The product is one local-first Flutter app based on OpenNutriTracker, with
one design system, one profile and no duplicate diaries. It is not a bundle
of independent apps. Medical records, medication schedules, doctors and labs
are explicitly out of scope, as are mandatory accounts and an owned server.

## Product navigation

Target: three primary destinations — Main (daily health/energy overview),
Fitness (training and activity), Food (nutrition). Profile, settings and
devices are shared. No nested tab bars. During the transition the working
Food module remains accessible from the dashboard; no empty Fitness tab
until a usable vertical slice exists.

Main will summarize intake, expenditure, steps, activity, body mass, goals,
sleep, heart rate, stress, SpO2 and recovery when the corresponding data exists.
Missing measurements are unavailable, never invented zero values. Cards link
to their owning detail screens.

Food retains the existing calendar and meal summaries, search by product,
brand and barcode, favorites, history, custom products, recipes and nutrition
goals. Raw ingredients plus actual cooked weight define prepared portions.
Import/export must not silently overwrite conflicting products or diary entries.

Fitness will own exercise catalog, plans, programs, templates, execution,
progress and the unified activity journal. Strength, cardio, mobility, sport,
walking and mixed sessions use one timeline. Support normal sets, supersets,
trisets, giant sets, circuits, drop/warmup/failure sets, assistance, unilateral
sets, distance and time. Keep planned and completed values separately. Support
quick logging and explicit start/end timing, rest, pauses, editing and recovery
of interrupted sessions. Never auto-start the next set.

## Ownership and dependencies

- App: dashboard, primary navigation, bootstrap, module registry.
- Core: existing design tokens and components, storage infrastructure, units,
  time/day boundaries, localization, platform capabilities.
- Shared: profile, measurements, activity ledger, energy estimates, device
  adapters, user preferences and backup coordination.
- Food: intake, products, meals, recipes, food-specific goals and analytics.
- Fitness: exercise and program catalog, workout sessions and workout progress.
- Device providers: normalize vendor measurements, preserve raw source and
  provenance; never own workout execution.

Dependencies point inward to domain contracts. No feature calls another
feature's screens or BLoC directly. Existing Hive type IDs, stored entries,
encryption keys and profile isolation must survive each refactor. Do not copy
existing databases into independent modules.

## Workout and device architecture

Phone owns the durable workout session. The watch is a synchronized controller,
not a second independent session. Commands must be idempotent and include
session identity and revision; reconnect reconciles state without duplicate sets.
Capture timestamps, repetitions, weight, duration, distance and heart rate
against the same session timeline. Save after each meaningful action.

Priority Xiaomi Smart Band 10, then Huawei Watch GT 4, with standard BLE
heart-rate sensors where supported. Share HR and Vela control are candidate
channels, not verified concurrent capabilities. Validate real hardware and
permissions before promising installation, background operation or offline
watch commands. A separate Vela companion uses a versioned protocol and
compact native-appropriate UI: preparation, execution, rest, quick editing,
cardio, pause/resume, completion. No automatic next set.

## Energy

One ledger owns active expenditure, resting expenditure, intake and daily
balance. Preserve vendor figures separately from model estimates; attach source,
interval, method and uncertainty. Reconcile overlapping exercise and vendor
activity before aggregating. Use suitable models for walking/running, cycling,
strength and rest; heart rate alone is not a calorie meter. Do not automatically
add all estimated exercise calories to a food target. Validate against real data
and expose the calculation policy.

## Donors and feasibility gates

References from the product brief: OpenNutriTracker, Skulpt, GymMane, OpenGym,
Mi Fitness, Huawei Health, OpenMemeBand, JoyoFit, Gadgetbridge, Xiaomi Vela SDK.
Names identify candidates, not an assertion of compatible licenses, stable APIs,
supported data, available media rights or verified hardware protocols. Audit
license/source/media terms before importing. Adapt the UX to the existing shared
design system instead of importing another app's theme.

## Delivery sequence

1. Isolate route registration and app shell (initial implementation in this
   change). Verify existing Food build/navigation and regression tests.
2. Extract dependency registration and domain ownership without database migration;
   separate global profile/preferences from Food setup and settings.
3. Audit donor licenses and exercise data; define exercise/session contracts.
4. Implement a working Fitness slice: exercise selection, session execution,
   persistent recovery, set editing and completed history.
5. Extend planning, activity journal and training progress; enable Fitness in the
   primary navigation and evolve Main into the shared daily dashboard.
6. In parallel, validate BLE HR and Vela transport against real hardware, then
   implement the companion and reconnection behavior.
7. Implement device activity sync and energy reconciliation; connect Food
   and Fitness through shared contracts.
8. Add available recovery/health signals and Huawei support; test performance,
   data integrity, accessibility, offline operation and profile switching.

Each stage must keep Food usable and avoid placeholder data or duplicate UI.
Current state: route isolation only. No Fitness implementation or verified
wearable integration is claimed.

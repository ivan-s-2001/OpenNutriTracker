import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:opennutritracker/core/presentation/main_screen.dart';
import 'package:opennutritracker/core/utils/navigation_options.dart';
import 'package:opennutritracker/generated/l10n.dart';
import 'package:opennutritracker/core/domain/entity/config_entity.dart';
import 'package:opennutritracker/core/domain/entity/app_theme_entity.dart';
import 'package:opennutritracker/core/domain/usecase/get_config_usecase.dart';
import 'package:opennutritracker/core/domain/usecase/import_workouts_usecase.dart';
import 'package:opennutritracker/core/utils/locator.dart';
import 'package:opennutritracker/core/utils/energy_unit_provider.dart';
import 'package:opennutritracker/features/home/presentation/bloc/home_bloc.dart';
import 'package:provider/provider.dart';
import '../../helpers/home_loaded_fixture.dart';

class _Config extends Fake implements GetConfigUsecase {
  @override
  Future<ConfigEntity> getConfig() async => const ConfigEntity(true, true, false, AppThemeEntity.system);
}

class _NoWorkouts extends Fake implements ImportWorkoutsUsecase {
  @override
  Future<int> importIfDue() async => 0;
}

void main() {
  testWidgets('dashboard owns shared measurements, activity and profile navigation', (tester) async {
    final bloc = TestHomeBloc(DateTime(2026, 12, 17), homeFixture());
    locator.registerSingleton<HomeBloc>(bloc);
    locator.registerSingleton<GetConfigUsecase>(_Config());
    locator.registerSingleton<ImportWorkoutsUsecase>(_NoWorkouts());
    addTearDown(() async { await bloc.close(); await locator.reset(); });
    await tester.pumpWidget(ChangeNotifierProvider(
      create: (_) => EnergyUnitProvider(),
      child: MaterialApp(
      locale: const Locale('en'),
      localizationsDelegates: const [S.delegate],
      supportedLocales: S.supportedLocales,
      initialRoute: NavigationOptions.mainRoute,
      routes: {
        NavigationOptions.mainRoute: (_) => const MainScreen(),
        NavigationOptions.homeActivityRoute: (_) => const Scaffold(body: Text('Activity journal')),
        NavigationOptions.weightHistoryRoute: (_) => const Scaffold(body: Text('Weight history')),
        NavigationOptions.profileRoute: (_) => const Scaffold(body: Text('Profile')),
        NavigationOptions.foodRoute: (_) => Scaffold(
          appBar: AppBar(title: const Text('Food module')),
        ),
      },
    )));
    await tester.pumpAndSettle();
    expect(find.bySemanticsIdentifier('module-food'), findsOneWidget);
    expect(find.bySemanticsIdentifier('fab-add-item'), findsNothing);
    expect(find.bySemanticsIdentifier('home-date-picker'), findsNothing);
    expect(find.bySemanticsIdentifier('nav-you'), findsOneWidget);
    expect(find.bySemanticsIdentifier('home-weight-summary'), findsOneWidget);
    expect(find.bySemanticsIdentifier('home-activity-summary'), findsOneWidget);
    await tester.tap(find.bySemanticsIdentifier('module-food'));
    await tester.pumpAndSettle();
    expect(find.text('Food module'), findsOneWidget);
    expect(find.bySemanticsIdentifier('module-food'), findsNothing);
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.bySemanticsIdentifier('module-food'), findsOneWidget);
  });
}

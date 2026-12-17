import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:opennutritracker/core/domain/entity/body_weight_unit_entity.dart';
import 'package:opennutritracker/core/domain/entity/intake_entity.dart';
import 'package:opennutritracker/core/domain/entity/user_activity_entity.dart';
import 'package:opennutritracker/core/domain/entity/user_gender_entity.dart';
import 'package:opennutritracker/features/home/presentation/bloc/home_bloc.dart';

HomeLoadedState homeFixture({
  List<IntakeEntity> breakfast = const [],
  List<UserActivityEntity> activities = const [],
}) => HomeLoadedState(
  showDisclaimerDialog: false,
  totalKcalDaily: 2000,
  totalKcalLeft: 2000 - breakfast.fold<double>(0, (sum, i) => sum + i.totalKcal),
  totalKcalSupplied: breakfast.fold<double>(0, (sum, i) => sum + i.totalKcal),
  totalKcalBurned: activities.fold<double>(0, (sum, a) => sum + a.burnedKcal),
  totalCarbsIntake: breakfast.fold<double>(0, (sum, i) => sum + i.totalCarbsGram),
  totalFatsIntake: breakfast.fold<double>(0, (sum, i) => sum + i.totalFatsGram),
  totalProteinsIntake: breakfast.fold<double>(0, (sum, i) => sum + i.totalProteinsGram),
  totalCarbsGoal: 250,
  totalFatsGoal: 70,
  totalProteinsGoal: 100,
  userActivityList: activities,
  breakfastIntakeList: breakfast,
  lunchIntakeList: const [],
  dinnerIntakeList: const [],
  snackIntakeList: const [],
  usesImperialUnits: false,
  bodyWeightUnit: BodyWeightUnit.kg,
  userWeightKg: 80,
  breakfastKcalTarget: 600,
  lunchKcalTarget: 800,
  dinnerKcalTarget: 400,
  snackKcalTarget: 200,
  breakfastSharePct: 30,
  lunchSharePct: 40,
  dinnerSharePct: 20,
  snackSharePct: 10,
  userGender: UserGenderEntity.male,
  userCaloriesProfile: null,
  waterMlToday: 0,
  waterGoalMl: 2000,
  waterIntakes: const [],
);

class TestHomeBloc extends Fake implements HomeBloc {
  @override
  DateTime currentDay;
  HomeLoadedState _state;
  final _changes = StreamController<HomeState>.broadcast();

  TestHomeBloc(this.currentDay, this._state);

  @override
  HomeState get state => _state;
  @override
  Stream<HomeState> get stream => _changes.stream;
  @override
  bool get isClosed => _changes.isClosed;
  @override
  void add(HomeEvent event) {}
  @override
  Future<void> close() async { await _changes.close(); }

  void showDay(DateTime day, HomeLoadedState state) {
    currentDay = day;
    _state = state;
    _changes.add(state);
  }
}

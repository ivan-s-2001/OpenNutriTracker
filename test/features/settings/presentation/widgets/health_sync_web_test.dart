import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:opennutritracker/features/settings/presentation/widgets/health_sync_screen.dart';
import 'package:opennutritracker/generated/l10n.dart';

void main() {
  testWidgets('browser health route is safe without native services',
      (tester) async {
    expect(healthPlatformName, 'Health sync');
    expect(healthStoreReadsBodyFat, isFalse);
    await tester.pumpWidget(MaterialApp(
      locale: const Locale('en'),
      localizationsDelegates: const [S.delegate],
      supportedLocales: S.supportedLocales,
      home: const HealthSyncScreen(),
    ));
    await tester.pumpAndSettle();
    final s = S.of(tester.element(find.byType(HealthSyncScreen)));
    expect(find.text(s.healthSyncUnavailableLabel), findsOneWidget);
    expect(find.byType(SwitchListTile), findsNothing);
    expect(tester.takeException(), isNull);
  }, skip: !kIsWeb);
}

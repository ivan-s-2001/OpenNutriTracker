import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:opennutritracker/core/presentation/main_screen.dart';
import 'package:opennutritracker/core/utils/navigation_options.dart';
import 'package:opennutritracker/generated/l10n.dart';

void main() {
  testWidgets('dashboard opens only the Food module and supports returning', (tester) async {
    await tester.pumpWidget(MaterialApp(
      locale: const Locale('en'),
      localizationsDelegates: const [S.delegate],
      supportedLocales: S.supportedLocales,
      initialRoute: NavigationOptions.mainRoute,
      routes: {
        NavigationOptions.mainRoute: (_) => const MainScreen(),
        NavigationOptions.foodRoute: (_) => Scaffold(
          appBar: AppBar(title: const Text('Food module')),
        ),
      },
    ));
    await tester.pumpAndSettle();
    expect(find.bySemanticsIdentifier('module-food'), findsOneWidget);
    expect(find.bySemanticsIdentifier('fab-add-item'), findsNothing);
    expect(find.bySemanticsIdentifier('home-date-picker'), findsNothing);
    await tester.tap(find.bySemanticsIdentifier('module-food'));
    await tester.pumpAndSettle();
    expect(find.text('Food module'), findsOneWidget);
    expect(find.bySemanticsIdentifier('module-food'), findsNothing);
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.bySemanticsIdentifier('module-food'), findsOneWidget);
  });
}

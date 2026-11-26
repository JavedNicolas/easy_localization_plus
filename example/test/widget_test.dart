import 'package:easy_localization_plus/easy_localization_plus.dart';
import 'package:example/main.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('shows the English texts and counts the clicks', (tester) async {
    await tester.runAsync(() async {
      await EasyLocalization.ensureInitialized();
      await tester.pumpWidget(EasyLocalization(
        supportedLocales: const [
          Locale('en', 'US'),
          Locale('ar', 'DZ'),
          Locale('de', 'DE'),
          Locale('ru', 'RU'),
        ],
        path: 'resources/langs',
        startLocale: const Locale('en', 'US'),
        child: MyApp(),
      ));
    });
    // Waits for the translation files to load from the assets.
    for (var i = 0; i < 100 && find.text('Hello').evaluate().isEmpty; i++) {
      await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 50)));
      await tester.pump();
    }
    await tester.pumpAndSettle();

    expect(find.text('Hello'), findsOneWidget);
    expect(find.text("You didn't click yet!"), findsOneWidget);

    await tester.tap(find.text('+1'));
    await tester.pumpAndSettle();

    expect(find.text('You clicked 1 time(s)!'), findsOneWidget);
  });
}

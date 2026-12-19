import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:postpartumrecovery/app.dart';
import 'package:postpartumrecovery/core/state/app_state.dart';

/// The app has to open in Arabic without throwing.
///
/// This is the kit: every app in the family was copied from here, and the
/// delegate list paired the material delegate with the English-only
/// DefaultWidgetsLocalizations. The framework then raised "this application's
/// locale, ar, is not supported by all of its localization delegates" on every
/// Arabic boot, and the app rendered anyway - so every capture harness produced
/// its frames with the exception logged and swallowed. Reading the delegate
/// list does not catch it. Booting the app and reading the exception does.
void main() {
  testWidgets('boots in Arabic without throwing', (tester) async {
    SharedPreferences.setMockInitialValues({
      'onboarded': true,
      'locale': 'ar',
      'flags': '{}',
      'steps': <String>[],
    });
    final state = AppState();
    await state.load();

    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(AppRoot(state: state));
    await tester.pump(const Duration(milliseconds: 400));

    final error = tester.takeException();
    expect(error, isNull, reason: 'the Arabic boot threw: $error');
  });

  testWidgets('the Arabic locale is declared and resolves', (tester) async {
    SharedPreferences.setMockInitialValues({
      'onboarded': true,
      'locale': 'ar',
      'flags': '{}',
      'steps': <String>[],
    });
    final state = AppState();
    await state.load();

    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(AppRoot(state: state));
    await tester.pump(const Duration(milliseconds: 400));
    tester.takeException();

    final app = tester.widget<MaterialApp>(find.byType(MaterialApp));
    expect(app.supportedLocales.map((locale) => locale.languageCode),
        contains('ar'));
    expect(app.locale?.languageCode, 'ar');
    final context = tester.element(find.byType(Scaffold));
    expect(Localizations.localeOf(context).languageCode, 'ar');
    expect(MaterialLocalizations.of(context).okButtonLabel, 'حسنًا');
  });

  testWidgets('the programme does not print the week twice', (tester) async {
    SharedPreferences.setMockInitialValues({
      'onboarded': true,
      'locale': 'en',
      'flags': '{}',
      'steps': <String>[],
    });
    final state = AppState();
    await state.load();

    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(AppRoot(state: state));
    await tester.pump(const Duration(milliseconds: 400));
    tester.takeException();

    for (final text
        in tester.widgetList<Text>(find.byType(Text)).map((widget) => widget.data ?? '')) {
      final weeks = RegExp(r'\bWeek\b').allMatches(text).length;
      expect(weeks, lessThan(2), reason: 'the week is printed twice: $text');
    }
  });
}

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:postpartumrecovery/core/state/app_state.dart';
import 'package:postpartumrecovery/core/widgets/record_table.dart';
import 'package:postpartumrecovery/features/report/report_page.dart';

/// The report is a table, and an empty one explains itself.
void main() {
  Future<AppState> seeded(String lang) async {
    SharedPreferences.setMockInitialValues({
      'onboarded': true,
      'locale': lang,
      'flags': '{}',
      'steps': <String>[],
      'entries':
          '[{"date":"2026-12-19T09:00:00.000","values":{"bleeding":"light","pain":3,"mood":7,"sleep":6,"pelvic":3},"note":"Walked to the shop"},'
              '{"date":"2026-12-12T09:00:00.000","values":{"bleeding":"none","pain":5,"mood":6,"sleep":5,"pelvic":2},"note":""}]',
    });
    final state = AppState();
    await state.load();
    return state;
  }

  Future<void> show(WidgetTester tester, Widget page, String lang) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(
      locale: Locale(lang),
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      supportedLocales: const [Locale('en'), Locale('ar')],
      home: page,
    ));
    await tester.pump(const Duration(milliseconds: 200));
  }

  testWidgets('the report is a table, not a wall of text', (tester) async {
    final state = await seeded('en');
    await show(tester, ReportPage(state: state), 'en');
    final table = find.byType(RecordTable);
    expect(table, findsOneWidget);
    expect(find.descendant(of: table, matching: find.text('19 Dec')),
        findsOneWidget);
    expect(find.descendant(of: table, matching: find.text('Light')),
        findsOneWidget);
    expect(find.textContaining(' | '), findsNothing,
        reason: 'the report still joins a row with pipes');
    expect(find.text('2 entries · 12 Dec to 19 Dec'), findsOneWidget);
    // The sentence names the columns that are scales, so it cannot be read as
    // covering a column of minutes or degrees.
    expect(find.textContaining('Pain, Mood and Sleep: 0 to 10'), findsOneWidget);
  });

  testWidgets('an empty report explains itself and offers nothing to share',
      (tester) async {
    SharedPreferences.setMockInitialValues({
      'onboarded': true,
      'locale': 'ar',
      'flags': '{}',
      'steps': <String>[],
    });
    final state = AppState();
    await state.load();
    await show(tester, ReportPage(state: state), 'ar');
    expect(find.textContaining('لا تسجيلات بعد'), findsOneWidget);
    expect(find.byType(FilledButton), findsNothing);
  });

  testWidgets('the Arabic header counts by the Arabic rule', (tester) async {
    SharedPreferences.setMockInitialValues({
      'onboarded': true,
      'locale': 'ar',
      'flags': '{}',
      'steps': <String>[],
      'entries':
          '[{"date":"2026-12-19T09:00:00.000","values":{"bleeding":"light","pain":3,"mood":7,"sleep":6,"pelvic":3},"note":""},'
              '{"date":"2026-12-12T09:00:00.000","values":{"bleeding":"none","pain":5,"mood":6,"sleep":5,"pelvic":2},"note":""}]',
    });
    final state = AppState();
    await state.load();
    await show(tester, ReportPage(state: state), 'ar');
    // Two takes the dual, not the plural: "2 تسجيلات" is what a translation
    // tool writes.
    expect(find.textContaining('تسجيلان'), findsOneWidget);
    expect(find.textContaining('2 تسجيلات'), findsNothing);
  });

  testWidgets('an average carries its count when the column is short',
      (tester) async {
    SharedPreferences.setMockInitialValues({
      'onboarded': true,
      'locale': 'en',
      'flags': '{}',
      'steps': <String>[],
      // The second day has no sleep score, so the sleep mean is over one row.
      'entries':
          '[{"date":"2026-12-19T09:00:00.000","values":{"bleeding":"light","pain":3,"mood":7,"sleep":6,"pelvic":3},"note":""},'
              '{"date":"2026-12-12T09:00:00.000","values":{"bleeding":"none","pain":5,"mood":6,"pelvic":2},"note":""}]',
    });
    final state = AppState();
    await state.load();
    await show(tester, ReportPage(state: state), 'en');
    // A mean over one row must not sit silently beside a mean over two.
    expect(find.textContaining('6 (1)'), findsOneWidget);
    expect(find.textContaining('(2)'), findsNothing,
        reason: 'a full column should stay clean');
  });
}

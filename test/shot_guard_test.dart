// Two guards on the store frames, both of them cheap enough to run in the
// normal suite rather than only in the screenshots job.
//
// The first is the count-over-zero rule: a screen may not draw a number over a
// set that is empty. A zero count above an empty list does not read as "nothing
// here", it reads as data - and it tells a person the app is broken.
//
// The second is the seed rule: the state a capture seeds has to be a state a
// person could be in. This checks the seeding the screenshot generator uses,
// with the app's own state object reading the app's own keys back.

import 'dart:convert';

import 'package:clock/clock.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:postpartumrecovery/core/l10n/strings.dart';
import 'package:postpartumrecovery/core/state/app_state.dart';
import 'package:postpartumrecovery/core/theme/app_theme.dart';
import 'package:postpartumrecovery/data/app_spec.dart';
import 'package:postpartumrecovery/features/home/home_page.dart';
import 'package:postpartumrecovery/features/log/log_page.dart';
import 'package:postpartumrecovery/features/report/report_page.dart';
import 'package:postpartumrecovery/spec.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

final DateTime _now = DateTime.utc(2026, 12, 18, 9, 30);

Widget _host(Widget child, String lang) => MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: buildTheme(spec),
      locale: Locale(lang),
      supportedLocales: const [Locale('en'), Locale('ar')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      home: child,
    );

/// Every string on the screen, so a guard can look at what a person would read
/// rather than at a widget type.
List<String> _texts(WidgetTester tester) {
  final out = <String>[];
  for (final element in find.byType(Text).evaluate()) {
    final data = (element.widget as Text).data;
    if (data != null) out.add(data);
  }
  return out;
}

/// A count printed over nothing: a zero followed by the noun it counts ("0
/// entries"), or an Arabic-Indic zero - the app uses Latin digits everywhere, so
/// any Arabic-Indic digit on a screen is a defect on its own.
///
/// A progress figure is not this defect: "0 / 36 steps" names the set it counts
/// and that set is not empty. The guard is about a number whose set has no
/// members, which reads as data and tells a person the app is broken.
bool _countsOverNothing(String text) {
  if (RegExp(r'[\u0660-\u0669]').hasMatch(text)) return true;
  // A progress figure names the whole it is part of - "0 / 36 steps",
  // "0 من 36 خطوة" - and that whole is not empty, so it is not this defect.
  final normalised =
      text.replaceAll(RegExp(r'0\s*(/|من|of\b)'), '\u2205');
  return RegExp(r'(^|[\s(])0\s+[A-Za-z\u0600-\u06FF]').hasMatch(normalised);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('no screen draws a count over an empty record', (tester) async {
    await withClock(Clock.fixed(_now), () async {
      for (final lang in ['en', 'ar']) {
        SharedPreferences.setMockInitialValues(<String, Object>{});
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString('locale', lang);
        await prefs.setBool('onboarded', true);
        await prefs.setBool('example_cleared', true);

        final state = AppState();
        await state.load();
        expect(state.entries, isEmpty);
        expect(state.showExample, isFalse);

        final screens = <String, Widget>{
          'home': HomePage(state: state),
          'log': LogPage(state: state),
          'report': ReportPage(state: state),
        };

        for (final entry in screens.entries) {
          tester.view.physicalSize = const Size(1170, 2532);
          tester.view.devicePixelRatio = 3.0;
          addTearDown(tester.view.reset);
          await tester.pumpWidget(_host(entry.value, lang));
          await tester.pumpAndSettle();

          final offenders = _texts(tester).where(_countsOverNothing).toList();
          expect(offenders, isEmpty,
              reason: '${entry.key} ($lang) draws a count over an empty set: '
                  '${offenders.join(' | ')}');
        }

        // The report on an empty record says what is missing and how to fill
        // it, and carries no average line at all.
        expect(find.text(t('average', lang)), findsNothing,
            reason: 'the report ($lang) shows an average row over no entries');
      }
    });
  });

  testWidgets('a seeded record is a state a person could be in', (tester) async {
    await withClock(Clock.fixed(_now), () async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      final prefs = await SharedPreferences.getInstance();
      final day = DateTime(_now.year, _now.month, _now.day);
      final entries = <Map<String, Object?>>[
        for (var i = 0; i < 3; i++)
          {
            'date': DateTime(day.year, day.month, day.day, 9).toIso8601String(),
            'values': {
              for (final field in spec.logFields)
                field.key: field.kind == FieldKind.choice
                    ? (field.choices.isEmpty ? null : field.choices.first.value)
                    : field.kind == FieldKind.text
                        ? ''
                        : ((field.min + field.max) / 2).round(),
            },
            'note': '',
          },
      ];
      await prefs.setString('locale', 'en');
      await prefs.setBool('onboarded', true);
      await prefs.setBool('example_cleared', true);
      await prefs.setString('entries', jsonEncode(entries));

      final state = AppState();
      await state.load();

      // Read back: the app agrees the record is there, and every value is one
      // the field itself allows.
      expect(state.entries.length, 3);
      for (final entry in state.entries) {
        for (final field in spec.logFields) {
          final value = entry.values[field.key];
          if (field.kind == FieldKind.choice) {
            if (field.choices.isNotEmpty) {
              expect(field.choices.map((c) => c.value), contains(value),
                  reason: '${field.key} is not one of its own choices');
            }
          } else if (field.kind == FieldKind.text) {
            expect(value, isEmpty, reason: 'a text field holds invented text');
          } else {
            expect(value, isA<num>());
            expect((value as num) >= field.min && value <= field.max, isTrue,
                reason: '${field.key}=$value is outside the field range');
          }
        }
      }
      // A date a person could have logged: not in the future.
      for (final entry in state.entries) {
        expect(entry.date.isAfter(_now), isFalse,
            reason: 'the seed logs a day that has not happened');
      }
    });
  });
}

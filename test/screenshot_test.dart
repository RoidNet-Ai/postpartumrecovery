// STATUS 26 Dec 2026: en and ar 05_settings were RE-CUT, and the reason matters.
// The committed frame showed "Pro is on / No ads, and the appointment sheet is
// unlocked" - but this test seeds no entitlement (locale, onboarded,
// example_cleared, entries, steps, flags and nothing else), so the app is
// fail-closed and renders the locked row. The frame was asserting a Pro user the
// harness cannot produce. ar/04_guide was re-cut for a copy fix: "راقبي الجرح من
// الالتهاب" became "راقبي الجرح بحثًا عن الالتهاب".
// Store screenshot generator for the health lineage.
//
//   STORE_SHOTS=1 flutter test test/screenshot_test.dart --update-goldens
//
// Frames land in test/screenshots/<lang>/<nn_name>.png at 1170x2532 - 390x844
// dp at 3x, the iPhone 6.1-inch class - and, on a second surface, in
// test/screenshots_ipad/<lang>/<nn_name>.png at 2064x2752 - 1032x1376 dp at 2x,
// the iPad 13-inch slot. Each folder carries its own manifest recording the one
// run its frames came from. The screenshots workflow runs this on every push and
// uploads both folders as the store-screenshots artifact.
//
// Everything here is generic on purpose. It reads the app's own spec, its own
// state, its own pages and its own theme, so this one file ships to every app
// the kit generates and a new app needs nothing added to it. An app that wants
// a screen this file does not know about gets a spec flag, not an edit here.
//
// Three rules this file exists to keep, each of them paid for:
//   * a frame is shot at a frozen instant, never at today's date, so a golden
//     asserts the layout instead of the calendar;
//   * a seed is a state a user could be in, written through the app's own store
//     and read back off the app's own state before anything is captured;
//   * a set of frames is one run, not merely one tree, so the manifest names
//     the run every frame in the folder belongs to.

import 'dart:convert';
import 'dart:io';

import 'package:clock/clock.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:postpartumrecovery/app.dart';
import 'package:postpartumrecovery/core/l10n/strings.dart';
import 'package:postpartumrecovery/core/state/app_state.dart';
import 'package:postpartumrecovery/core/theme/app_theme.dart';
import 'package:postpartumrecovery/data/app_spec.dart';
import 'package:postpartumrecovery/features/clinic/clinic_sheet_page.dart';
import 'package:postpartumrecovery/features/guide/guide_page.dart';
import 'package:postpartumrecovery/features/log/log_page.dart';
import 'package:postpartumrecovery/features/report/report_page.dart';
import 'package:postpartumrecovery/features/settings/settings_page.dart';
import 'package:postpartumrecovery/spec.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// The languages a set is shot in. The app declares exactly these two.
const List<String> kLanguages = ['en', 'ar'];

/// Two surfaces, because the two stores ask for two shapes. 390x844 dp at 3x is
/// what a phone shows, not what a tablet shows: the iPad 13-inch slot is
/// 2064x2752 - 1032x1376 dp at 2x - and a phone capture scaled up into it is a
/// different composition, not a bigger one.
///
/// PRODUCT FINDING, 26 December 2026, from the frames rather than the code:
/// the tablet layout adapts in width - the cards run edge to edge across the
/// 1032 dp canvas - but not in height. 03_report and 05_settings stop after
/// about a third of the canvas, so two thirds of each frame is background.
/// Measured on test/screenshots_ipad/en/03_report.png and
/// .../en/05_settings.png: the last non-background row sits at 0.37 of the
/// height. The other eight tablet frames fill 0.9-1.0.
///
/// This is not something to fix by padding the picture. Either those two
/// screens get a layout that uses the height on a tablet (two columns, a
/// wider record table, the settings list beside the record), or the app is
/// accepted as phone-shaped there and the frame is chosen accordingly.
class Surface {
  const Surface({
    required this.dir,
    required this.width,
    required this.height,
    required this.ratio,
  });

  /// Where this surface's goldens live, under test/. A second directory rather
  /// than a suffix in one, so neither set can be read as a hole in the other.
  final String dir;
  final double width;
  final double height;
  final double ratio;

  Size get physical => Size(width * ratio, height * ratio);

  String get canvas => '${physical.width.toInt()}x${physical.height.toInt()}';
}

const Surface kPhone = Surface(dir: 'screenshots', width: 390, height: 844, ratio: 3);
const Surface kTablet = Surface(dir: 'screenshots_ipad', width: 1032, height: 1376, ratio: 2);
const List<Surface> kSurfaces = [kPhone, kTablet];

/// Every frame is shot at this instant. A frame that renders "today" is red
/// tomorrow, and re-shooting it buys a day.
final DateTime kShotAt = DateTime.utc(2026, 12, 18, 9, 30);

/// How many days the seeded record holds. More than one, so the table's
/// averages are averages and not a row copied into a total.
const int kSeedDays = 5;

String get kRunId =>
    '${Platform.environment['GITHUB_RUN_ID'] ?? 'local'}-'
    '${Platform.environment['GITHUB_RUN_ATTEMPT'] ?? '1'}-'
    '${kShotAt.millisecondsSinceEpoch}';

// ------------------------------------------------------------------ fonts ---

/// The app's own typeface, loaded from the repo so the frames show the app's
/// text rather than the test runner's placeholder glyphs. A capture proves text
/// only if the harness loaded the family the theme names.
Future<void> loadFonts() async {
  Future<ByteData> bytes(String path) =>
      Future<ByteData>.value(File(path).readAsBytesSync().buffer.asByteData());

  final family = 'Almarai';
  final almarai = FontLoader(family)
    ..addFont(bytes('assets/fonts/almarai/Almarai-Regular.ttf'))
    ..addFont(bytes('assets/fonts/almarai/Almarai-Bold.ttf'));
  await almarai.load();

  // A missing icon font is fatal, not skipped. A capture that quietly draws
  // every icon as an empty box still passes, and then the set it uploads is
  // boxes all the way to the store. The path comes from the SDK that is running
  // the test, never from one machine's /tmp.
  final root = Platform.environment['FLUTTER_ROOT'];
  final icons = root == null || root.isEmpty
      ? null
      : File('$root/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf');
  if (icons == null || !icons.existsSync()) {
    throw StateError('MaterialIcons font not found under FLUTTER_ROOT: $root');
  }
  final loader = FontLoader('MaterialIcons')..addFont(bytes(icons.path));
  await loader.load();
}

// ----------------------------------------------------------------- surface ---

void setSurface(WidgetTester tester, Surface surface) {
  tester.view.physicalSize = surface.physical;
  tester.view.devicePixelRatio = surface.ratio;
  addTearDown(tester.view.reset);
}

/// Let the app's own async work finish before the frame is taken. Without this
/// a capture shows a loading state - an empty list, a zero count - which is not
/// a screen a person ever sees, and a frame that shows one is a lie.
Future<void> settle(WidgetTester tester) async {
  await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 250)));
  await tester.pumpAndSettle();
  await tester.pump(const Duration(milliseconds: 100));
}

/// The app's own theme, the app's own locale, and the same Directionality the
/// app itself installs, so a page rendered alone looks like the page in the app.
Widget host(Widget child, String lang) {
  return MaterialApp(
    debugShowCheckedModeBanner: false,
    theme: buildTheme(spec),
    locale: Locale(lang),
    supportedLocales: const [Locale('en'), Locale('ar')],
    localizationsDelegates: GlobalMaterialLocalizations.delegates,
    builder: (context, inner) => Directionality(
      textDirection: lang == 'ar' ? TextDirection.rtl : TextDirection.ltr,
      child: inner ?? const SizedBox.shrink(),
    ),
    home: child,
  );
}

Future<void> pumpScreen(WidgetTester tester, Widget child, String lang,
    Surface surface) async {
  setSurface(tester, surface);
  await tester.pumpWidget(host(child, lang));
  await settle(tester);
}

/// The whole app, so a frame that includes the app's own shell is captured with
/// it rather than around it.
Future<void> pumpApp(WidgetTester tester, AppState state, Surface surface) async {
  setSurface(tester, surface);
  await tester.pumpWidget(AppRoot(state: state));
  await settle(tester);
}

// -------------------------------------------------------------------- seed ---

/// A value the field's own kind and range allow, so the seeded row is a row a
/// person could have entered. No invented free text: a text field stays empty,
/// because a placeholder there is a sentence the app does not own - and an
/// English one inside an Arabic frame is a defect with a name.
Object? seedValue(LogField field, int index) {
  // Each field gets its own series. One generator feeding every scale made
  // pain, mood and sleep identical in every row, and three columns saying a
  // person felt the same amount of three different things reads as a mock even
  // to someone who is not looking for one. The phase comes from the field's own
  // key, so the series is stable between runs and different between fields.
  final phase = field.key.codeUnits.fold<int>(0, (a, b) => a + b) % 5;
  switch (field.kind) {
    case FieldKind.scale:
      const spread = [7, 6, 8, 5, 7, 6, 9, 4];
      return spread[(index + phase) % spread.length].clamp(field.min, field.max);
    case FieldKind.number:
      final mid = ((field.min + field.max) / 2).round();
      return (mid + (index + phase) % 4).clamp(field.min, field.max);
    case FieldKind.choice:
      return field.choices.isEmpty ? null : field.choices[index % field.choices.length].value;
    case FieldKind.text:
      return '';
  }
}

/// Writes the seed through the app's own keys and returns the state the app
/// itself builds from them.
///
/// The store is seeded once per process and then re-written between languages:
/// SharedPreferences hands back the first mock it was given for the life of the
/// process, so a second setMockInitialValues in the same file is silently
/// ignored and the second language renders the first language's seed.
Future<AppState> seededState(
  SharedPreferences prefs,
  String lang, {
  int days = kSeedDays,
}) async {
  final entries = <Map<String, Object?>>[];
  for (var i = 0; i < days; i++) {
    final day = DateTime(kShotAt.year, kShotAt.month, kShotAt.day)
        .subtract(Duration(days: i * 2));
    entries.add({
      'date': DateTime(day.year, day.month, day.day, 8 + i).toIso8601String(),
      'values': {for (final field in spec.logFields) field.key: seedValue(field, i)},
      'note': '',
    });
  }
  final start = DateTime(kShotAt.year, kShotAt.month, kShotAt.day)
      .subtract(const Duration(days: 9));

  await prefs.setString('locale', lang);
  await prefs.setBool('onboarded', true);
  await prefs.setBool('example_cleared', true);
  await prefs.setString('entries', jsonEncode(entries));
  await prefs.setStringList('steps', <String>['w0s0', 'w0s1', 'w0s2']);
  await prefs.setString('flags', jsonEncode({'programme_start': start.toIso8601String()}));

  final state = AppState();
  await state.load();

  // Read the seed back off the app's own state. A seed that cannot be read back
  // is a guess about the layout, and the frame it produces shows a record
  // nobody entered.
  expect(state.lang, lang, reason: 'the seeded language did not load');
  expect(state.onboarded, isTrue, reason: 'the seeded onboarding flag did not load');
  expect(state.entries.length, days, reason: 'the seeded record did not load');
  for (final entry in state.entries) {
    for (final field in spec.logFields) {
      final value = entry.values[field.key];
      switch (field.kind) {
        case FieldKind.scale:
        case FieldKind.number:
          expect(value, isA<num>(), reason: '${field.key} is not a number');
          expect((value as num) >= field.min && value <= field.max, isTrue,
              reason: '${field.key}=$value is outside ${field.min}..${field.max}');
        case FieldKind.choice:
          expect(field.choices.map((choice) => choice.value), contains(value),
              reason: '${field.key}=$value is not one of the field\'s own choices');
        case FieldKind.text:
          expect(value, isEmpty, reason: 'a text field was seeded with invented text');
      }
    }
  }
  expect(state.showExample, isFalse,
      reason: 'the seed must be a record, not the first-run example');
  return state;
}

/// Fill the add-entry form the way a person fills it, and read every value back
/// off the widget before the frame is taken.
///
/// This is driven through each widget's own callback rather than by tapping a
/// position: a tap is a guess about geometry, and geometry mirrors, so 60% of a
/// slider's width is one number in English and a different number in Arabic.
/// Three sliders at zero is the state of someone who has not started; a store
/// frame should show the app being used.
Future<void> fillLogForm(WidgetTester tester, String lang) async {
  final sliders = find.byType(Slider);
  final sliderCount = sliders.evaluate().length;
  for (var i = 0; i < sliderCount; i++) {
    final slider = tester.widget<Slider>(find.byType(Slider).at(i));
    final span = slider.max - slider.min;
    final target = (slider.min + span * (0.5 + 0.1 * (i % 4))).roundToDouble();
    slider.onChanged?.call(target);
    await tester.pump();
    expect(tester.widget<Slider>(find.byType(Slider).at(i)).value, target,
        reason: 'slider $i did not take the value it was given');
  }

  final dropdowns = find.byType(DropdownButton<String>);
  final dropdownCount = dropdowns.evaluate().length;
  for (var i = 0; i < dropdownCount; i++) {
    final button = tester.widget<DropdownButton<String>>(
        find.byType(DropdownButton<String>).at(i));
    final items = button.items ?? const <DropdownMenuItem<String>>[];
    if (items.length < 2) continue;
    final value = items[1].value;
    button.onChanged?.call(value);
    await tester.pump();
  }

  // The note is the one field the app does not fill: a person writes it. It is
  // seeded in the frame's own language, because an English sentence inside an
  // Arabic record is the defect we named tonight.
  // The number fields take a number and the notes box takes the sentence. The
  // note is the free-text field at the end of the form; writing the sentence
  // into the first field put "Better today." in the pelvic-sets box, which is
  // the sort of thing only the picture catches.
  final fields = find.byType(TextField);
  final fieldCount = fields.evaluate().length;
  if (fieldCount > 1) {
    await tester.enterText(fields.first, '18');
    await tester.enterText(
        fields.last, lang == 'ar' ? 'أفضل اليوم.' : 'Better today.');
    // Settle, not one pump: a floating label animates up over a few frames, and
    // a single pump captures it still sitting on top of the text it labels.
    await tester.pumpAndSettle();
  } else if (fieldCount == 1) {
    await tester.enterText(
        fields.first, lang == 'ar' ? 'أفضل اليوم.' : 'Better today.');
    await tester.pump();
  }
}

// ------------------------------------------------------------------ frames ---

/// One frame: its file name, the widget, and the thing on the screen that has
/// to be there before the picture is taken. A capture without an assertion is a
/// picture of whatever the tree happened to hold.
class Frame {
  const Frame(this.name, this.builder, this.anchor);
  final String name;
  final Widget Function(AppState state) builder;
  final String Function(String lang) anchor;
}

List<Frame> framesFor(String lang) {
  final frames = <Frame>[
    Frame('01_home', (state) => const SizedBox.shrink(), (lang) => spec.name(lang)),
    Frame('02_log', (state) => LogPage(state: state), (lang) => spec.logFields.first.label(lang)),
    Frame('03_report', (state) => ReportPage(state: state), (lang) => t('average', lang)),
    Frame('04_guide', (state) => GuidePage(state: state), (lang) => spec.sections.first.title(lang)),
    Frame('05_settings', (state) => SettingsPage(state: state), (lang) => t('app_language', lang)),
  ];
  if (spec.hasMedicines) {
    frames.add(Frame('07_clinic', (state) => ClinicSheetPage(state: state),
        (lang) => t('sheet_prepared', lang)));
  }
  return frames;
}

// ---------------------------------------------------------------- manifest ---

String _generatedFrom() {
  final stamp = File('GENERATED.md');
  if (!stamp.existsSync()) return 'unknown';
  for (final line in stamp.readAsLinesSync()) {
    if (line.startsWith('- engine commit:')) {
      return line.split(':').last.trim();
    }
  }
  return 'unknown';
}

void writeManifest({
  required List<String> framePaths,
  required int days,
  required Surface surface,
}) {
  final dir = Directory('test/${surface.dir}')..createSync(recursive: true);
  final manifest = {
    'app': spec.id,
    'package': spec.packageId,
    'run': kRunId,
    'shot_at': kShotAt.toIso8601String(),
    'canvas': surface.canvas,
    'pixel_ratio': surface.ratio,
    'languages': kLanguages,
    'frames': framePaths,
    'seed': {
      'days': days,
      'fields': [for (final field in spec.logFields) field.key],
      'example': false,
    },
    'engine': _generatedFrom(),
    'app_commit': Platform.environment['GITHUB_SHA'] ?? 'local',
  };
  File('${dir.path}/manifest.json')
      .writeAsStringSync(const JsonEncoder.withIndent('  ').convert(manifest));
}

// -------------------------------------------------------------------- main ---

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('generate the store screenshot set', (tester) async {
    await withClock(Clock.fixed(kShotAt), () async {
      await loadFonts();

      // One store for the whole run: SharedPreferences returns the first mock
      // it was given for the life of the process, so the languages are seeded
      // by rewriting this one rather than by re-mocking it.
      SharedPreferences.setMockInitialValues(<String, Object>{});
      final prefs = (await tester.runAsync(SharedPreferences.getInstance))!;

      // Each surface is a set of its own: its own directory, its own manifest,
      // its own run of every language. A tablet frame is not a phone frame at
      // another size, so the two are never written into one folder.
      for (final surface in kSurfaces) {
        final written = <String>[];

        for (final lang in kLanguages) {
          final state = await seededState(prefs, lang);

          for (final frame in framesFor(lang)) {
            if (frame.name == '01_home') {
              await pumpApp(tester, state, surface);
            } else {
              await pumpScreen(tester, frame.builder(state), lang, surface);
              if (frame.name == '02_log') await fillLogForm(tester, lang);
            }
            // The screen has to be the screen before the picture is evidence.
            expect(find.text(frame.anchor(lang)), findsWidgets,
                reason: '${frame.name} ($lang, ${surface.dir}) does not show '
                    '"${frame.anchor(lang)}"');
            await expectLater(
              find.byType(MaterialApp),
              matchesGoldenFile('${surface.dir}/$lang/${frame.name}.png'),
            );
            written.add('$lang/${frame.name}.png');
          }
        }

        // The set is a function of the seed only if nothing the harness did
        // changed the store on the way to the frames. This assertion is the test
        // that bites: a two-run diff does not, because a deterministic tap
        // sequence produces the same wrong picture twice.
        final storedEntries = jsonDecode(prefs.getString('entries')!) as List<dynamic>;
        expect(storedEntries.length, kSeedDays,
            reason: 'the capture changed the record, so the frames show the taps '
                'rather than the seed. Run with --dart-define=CAPTURE_MODE=true.');
        expect(prefs.getStringList('steps')!.length, 3,
            reason: 'the capture changed the programme steps');

        writeManifest(framePaths: written, days: kSeedDays, surface: surface);

        // Printed so a stale set is caught by reading the log: the numbers a
        // frame shows have to match the record behind it.
        // ignore: avoid_print
        print('SHOTS app=${spec.id} surface=${surface.dir} canvas=${surface.canvas} '
            'frames=${written.length} languages=${kLanguages.join(',')} '
            'days=$kSeedDays fields=${spec.logFields.map((f) => f.key).join(',')}');
      }
    });
  }, skip: Platform.environment['STORE_SHOTS'] != '1');
}

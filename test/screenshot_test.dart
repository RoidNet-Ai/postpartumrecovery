// Store screenshot generator for the health lineage.
//
//   flutter test test/screenshot_test.dart --update-goldens --dart-define=CAPTURE_MODE=true
//
// The flag is a compile-time define, not an environment variable: a harness
// gated on the environment while the job passes a define runs nothing and exits
// green, which is how a set can be a day old and the job still say it made one.
// STORE_SHOTS=1 in the environment is still accepted, because the jobs that
// predate this line pass it, and a flag nobody reads is not a flag.
//
// Frames land in test/screenshots/<lang>/<nn_name>.png at 1170x2532 - 390x844
// dp at 3x, the iPhone 6.1-inch class - and a manifest is written beside them
// recording the one run they came from. The screenshots workflow runs this on
// every push and uploads the folder as the store-screenshots artifact.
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
//     the run every frame in the folder belongs to;
//   * a frame is the app's startup, not a widget's default: the state it renders
//     comes from Startup.run(), the same path main() takes, and a capture taken
//     without it fails by name rather than being recorded. A harness that pumps
//     a screen beside the startup path photographs whatever the defaults are - a
//     paywall, an onboarding overlay, an empty list - and that picture passes and
//     matches itself forever.

import 'dart:convert';
import 'dart:io';

import 'package:clock/clock.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:postpartumrecovery/app.dart';
import 'package:postpartumrecovery/core/l10n/strings.dart';
import 'package:postpartumrecovery/core/monetize/ads_init.dart';
import 'package:postpartumrecovery/core/monetize/billing.dart';
import 'package:postpartumrecovery/core/startup.dart';
import 'package:postpartumrecovery/core/state/app_state.dart';
import 'package:postpartumrecovery/data/app_spec.dart';
import 'package:postpartumrecovery/features/clinic/clinic_sheet_page.dart';
import 'package:postpartumrecovery/features/foods/foods_page.dart';
import 'package:postpartumrecovery/features/guide/guide_page.dart';
import 'package:postpartumrecovery/features/log/log_page.dart';
import 'package:postpartumrecovery/features/report/report_page.dart';
import 'package:postpartumrecovery/features/settings/settings_page.dart';
import 'package:postpartumrecovery/spec.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// The languages a set is shot in. The app declares exactly these two.
const List<String> kLanguages = ['en', 'ar'];

/// 390x844 dp at 3x: what a phone shows, not what a tablet shows.
const Size kCanvas = Size(1170, 2532);
const double kPixelRatio = 3.0;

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
  // every icon as an empty box still passes, and the set it uploads is boxes all
  // the way to the store. The path comes from the SDK that is running the test,
  // never from one machine's /tmp.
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

void phoneSurface(WidgetTester tester) {
  tester.view.physicalSize = kCanvas;
  tester.view.devicePixelRatio = kPixelRatio;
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

/// One screen inside the app's own root.
///
/// Not a MaterialApp built here: a copy of the shell is a copy that drifts, and
/// the theme, the locale (read from the state the startup loaded, not from the
/// loop variable) and the Directionality are the app's own because AppRoot
/// builds them. The first-run gate comes with it, so a seed that says the app is
/// not onboarded is captured with the disclaimer a person would meet.
Future<void> pumpScreen(WidgetTester tester, AppState state, Widget child) async {
  phoneSurface(tester);
  await tester.pumpWidget(AppRoot(state: state, page: (_) => child));
  await settle(tester);
}

/// The whole app, so a frame that includes the app's own shell is captured with
/// it rather than around it.
Future<void> pumpApp(WidgetTester tester, AppState state) async {
  phoneSurface(tester);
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

/// Writes the seed through the app's own keys, runs the app's own startup, and
/// returns what the startup established.
///
/// The state is not built here. It is what Startup.run() returns, which is the
/// same call main() makes, so the entitlement, the ads state, the language and
/// the record are the app's own answers rather than this file's copies of them.
///
/// The store is seeded once per process and then re-written between languages:
/// SharedPreferences hands back the first mock it was given for the life of the
/// process, so a second setMockInitialValues in the same file is silently
/// ignored and the second language renders the first language's seed.
Future<Startup> seededStartup(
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
  // The entitlement a paid person's store holds, written under the key the app
  // reads and read back through Billing.start() below. Not Billing.debugSetPro:
  // a frame has to come out of the app's own path, and a debug hook that sets the
  // flag the gate reads would prove the gate works and nothing about the startup.
  await prefs.setBool(Billing.entitlementCacheKey, true);

  final app = await Startup.run(awaitServices: true);
  final state = app.state;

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
  // The paid state is read back the same way as the record: through the app's
  // own startup, not through the value this file wrote. A frame of the Pro
  // screen that renders the lock is a picture of the free app, and it is the
  // one defect in this file that no assertion on the picture could catch.
  expect(Billing.isPro.value, isTrue,
      reason: 'the seeded Pro entitlement did not reach Billing through the '
          'startup path, so every Pro screen would be captured locked');
  expect(AdsInit.state, AdsState.unconfigured,
      reason: 'a capture build runs with ads off by design; the startup path '
          'reports unconfigured rather than a ready banner');
  // A day the app could have logged: not after the instant the frames are shot
  // at. A seed that logs tomorrow is a state no person could be in, and the
  // frame it produces says the app records days before they happen - the same
  // defect as an exam result with no answers behind it.
  for (final entry in state.entries) {
    expect(entry.date.isAfter(kShotAt), isFalse,
        reason: 'the seed logs ${entry.date} after the shot instant $kShotAt');
  }
  return app;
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
  if (spec.foods.isNotEmpty) {
    frames.add(Frame('08_foods', (state) => FoodsPage(state: state),
        (lang) => spec.foodTitle(lang)));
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
  required Startup app,
}) {
  final dir = Directory('test/screenshots')..createSync(recursive: true);
  final manifest = {
    'app': spec.id,
    'package': spec.packageId,
    'run': kRunId,
    'shot_at': kShotAt.toIso8601String(),
    'canvas': '${kCanvas.width.toInt()}x${kCanvas.height.toInt()}',
    'pixel_ratio': kPixelRatio,
    'languages': kLanguages,
    'frames': framePaths,
    'seed': {
      'days': days,
      'fields': [for (final field in spec.logFields) field.key],
      'example': false,
    },
    // What the frames were rendered in, so the set says it out loud: the state
    // came from the app's startup path, with the services settled. A reader who
    // finds a locked screen in a set can tell from this whether the harness ran
    // the app or a widget.
    'startup': {
      'path': 'Startup.run',
      'services_awaited': app.servicesRan,
      'pro': Billing.isPro.value,
      'ads': AdsInit.state.name,
    },
    'engine': _generatedFrom(),
    'app_commit': Platform.environment['GITHUB_SHA'] ?? 'local',
  };
  File('${dir.path}/manifest.json')
      .writeAsStringSync(const JsonEncoder.withIndent('  ').convert(manifest));
}

// -------------------------------------------------------------------- main ---

/// Whether this run was asked to render a set. The define is what the job
/// passes and what the header documents; the environment variable is the older
/// spelling and is still honoured.
const bool kCaptureMode = bool.fromEnvironment('CAPTURE_MODE');
bool get captureRequested =>
    kCaptureMode || Platform.environment['STORE_SHOTS'] == '1';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  // A skipped run and a run that produced nothing must not look the same in the
  // log: the job that shipped one language for a day was green and silent.
  if (!captureRequested) {
    // ignore: avoid_print
    print('SHOTS skipped: no capture requested '
        '(--dart-define=CAPTURE_MODE=true). Nothing was rendered.');
  }

  testWidgets('generate the store screenshot set', (tester) async {
    final written = <String>[];

    await withClock(Clock.fixed(kShotAt), () async {
      await loadFonts();

      // One store for the whole run: SharedPreferences returns the first mock
      // it was given for the life of the process, so the languages are seeded
      // by rewriting this one rather than by re-mocking it.
      SharedPreferences.setMockInitialValues(<String, Object>{});
      final prefs = (await tester.runAsync(SharedPreferences.getInstance))!;

      // The startup of the last language is the one the manifest records; both
      // are the same path and the same services, and the last is the one the
      // final frame was drawn from.
      late Startup app;

      for (final lang in kLanguages) {
        app = await seededStartup(prefs, lang);
        final state = app.state;

        for (final frame in framesFor(lang)) {
          final screen = '${frame.name} ($lang)';
          // The guard, before anything is drawn: this frame's state has to be
          // the state the app's startup produced. A capture that skipped the
          // startup throws here, naming the screen, instead of writing a frame
          // of the widget defaults that would then match itself forever.
          Startup.requireFor(state, screen: screen);
          if (frame.name == '01_home') {
            await pumpApp(tester, state);
          } else {
            await pumpScreen(tester, state, frame.builder(state));
            if (frame.name == '02_log') await fillLogForm(tester, lang);
          }
          // The screen has to be the screen before the picture is evidence.
          expect(find.text(frame.anchor(lang)), findsWidgets,
              reason: '$screen does not show "${frame.anchor(lang)}"');
          await expectLater(
            find.byType(MaterialApp),
            matchesGoldenFile('screenshots/$lang/${frame.name}.png'),
          );
          written.add('$lang/${frame.name}.png');
        }
      }

      // The set is a function of the seed only if nothing the harness did
      // changed the store on the way to the frames. This is the assertion that
      // bites; a two-run diff does not, because a deterministic tap sequence
      // produces the same wrong picture twice.
      final storedEntries = jsonDecode(prefs.getString('entries')!) as List<dynamic>;
      expect(storedEntries.length, kSeedDays,
          reason: 'the capture changed the record, so the frames show the taps '
              'rather than the seed. Run with --dart-define=CAPTURE_MODE=true.');
      expect(prefs.getStringList('steps')!.length, 3,
          reason: 'the capture changed the programme steps');

      writeManifest(framePaths: written, days: kSeedDays, app: app);

      // Printed so a stale set is caught by reading the log: the numbers a
      // frame shows have to match the record behind it.
      // ignore: avoid_print
      print('SHOTS app=${spec.id} frames=${written.length} '
          'languages=${kLanguages.join(',')} days=$kSeedDays '
          'fields=${spec.logFields.map((f) => f.key).join(',')}');
    });
  }, skip: !captureRequested);
}

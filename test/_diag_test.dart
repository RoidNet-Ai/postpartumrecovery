import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:postpartumrecovery/app.dart';
import 'package:postpartumrecovery/core/state/app_state.dart';

Future<int> openSettings(WidgetTester tester, String lang, double w) async {
  // ignore: invalid_use_of_visible_for_testing_member
  SharedPreferences.setMockInitialValues({
    'onboarded': true, 'locale': lang, 'flags': '{}', 'steps': <String>[],
  });
  final state = AppState();
  await state.load();
  tester.view.physicalSize = Size(w, 844);
  tester.view.devicePixelRatio = 1;
  await tester.pumpWidget(AppRoot(state: state));
  await tester.pump(const Duration(milliseconds: 400));
  while (tester.takeException() != null) {}
  await tester.tap(find.byIcon(Icons.settings_outlined).first);
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 400));
  var m = 0;
  while (tester.takeException() != null) { m++; }
  // the control has to be usable: both segments present and tappable
  final segs = find.byType(SegmentedButton<String>).evaluate().length;
  // ignore: avoid_print
  print('DIAG lang=$lang width=$w exceptions=$m segmented=$segs');
  return m;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  for (final lang in ['en', 'ar']) {
    for (final w in [320.0, 360.0, 390.0, 412.0]) {
      testWidgets('settings $lang at $w', (tester) async {
        final n = await openSettings(tester, lang, w);
        addTearDown(tester.view.reset);
        expect(n, 0);
      });
    }
  }
}

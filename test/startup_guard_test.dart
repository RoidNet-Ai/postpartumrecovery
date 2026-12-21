// The guard on the capture harness, and the startup path it guards.
//
// A capture that pumps a screen without the app's startup records whatever the
// widget default is: a paywall where the Pro screen was meant to be, an
// onboarding overlay, an empty list main() fills, a language main() sets. The
// frame looks fine, passes, and matches itself forever - nothing in the run can
// tell it from a correct one, because the state it rendered is a real state,
// just not one a person's app is in.
//
// These tests hold both halves of the fix: the app has one startup path that
// main() and the harness both take, and a frame that did not come through it is
// refused by name. The third test is the one that would have caught the paywall:
// it proves the paid state reaches the gate through the app's own startup rather
// than through a debug hook.

import 'package:flutter_test/flutter_test.dart';
import 'package:postpartumrecovery/core/monetize/billing.dart';
import 'package:postpartumrecovery/core/startup.dart';
import 'package:postpartumrecovery/core/state/app_state.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('a frame captured without the startup path is refused by name', () async {
    Startup.debugForgetForTest();
    SharedPreferences.setMockInitialValues(<String, Object>{});
    final beside = AppState();
    await beside.load();

    expect(
      () => Startup.requireFor(beside, screen: '05_settings (en)'),
      throwsA(isA<StateError>().having((error) => error.message, 'message',
          contains('05_settings (en)'))),
      reason: 'a capture that skipped Startup.run() must fail with the screen '
          'named, not record the widget defaults',
    );
  });

  test('a state built beside the startup path is refused, even with the same values',
      () async {
    Startup.debugForgetForTest();
    SharedPreferences.setMockInitialValues(<String, Object>{
      'locale': 'ar',
      Billing.entitlementCacheKey: true,
    });
    final app = await Startup.run(awaitServices: true);

    final beside = AppState();
    await beside.load();
    // The values are identical: same language, same empty record, and billing
    // is already true by the time this state is read. Identity is the only
    // thing that separates them, which is exactly why the guard uses it.
    expect(beside.lang, app.state.lang);

    expect(() => Startup.requireFor(beside, screen: '07_clinic (ar)'),
        throwsA(isA<StateError>()));
    // The state the startup produced is accepted.
    Startup.requireFor(app.state, screen: '07_clinic (ar)');
  });

  test('the seeded Pro entitlement reaches the gate through the startup path',
      () async {
    Startup.debugForgetForTest();
    Billing.debugSetPro(false);
    SharedPreferences.setMockInitialValues(<String, Object>{
      Billing.entitlementCacheKey: true,
    });

    final app = await Startup.run(awaitServices: true);

    expect(app.servicesRan, isTrue);
    expect(Billing.isPro.value, isTrue,
        reason: 'Billing.start() is what reads the cached entitlement, so a '
            'harness that never calls it captures every Pro screen locked');
    Startup.debugForgetForTest();
    Billing.debugSetPro(false);
  });
}

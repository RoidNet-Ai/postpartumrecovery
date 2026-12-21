import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import 'monetize/ads_init.dart';
import 'monetize/billing.dart';
import 'state/app_state.dart';

/// The one place an app starts.
///
/// main() is this function and a runApp, so anything that wants the state a
/// person's app is actually in - the store capture harness, a test that boots
/// the app - has one call to make instead of a list of initialisers to keep in
/// step with main() by hand.
///
/// That list is what went wrong. The capture harness built its own AppState and
/// pumped screens; main() also starts billing, and the frames it recorded were
/// the free app's state - a paywall where the Pro screen was meant to be - and
/// nothing in the run could tell. A harness that sets each value itself is a
/// second copy of the startup path, and it drifts the first time main() gains a
/// step.
class Startup {
  Startup._(this.state, {required this.servicesRan});

  /// The state the app's own startup produced, after reading the store.
  final AppState state;

  /// Whether Billing.start() and AdsInit.start() had finished when [run]
  /// returned.
  ///
  /// main() does not wait for them: the first frame must not wait on a store or
  /// an ad request, and both fail closed. A capture does wait, because a frame
  /// is a picture of the app settled rather than of the app mid-boot - and the
  /// entitlement is read from the store, so a frame taken before it lands shows
  /// the free app to a paid person.
  final bool servicesRan;

  static Startup? _current;

  /// The startup this isolate ran, or null when none did.
  static Startup? get current => _current;

  /// Runs the app's startup path and returns what it established.
  ///
  /// [awaitServices] is for the capture harness and for tests. main() passes
  /// nothing and keeps its two unawaited starts.
  static Future<Startup> run({bool awaitServices = false}) async {
    WidgetsFlutterBinding.ensureInitialized();
    final state = AppState();
    await state.load();
    final billing = Billing.start();
    final ads = AdsInit.start();
    if (awaitServices) {
      await billing;
      await ads;
    } else {
      unawaited(billing);
      unawaited(ads);
    }
    return _current = Startup._(state, servicesRan: awaitServices);
  }

  /// Refuses a frame whose state did not come from [run], naming the screen.
  ///
  /// This is the guard, and it is about provenance rather than about what a
  /// screen says. A check for a lock or a paywall only knows the last defect;
  /// the next one is an onboarding overlay, an empty list main() fills, a
  /// permission prompt, a language main() sets. What does not change is that
  /// the state a frame renders has to be the state the app's own startup
  /// produced - and that is cheap to prove and impossible to prove by
  /// inspection, because two states holding the same values look identical.
  static void requireFor(AppState state, {required String screen}) {
    final current = _current;
    if (current == null) {
      throw StateError(
        'the frame "$screen" was captured without the app\'s startup path: '
        'nothing called Startup.run(), so Billing.isPro and AdsInit.ready are '
        'widget defaults rather than the state a person\'s app is in. Capture '
        'from the Startup.run(awaitServices: true) result, not from an AppState '
        'built beside it.',
      );
    }
    if (!identical(current.state, state)) {
      throw StateError(
        'the frame "$screen" was captured from an AppState that the startup '
        'path did not produce: two states can hold the same values and differ, '
        'and only the one Startup.run() returned has had billing and ads run '
        'against it. Capture from Startup.run()\'s state.',
      );
    }
    if (!current.servicesRan) {
      throw StateError(
        'the frame "$screen" was captured before the startup path finished: '
        'Startup.run() was called without awaitServices, so the cached Pro '
        'entitlement may not have reached Billing.isPro yet. Use '
        'Startup.run(awaitServices: true).',
      );
    }
  }

  /// Test hook: forget the startup this isolate ran, so a test can prove the
  /// guard refuses a state that has none. It can only clear, never forge.
  @visibleForTesting
  static void debugForgetForTest() => _current = null;
}

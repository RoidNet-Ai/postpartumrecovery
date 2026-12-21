import 'package:material_ui/material_ui.dart';

import 'core/l10n/strings.dart';
import 'core/state/app_state.dart';
import 'data/app_spec.dart';
import 'core/theme/app_theme.dart';
import 'features/home/home_page.dart';

class AppRoot extends StatelessWidget {
  const AppRoot({super.key, required this.state, this.page});

  final AppState state;

  /// One screen rendered inside the app's own shell instead of the home page.
  ///
  /// The capture harness shoots a screen at a time, and a screen shot inside a
  /// MaterialApp the harness built is a picture of the harness's copy of the
  /// shell - its own theme, its own locale, its own Directionality - which is
  /// the same drift as a startup path copied by hand, one layer down. This is
  /// the app's shell with a different child, and the first-run gate still
  /// applies, because that is how a person meets the app the first time.
  final Widget Function(AppState state)? page;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: state,
      builder: (context, _) {
        final locale = state.locale;
        return MaterialApp(
          title: spec.name(locale.languageCode),
          debugShowCheckedModeBanner: false,
          theme: buildTheme(spec),
          locale: locale,
          supportedLocales: const [Locale('en'), Locale('ar')],
          // The plural: the list carries the widgets and cupertino delegates
          // as well as the material one. With the material delegate and the
          // English-only DefaultWidgetsLocalizations the framework raises
          // "this application's locale, ar, is not supported by all of its
          // localization delegates" on every Arabic boot - and it still
          // renders, so only a boot test that reads the exception list sees it.
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          builder: (context, child) {
            return Directionality(
              textDirection:
                  locale.languageCode == 'ar' ? TextDirection.rtl : TextDirection.ltr,
              child: child ?? const SizedBox.shrink(),
            );
          },
          home: _FirstRunGate(state: state, page: page),
        );
      },
    );
  }
}

class _FirstRunGate extends StatefulWidget {
  const _FirstRunGate({required this.state, this.page});
  final AppState state;
  final Widget Function(AppState state)? page;

  @override
  State<_FirstRunGate> createState() => _FirstRunGateState();
}

class _FirstRunGateState extends State<_FirstRunGate> {
  @override
  void initState() {
    super.initState();
    if (!widget.state.onboarded) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _show());
    }
  }

  Future<void> _show() async {
    final lang = widget.state.lang;
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        title: Text(t('disclaimer', lang)),
        content: SingleChildScrollView(child: Text(spec.disclaimer(lang))),
        actions: [
          FilledButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text(t('understood', lang)),
          ),
        ],
      ),
    );
    await widget.state.completeOnboarding();
  }

  @override
  Widget build(BuildContext context) =>
      widget.page?.call(widget.state) ?? HomePage(state: widget.state);
}

import 'package:material_ui/material_ui.dart';

import 'app.dart';
import 'core/startup.dart';

Future<void> main() async {
  // The whole startup path is one call, so the capture harness can run the same
  // one. A second copy of it beside main() is how a frame came to be a picture
  // of the widget defaults instead of the app.
  final app = await Startup.run();
  runApp(AppRoot(state: app.state));
}

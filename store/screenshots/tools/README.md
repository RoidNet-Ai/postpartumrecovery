# Store screenshots: this app's captures and its renderer

This app has both halves, and they are not the same thing.

`test/screenshot_test.dart` is the capture harness. It draws the app's own pages
at two surfaces and writes them as goldens: `test/screenshots/<lang>/0N_<screen>.png`
at 1170x2532 (390x844 dp at 3x, the iPhone 6.1-inch class) and
`test/screenshots_ipad/<lang>/0N_<screen>.png` at 2064x2752 (1032x1376 dp at 2x,
the iPad 13-inch slot). Each folder carries a `manifest.json` naming the run its
frames came from, and `capture_check.py` refuses a folder that is not one run at
the canvas its manifest declares.

The renderer here - `render.py`, `canvas2.py`, `framelib.py`, `set_config.py` -
composes the store frames from `store/captures`, which holds the raw captures
(`<screen>.png`, `<screen>_ar.png`, and `<screen>_tablet.png`,
`<screen>_tablet_ar.png` once the tablet surface is shot). `captures_commit` in
`set_config.py` names the head those captures were written at, and `render.py`
refuses to render when the app has moved since that head on any path that can
move a pixel, or when the captures themselves are uncommitted.

An earlier version of this file said the app had no renderer. That was true
between `bce43b9`, which deleted the fleet renderer this app did not use, and
`9e9375c`, which brought it back pointed at `store/captures` - the directory the
capture workflow fills. A note that describes the repo two commits ago is worse
than no note, so it is corrected rather than kept for its own sake.

## Regenerating

```
flutter test test/screenshot_test.dart --update-goldens --dart-define=CAPTURE_MODE=true
python3 store/screenshots/tools/capture_check.py test/screenshots
python3 store/screenshots/tools/capture_check.py test/screenshots_ipad
```

or dispatch the `store screenshots` workflow, which does all three on a runner
and uploads both folders as an artifact. The captures are then copied into
`store/captures` and committed, and `captures_commit` is bumped to that head.

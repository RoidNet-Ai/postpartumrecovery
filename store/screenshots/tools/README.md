# Store screenshots: this app has no frame renderer

Every other app in the fleet keeps a capture (a raw screen PNG) and a renderer
that puts that capture inside a frame with a headline. This app does not: its
`test/screenshot_test.dart` draws the whole finished frame in one golden, so
`test/screenshots/<lang>/0N_<screen>.png` **is** the store image, at 1170x2532,
and `test/screenshots/manifest.json` records the run it came from.

What used to be here was the fleet's renderer - `render.py`, `canvas2.py`,
`framelib.py`, `set_config.py` - carried in with the tools and pointing at a
`store/captures` directory this app never had. A config that describes a pipeline
the app does not use is worse than no config: it makes the set look like it has a
provenance rule while the real provenance is the manifest. It is deleted rather
than repointed, because repointing it would have had it cut frames out of frames.

`capture_check.py` stays: the `store screenshots` workflow runs it on the set to
refuse a run that wrote the wrong number of images.

## Regenerating the set

```
flutter test test/screenshot_test.dart --update-goldens --dart-define=CAPTURE_MODE=true
python3 store/screenshots/tools/capture_check.py test/screenshots
```

or dispatch the `store screenshots` workflow, which does both on a runner and
uploads the set as an artifact. Nothing here commits and nothing touches a store.

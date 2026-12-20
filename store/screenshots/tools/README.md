# Store art kit

This directory is copied into every app the generator emits, so a new app starts
with the frame builder, the measurement rules and an empty set to fill. Nothing
here paints a screen: every frame is a real capture cropped into a device card,
and a frame built from no capture is not a frame.

Two steps, always in this order.

1. **Capture.** The app's own widget test drives the real app and writes PNGs to
   `store/captures/` at 1170x2532, one file per screen per language. The harness
   seeds the app's prefs keys so the frames show a real state rather than an
   empty one, and it is gated behind `--dart-define=CAPTURE_MODE=true` so a plain
   `flutter test` writes nothing:

   ```
   export PATH=$FLUTTER_ROOT/bin:$PATH
   rm -f store/captures/*.png
   flutter test --dart-define=CAPTURE_MODE=true test/store_shots_test.dart
   ```

2. **Render.** `python3 render.py --out <abs path>` builds the App Store frames
   (1290x2796) and the Play frames (1080x1920) from those captures. Geometry and
   copy live in `set_config.py`; the frame list is `FRAMES`. A relative `--out`
   fails, so pass an absolute one.

Build the harness, the seeded data and `set_config` first, and shoot last. If a
screen changes after you have shot it, the shoot is wasted.

## Cuts are per app, per store, per language

The card's window is two numbers per frame: `offset` (top, in capture pixels) and
`bottom`. Both are measured per app, per store **and per language**, because the
Arabic page runs taller than the English one: the same offset that lands in a
paper band in English lands inside Arabic text, and the Arabic frames get a
caption naming a screen the crop has already left.

Never copy another app's `set_config`. The screens differ, so the offsets must be
measured on this app's own captures, and a copied config is how a frame ends up
cropping the wrong band.

## A cut is only allowed where the row is paper

"Is this row blank" answers yes for a uniformly grey strip, which is how a frame
ended up slicing a checkbox in half while passing an ink test. Paper means at
least 99.5% of the row within 6 of the app's paper colour, and the nearest ink
must be at least 13 rows away above and below. `MEASUREMENTS.md` carries the full
rule and the table for this app.

## Never derive a value from a tap position

Seed a field by setting the value the widget reports, not by tapping where that
value ought to be. A slider's 60% of its width is a different number in RTL than
in LTR, because the track mirrors with the reading direction; the same is true of
a row's index, a nav bar's slot and a segmented control's order. Drive the
widget's own callback (`onChanged`, `onSelected`, a controller setter), then read
the value back off the widget and assert it before the capture is taken. A seed
that cannot be read back is an assumption about geometry, not a value.

## The nav bar mirrors

The bottom nav mirrors in RTL: index the nav taps from the leading edge of the
reading direction, not from the left. `final slot = arabic ? nav.length - 1 - i : i;`
Without it every Arabic capture is written as the wrong screen, and the frame
looks fine until someone reads the caption.

## Never judge an Arabic string from a frame

A frame proves what rendered, not what the source says. At card size a ض whose
descender drops reads as a ي, and a final أ reads as an إ, so an imperative can
look like a first person verb and a right word can look wrong. Read the source:
grep the key, then print the code points. A string is a sequence of numbers, and
the numbers do not depend on a font, a scale or a reader's eye.

This is the same rule as not calling a stale capture a defect, turned on the
reader: the picture is evidence about the picture, and the source is evidence
about the words.

## Digits inside an Arabic sentence

A number split by spaces is laid out in the paragraph direction, so
`+90 532 000 00 00` came out with its groups in the wrong order. Seed phone
numbers as one unbroken run (`05320000000`), the way the app prints its own dates.

## Anything that touches the engine goes in `tester.runAsync`

`RepaintBoundary.toImage`, file writes and every other real Future inside a
widget test must be awaited inside `tester.runAsync`, because the fake-async zone
the test runs in will not let them complete. A capture taken on the test's own
clock while the app is animating deadlocks the raster thread: the first image is
written, the next call never returns, and the suite looks like a hang on the
second screen when the first one already landed.

## The graphics clip too

The feature and search graphics show the same capture on a smaller device, so
their visible window is set by the device, not by the crop. Pick the crop's start
so that the **clip** lands in a paper band, not so that the crop's own bottom
does.

## The crop's height decides the card's height

The card is built to the crop's aspect. Past roughly 630 css px tall on App Store
or 470 on Play, the phone is scaled up to fill the frame's height and clipped
sideways at the canvas edge - the frame looks like a screen shot too close, with
the card running off both sides. Shorten the window or move its top down; do not
just widen the crop.

## A frame is not a filler

A settings screen, a locked paywall or a list of collapsed titles is not the app
doing its job. If a screen cannot be framed, name it and the reason in
`MEASUREMENTS.md`; a set that says "this screen has no clean cut and here is why"
is better than one that forces a bad frame in.

## An empty state is a sentence, never a zero

An empty state never renders a zero count over an empty chart. "0 of 56 days"
over a blank grid tells a person nothing and reads as broken. It says what is
missing and what to do about it, or it does not draw:

> No entries yet. Start a session, and it will appear here.

A number with nothing under it is the worst of the three, because it looks like
data. The same rule covers a zero in a ring, a flat line with no points and a
"0%" badge: if there is nothing to show, say why and what to do, or show nothing.

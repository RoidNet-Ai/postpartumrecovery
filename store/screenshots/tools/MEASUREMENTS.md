# How the cuts in this set were measured

Every frame in this set is a crop of a real capture, taken at the commit named in
`set_config.py` (`captures_commit`). Nothing is drawn into a screen.

This file ships empty of numbers on purpose. The rules are the same for every
app; the rows are not, and a copied table is a frame cropping the wrong band.

## The rule a cut has to pass

A cut is a row of the capture. It is allowed only where two things hold: the
nearest ink is at least **13 rows away, above and below**, and the band the cut
sits in holds **nothing but paper**.

The second half is not redundant. The paper colour is the app's scaffold
background; a card, a pale grey strip and the surface under the app bar are all
close to it but not it. A test that asks "is this row blank" answers yes for a
row that is uniformly grey, so a cut placed there passes the ink rule and still
lands inside the bottom edge of the card above. The band is paper only when at
least 99.5% of the row is within 6 of the paper colour.

Thirteen, not twelve: a row of ink 12 rows from the cut edge is "ink within 12
rows", which the rule rejects. So the test needs a blank band of at least 25 rows
to have any cut at all, and 26 to have one with room on both sides.

Arabic needs this test as much as English, and for a reason that does not show up
in English: an Arabic line's ink has blank rows *inside* it, between the dots and
the letter bodies above and below the baseline. A band finder that only asks "is
this row blank" will happily report a gap in the middle of a line of Arabic, and
a cut placed there slices the line.

## Where the numbers come from

For each capture, every row is classified paper or not paper, and the paper runs
of 26 rows or more are listed. A frame's `offset` and `bottom` are then chosen as
two rows inside those runs, with the distance to the nearest ink checked on both
sides. The capture is 1170 px wide; the App Store card shows 1158 px of it and
the Play card 984 px, so a crop of `h` rows becomes a card of `h * 0.99` (App
Store) or `h * 0.841` (Play) canvas rows.

Two canvas limits decide whether a crop is usable at all:

| store | card floor | card cap | tallest crop that does not clip |
| ----- | ---------- | -------- | ------------------------------- |
| App Store 1290x2796 | 1700 | 2166 | 2158 rows (phone top 660) |
| Play 1080x1920 | 980 | 1405 | 1641 rows (phone top 540) |

A crop taller than that last column runs past the bottom of the canvas, and the
part that gets clipped is the bottom cut: the frame then shows a row the cut was
supposed to keep out.

## What the screens forced

Fill this in as the set is built: which screen has no clean band in which store,
which one is too short to fill a card, and which one is a locked paywall or a
list of collapsed titles rather than the app working. Each exception is named per
frame rather than assumed per repo.

## Frame by frame

Rows are capture rows; `(en, ar)` where the two languages differ.

| # | store | capture | offset | bottom | rows | nearest ink at the cuts |
| - | ----- | ------- | ------ | ------ | ---- | ----------------------- |
| - | -     | -       | -      | -      | -    | not measured yet        |

Every frame in the set is opened and looked at after it is built, in both
languages, and the Arabic ones are read right to left for the caption, the app
bar and the order of the rows.

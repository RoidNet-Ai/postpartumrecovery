# Capture and test harness notes

What cost a night, written down so it does not cost the next person one. None
of it is visible in a diff. Apps stamped from this kit inherit this file.

The pregnancy app carries the same two rules in its own docs/capture-notes.md.
The two files name each other, because these are the two rules that keep
getting broken and one copy is the copy a reader never finds.

## A capture seed may not invent content in the target language

A seed is a picture of the app working, and the seed is the one thing in a
frame the app did not write. So a seed may not invent content in the target
language: either the seed carries both languages or it carries none.

An English seed rendered on the Arabic screen does not show a translation
defect. It shows the seed, and it sends someone hunting through the app for a
string that was never in the app. The same seed, with a note the person typed
themselves in their own language, is honest: that is what a bilingual user's
record looks like.

## A frame that passes by luck is not a frame that passes

A frame that passes because its text happened to wrap short is
indistinguishable from one that was solved, until you look at the other
language. The second language is the test, not the second opinion.

Arabic is usually the longer of the two in the same box, and a heading that
fits in English at 360 dp can run off the card in Arabic. A screenshot taken in
one language is half a check; the pair is the check.

## A table wider than the phone

The record table scrolls sideways when its columns do not fit. That is not the
same as fitting: on a 390 dp phone a five-measure record with full headings
needs about 420 px against the 334 px the card has, so the last column, usually
the one that matters most, starts off screen and nothing on the card says so.

The lever the app owns is its short headings, and a heading may carry a line
break ("Pain\nbefore"). The widget measures a column from its widest line, so a
two-line heading keeps the column narrow and the whole table on the phone. The
pasted text stays one line per row, with the break read as a space.

Check the rendered frame at 390 dp in both languages and count the columns you
can see. If one is missing, it is not a scroll, it is a hidden measure.

## A pair of frames is shot in one run, from one tree

Two frames of the same record, rendered at different moments, can disagree, and the
disagreement is invisible until someone reads them side by side. A report that says "over 1
day that carries both numbers" beside a sheet that says "over the 1 days" is not two bugs,
it is one stale file: the second was copied to the outbox before the fix and never re-shot.

So the pair is shot in one run, not merely from one tree. A tree can be right while the
outbox is stale, and only the run tells you the two files came from the same moment.

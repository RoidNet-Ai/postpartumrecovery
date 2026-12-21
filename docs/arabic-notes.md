# Arabic notes - Postpartum Recovery Plan

Read this before adding or changing an Arabic string in this app.

## What an audit found (21 December 2026)

Strings changed: 21, all Arabic. 18 defects and 3 polish. The app had no
glossary before this pass and no read of its pairs at all.

## Who the reader is

The app is written to a woman (`feminine: true`). Every instruction is
feminine: ابدئي، سجّلي، خذي، احبسي. A masculine imperative is a defect here.
Two were found and fixed: the session player's «قف، تنفّس، ولا تجلس», and
«اكتبي ما تعتقد» where only the first word was feminine.

## The words this app turns on

- contraception = منع الحمل. Never الحمل, which is pregnancy.
- hold (a pelvic floor contraction) = احبسي / إمساك. Never احفظي, which is
  memorise and leaves her holding nothing.
- self-refer = حجز الموعد بنفسك دون إحالة. Never التحويل الذاتي.
- red flags = العلامات التي تعني اتصلي اليوم.
- lochia = الدم النفاسي. النفاس is the postpartum period, not the fluid.
- midwife = القابلة; health visitor = الزائرة الصحية.
- due date = تاريخ الولادة المتوقع.
- the app's words: week = الأسبوع, stage = المرحلة, the record = السجل,
  entry = التسجيلة, the ladder is not used here.

## The same content as Pregnancy Tracker

This app shares its postnatal content with `pregnancytracker`, string for
string. When a defect is fixed here, fix it there in the same day, and the
other way round; the two have already drifted once, which is how the same
eighteen defects were found in both.

## Removed: the FODMAP screen (21 December 2026)

The app shipped a low-FODMAP food browser - fructans, GOS, lactose, a "Low
FODMAP" group, a food search - reachable from the home screen, with
`spec.foods` empty so it opened an empty list. That is IBS content left by the
shared lineage. The screen, its route, its spec fields and the two tests that
walked it are gone. If the food data is ever wanted, it belongs in ibsdiary.

## How much was looked at

All 289 pairs, both languages: the ten app_spec sections, the twelve weeks and
their thirty-six steps, the log fields, the red flags, the session player, the
trends page and the disclaimer. Numbers and timings were checked against the
English and, where the English carries a threshold (38 C, six wet nappies,
8.5 to 10 micrograms, 500 ml, six weeks, three months), against what it means.

Not read: `docs/store-copy.md` for meaning, and the FODMAP page before it was
deleted (it was never reachable with an empty food list).

# -*- coding: utf-8 -*-
"""The Postpartum Recovery Plan store set, frame by frame.

Every frame is a real capture from store/captures, written by the app's own
widget test (test/store_shots_test.dart) at the head named in captures_commit.
Nothing here draws an app screen: a missing capture stops the build.

`offset` and `bottom` are rows of the capture itself: the frame opens at
`offset` and stops at `bottom`, cropped with PIL before the card is built. Both
are per store and per language, and every number is measured on this app's own
captures rather than copied from another app. The rule a cut has to pass, and the
table of the numbers once they exist, live in MEASUREMENTS.md.

This file ships with an empty FRAMES list on purpose. A new app has no measured
set yet, and an empty list renders nothing rather than rendering a frame nobody
measured.
"""

APP = {
    "name_en": "Postpartum Recovery Plan",
    "name_ar": "خطة التعافي بعد الولادة",
    "palette": dict(primary="#7A5C9E", paper="#F7F8FA", accent="#7A5C9E", ink="#14202B"),
    "motif": "checklist",
    "captures_dir": "store/captures",
    "captures_commit": "PENDING",
}

# One entry per frame. capture/offset/bottom take either one value or a dict
# keyed by store, and any of them can be a (en, ar) pair for the two languages:
#
#   dict(
#       capture="home",
#       stores=("apple", "play"),          # omit to ship in both
#       offset={"apple": (168, 168), "play": (168, 168)},
#       bottom={"apple": (2320, 2320), "play": (1600, 1600)},
#       cap_en="What the screen shows, in one line",
#       cap_ar="ما تعرضه الشاشة في سطر",
#   ),
#
# A caption names what the screen does, never the app's name, and never a price
# or the word free.
FRAMES = []

# The two graphics beside the frames. Fill the capture, the rows and the words
# before rendering them; until then run render.py with --skip-graphics, because
# a graphic built on a placeholder claim is a claim nobody wrote.
SEARCH = {
    "capture": "log",
    "offset": (0, 0),
    "bottom": 0,
    "claim_en": "",
    "claim_ar": "",
    "phone_top": 870,
    "headline_size": 104,
}
FEATURE = {
    "device": False,
    "capture": "home",
    "offset": 0,
    "bottom": 0,
    "promise_en": "",
    "promise_ar": "",
    "sub_en": "",
    "sub_ar": "",
}

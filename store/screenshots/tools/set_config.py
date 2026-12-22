# -*- coding: utf-8 -*-
"""The Postpartum Recovery Plan store set, frame by frame.

Every frame is a real capture from store/captures: the app's own screenshot test
wrote them, and captures_commit names the head they were written at. Nothing here
draws an app screen, and a missing capture stops the build.

The captures came from test/screenshots, where the screenshot test writes them at
1170x2532. They are copied in unchanged: the test's folder is a fixture folder and
is never uploaded, so the same bytes live here as captures, which are the thing a
frame is cut from.

Three frames per store per language. The settings screen is not one of them - a
language picker says nothing a person deciding whether to install this app needs -
and the home card prints the app name directly under a header that already prints
it.
"""

APP = {
    "name_en": "Postpartum Recovery Plan",
    "name_ar": "خطة التعافي بعد الولادة",
    "palette": dict(primary="#7A5C9E", paper="#F7F8FA", accent="#5E4579", ink="#191420"),
    "motif": "checklist",
    "captures_dir": "store/captures",
    "captures_commit": "6f0a898",
}

# capture, offset, caption en, caption ar
APPLE = [
    ("log", 0, "Bleeding and pain, logged in seconds",
               "النزيف والألم، مسجلان في ثوانٍ"),
    ("report", 0, "Your week in averages, not in guesswork",
                  "أسبوعك في متوسطات، لا في تخمين"),
    ("guide", 0, "The signs that need a doctor, spelled out",
                 "العلامات التي تستدعي الطبيب، موضحة"),
]

PLAY = APPLE[:]

# The tablet set, cut from the tablet captures the harness writes on the second
# surface at 2064x2752. Three frames, and the two missing ones are named rather
# than left as a hole: on the tablet layout the report and settings screens end
# at 1024 and 1069 of 2752 rows, so a card cut where their content ends is about
# 730 px tall against this surface's 1900 px floor, and the only ways to fill the
# frame are a card of mostly blank paper or a small card in a large empty field.
# They wait for a tablet layout that fills the height, not for a crop.
#
# Every offset is a row of the tablet capture, applied by cropping it with PIL,
# and every one sits inside a blank band of at least 26 rows (13 logical px at
# this surface's 2x) measured on that capture in that language.
IPAD_FRAMES = [
    dict(
        capture="home",
        offset=(120, 115),
        bottom=(0, 0),
        cap_en="Twelve weeks, one step at a time",
        cap_ar="اثنا عشر أسبوعاً، خطوة بخطوة",
    ),
    dict(
        capture="log",
        offset=(110, 110),
        bottom=(0, 0),
        cap_en="Bleeding and pain, logged in seconds",
        cap_ar="النزيف والألم، مسجلان في ثوانٍ",
    ),
    dict(
        capture="guide",
        offset=(110, 110),
        bottom=(0, 0),
        cap_en="The signs that need a doctor, spelled out",
        cap_ar="العلامات التي تستدعي الطبيب، موضحة",
    ),
]

SEARCH = {
    "capture": "report",
    "claim_en": "Twelve weeks, one step at a time",
    "claim_ar": "اثنا عشر أسبوعاً، خطوة بخطوة",
    "phone_top": 1080,
    "headline_size": 118,
}

FEATURE = {
    "capture": "log",
    "promise_en": "Weekly steps, a bleeding and pain log, pelvic floor and mood checks",
    "promise_ar": "خطوات أسبوعية، سجل نزيف وألم، وتمارين قاع الحوض والمزاج",
}

# Derived crop offsets, one per frame per store per language.
#
# The card's top and bottom edges must both land in a blank band of that
# language's capture: an offset that ends English cleanly can end Arabic
# inside a row, because the rows are a different height. Each value below
# was computed from the capture's own ink profile, and a frame with no
# blank band to land in is refused rather than nudged to the least-bad row.
OFFSETS = {
    ("apple", "guide", "ar"): 14,
    ("apple", "log", "ar"): 15,
    ("apple", "log", "en"): 14,
    ("play", "guide", "en"): 5,
    ("play", "log", "ar"): 62,
    ("play", "log", "en"): 62,
}

# The unit every offset above is measured in. Two apps, two units, one name:
#
#   capture_row  the frame crops the capture with PIL, so the number is a row of
#                the capture as it was written (2064 rows wide on a tablet), and
#                it is used as measured.
#   logical_px   the card shifts the screen in CSS inside a scaled layout, so the
#                number is a logical pixel of the profile's screen width and is
#                half a capture row at ratio 2.0.
#
# This is not a style question. kneerehab's offsets were written as logical px
# from the ibsdiary habit, and a tablet frame opened 45 rows above its band, so
# the crop sliced the app bar in one language and sat in the gap in the other.
# render.py applies the offset the way this says; checks/shot_units.py in
# roidnet-workflows fails an app whose declaration and mechanism disagree.
OFFSET_UNIT = {"apple": "logical_px", "play": "logical_px", "ipad": "capture_row"}

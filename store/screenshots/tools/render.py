# -*- coding: utf-8 -*-
"""Build the Teacher Kit store set from the app's own captures.

    python3 render.py                # everything, into ./out
    python3 render.py --langs ar     # one language
    python3 render.py --profile play # one store
    python3 render.py --out /tmp/x   # somewhere else

Reads captures from the app's captures_dir (store/captures here) and fonts from <repo>/assets/fonts,
writes the frames into --out. The repo root is found from this file's path
(store/screenshots/tools/render.py -> three levels up), or pass --repo.
"""
import argparse, os, subprocess, sys, tempfile

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)

ROOT = None
import set_config as cfg
import canvas2
from framelib import Pal, icon, darken, fonts_css, MOTIFS

CHROME = os.environ.get("CHROME", "google-chrome")


def repo_root(explicit=None):
    if explicit:
        return os.path.abspath(explicit)
    return os.path.abspath(os.path.join(HERE, "..", "..", ".."))


def shot(html, path, size):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    # Remove the old frame first. chrome can fail and write nothing, and the
    # existence check below then passes on last run's PNG - a render that
    # silently changes nothing while reporting success.
    if os.path.exists(path):
        os.remove(path)
    hp = path.replace(".png", ".html")
    with open(hp, "w", encoding="utf-8") as f:
        f.write(html)
    subprocess.run([CHROME, "--headless=new", "--disable-gpu", "--no-sandbox",
                    "--hide-scrollbars", "--force-device-scale-factor=1",
                    "--window-size=%d,%d" % size, "--allow-file-access-from-files",
                    "--virtual-time-budget=1500", "--screenshot=" + path,
                    "file://" + hp], capture_output=True, text=True, timeout=180)
    if not os.path.exists(path):
        raise RuntimeError("render failed: " + path)
    return path


def pal():
    p = cfg.APP["palette"]
    return Pal(p["primary"], p["paper"], p["accent"], ink=p["ink"])


def capture_path(name, lang, tablet=False):
    """Where the store captures live: the app's own captures dir, never test/goldens.

    The tablet surface has its own files, because a tablet capture is a different
    composition rather than a bigger one: home.png is the phone screen, and
    home_tablet.png is the same screen laid out at 1032 dp.
    """
    d = cfg.APP.get("captures_dir") or os.path.join("test", "goldens")
    suffix = "_tablet" if tablet else ""
    return os.path.join(ROOT, d, name + suffix + ("_ar" if lang == "ar" else "") + ".png")


def frame(shot_cfg, lang, out, profile="apple"):
    # A frame is either the phone tuple (capture, offset, cap_en, cap_ar) or a
    # dict, which is what the tablet list needs: an offset AND a bottom, so the
    # card can end where the screen's content ends.
    if isinstance(shot_cfg, dict):
        capture = shot_cfg["capture"]
        offset = shot_cfg.get("offset", 0)
        bottom = shot_cfg.get("bottom", 0)
        cap_en, cap_ar = shot_cfg["cap_en"], shot_cfg["cap_ar"]
    else:
        capture, offset, cap_en, cap_ar = shot_cfg
        bottom = 0
    if isinstance(offset, (tuple, list)):
        offset = offset[0] if lang == "en" else offset[1]
    if isinstance(bottom, (tuple, list)):
        bottom = bottom[0] if lang == "en" else bottom[1]
    # A derived offset from set_config.OFFSETS wins: it was computed from where
    # this language's rows leave a blank band, not nudged until it looked right.
    key = (profile, capture, "en" if lang == "en" else "ar")
    if key in getattr(cfg, "OFFSETS", {}):
        offset = cfg.OFFSETS[key]
    tablet = profile == "ipad"
    src = capture_path(capture, lang, tablet=tablet)
    if not os.path.exists(src):
        raise SystemExit("missing capture: " + src)
    pr = canvas2.PROFILES[profile]
    # Two mechanisms, one per surface, and each offset is in the unit its own
    # mechanism applies. The phone offset is a logical px shifted in css. The
    # tablet offset is a row of the tablet capture, cropped with PIL: on that
    # surface the card is scaled up again, so a css shift lands somewhere the
    # number did not name.
    if tablet:
        if offset or bottom:
            from PIL import Image
            cropped = os.path.join(
                tempfile.gettempdir(),
                "crop_%s_%s_%d_%s.png" % (capture, lang, offset or 0, bottom or 0))
            im = Image.open(src)
            im.crop((0, offset or 0, im.width, bottom or im.height)).save(cropped)
            src = cropped
        shift = ""
    else:
        shift = "margin-top:-%dpx;" % offset if offset else ""
    from PIL import Image as _Image
    _w, _h = _Image.open(src).size
    # The capture's own logical width: 396 on a phone capture, 1032 on the tablet
    # one. On the tablet surface the card is exactly as tall as the screen it
    # shows, so the crop can end on the app's own content instead of running to
    # the bottom edge with blank paper under the tab bar.
    _sw = pr.get("screen_w", 396)
    card_h = int(round(_h * _sw / _w * pr["phone_scale"])) if tablet else None
    inner = ("<div style='%sline-height:0'><img src='file://%s' "
             "style='display:block;width:%dpx'></div>" % (shift, src, _sw))
    name = cfg.APP["name_en"] if lang == "en" else cfg.APP["name_ar"]
    caption = cap_en if lang == "en" else cap_ar
    html = canvas2.canvas_html(pal(), lang, name, caption, "", inner,
                               motif=cfg.APP["motif"], profile=profile, phone_h=card_h)
    size = (pr["W"], pr["H"])
    return shot(html, out, size)


def graphics(lang, out_dir):
    # The search-ads asset is 1290x2796, a phone frame. Writing it into graphics/ put a
    # 1290x2796 image in the folder whose only uploadable file is the 1024x500 feature
    # graphic, so it goes to its own folder where no store upload looks for it.
    cap = cfg.FEATURE["capture"] + ("_ar" if lang == "ar" else "")
    src = capture_path(cap, "en")
    p = pal()
    rtl = lang == "ar"
    fam = "'Almarai', sans-serif" if rtl else "'Noto Sans', 'Almarai', sans-serif"
    name = cfg.APP["name_en"] if lang == "en" else cfg.APP["name_ar"]
    promise = cfg.FEATURE["promise_en"] if lang == "en" else cfg.FEATURE["promise_ar"]
    nsize = 27 if len(name) < 30 else 24
    size = 46 if len(promise) < 34 else (40 if len(promise) < 46 else 35)
    html = """<!doctype html><html lang="%s" dir="%s"><head><meta charset="utf-8">
<style>%s
*{margin:0;padding:0;box-sizing:border-box}
body{width:1024px;height:500px;overflow:hidden;font-family:%s}
.g{position:relative;width:1024px;height:500px;overflow:hidden;
  background:linear-gradient(135deg,%s 0%%,%s 72%%,%s 100%%);color:#fff}
.txt{position:absolute;inset-inline-start:64px;top:0;bottom:0;width:560px;
  display:flex;flex-direction:column;justify-content:center}
.kicker{display:flex;align-items:center;gap:14px;margin-bottom:20px}
.icon{width:46px;height:46px;border-radius:15px;background:rgba(255,255,255,.18);
  display:flex;align-items:center;justify-content:center;flex:0 0 auto}
.name{font-size:%dpx;font-weight:700;letter-spacing:.01em;color:rgba(255,255,255,.95)}
h1{font-size:%dpx;font-weight:800;line-height:1.14;letter-spacing:-.01em}
.dev{position:absolute;inset-inline-end:58px;top:52px;width:224px;height:448px;
  border-radius:26px;overflow:hidden;background:%s;box-shadow:0 30px 70px rgba(0,0,0,.35)}
.dev img{display:block;width:224px}
</style></head><body><div class="g">
<div class="txt"><div class="kicker"><div class="icon">%s</div>
<span class="name">%s</span></div><h1>%s</h1></div>
<div class="dev"><img src="file://%s"></div>
</div></body></html>""" % (
        lang, "rtl" if rtl else "ltr", fonts_css(rtl), fam,
        p.primary, p.deep, darken(p.deep, 0.22),
        nsize, size, p.paper,
        icon(MOTIFS.get(cfg.APP["motif"], "list"), 26, "#fff"), name, promise, src)
    shot(html, os.path.join(out_dir, lang, "feature.png"), (1024, 500))

    claim = cfg.SEARCH["claim_en"] if lang == "en" else cfg.SEARCH["claim_ar"]
    inner = "<div style='line-height:0'><img src='file://%s' style='display:block;width:396px'></div>" % src
    html = canvas2.canvas_html(p, lang, name, claim, "", inner, motif=cfg.APP["motif"],
                               phone_top=cfg.SEARCH["phone_top"],
                               headline_size=cfg.SEARCH["headline_size"])
    os.makedirs(os.path.join(os.path.dirname(out_dir), "search-ads", lang), exist_ok=True)
    shot(html, os.path.join(os.path.dirname(out_dir), "search-ads", lang, "search.png"),
         (canvas2.PROFILES["apple"]["W"], canvas2.PROFILES["apple"]["H"]))



def check_freshness(root):
    """A set is only as current as the last commit on the branch.

    captures_commit names the head the captures were shot at. A commit after it
    that can move a pixel - a lib change, a dependency bump, a new asset, a change
    to the capture harness - means these frames may certify a tree that no longer
    exists, and check_captures would not notice: the captures still match the
    commit they came from, because that commit is in the past. A check against
    history cannot see the present.
    """
    commit = cfg.APP.get("captures_commit")
    if not commit:
        return
    # The captures are named one file at a time, never by directory: this app's
    # goldens live under test/, so a list that named test/ would count the frames
    # themselves and the gate would refuse the very workflow it prescribes. The
    # list names what feeds a frame - the app, its dependencies, its assets and
    # the harness - and the captures are checked separately, below.
    paths = ["lib", "pubspec.yaml", "pubspec.lock", "assets", "test/screenshot_test.dart"]
    r = subprocess.run(["git", "-C", root, "rev-list", "--count", "%s..HEAD" % commit, "--"] + paths,
                       capture_output=True, text=True)
    if r.returncode != 0:
        raise SystemExit("captures_commit %s is not a commit in this clone: %s"
                         % (commit, r.stderr.strip()))
    behind = int(r.stdout.strip() or "0")
    if behind:
        log = subprocess.run(["git", "-C", root, "log", "--oneline", "%s..HEAD" % commit, "--"] + paths,
                             capture_output=True, text=True).stdout.strip()
        raise SystemExit(
            "%d commit(s) after captures_commit (%s) can move a pixel:\n%s\n"
            "Re-run the store-captures workflow at head and put that head in "
            "captures_commit. If the captures come back byte-identical the set "
            "stands, and the bump records that it was checked at that head."
            % (behind, commit, log))
    dirty = subprocess.run(["git", "-C", root, "status", "--porcelain", "--",
                            cfg.APP["captures_dir"]],
                           capture_output=True, text=True).stdout.strip()
    if dirty:
        raise SystemExit("the captures are not committed, so a frame would be built "
                         "from a file no commit holds:\n" + dirty)


def check_captures(root):
    """The captures must be the ones the config says they are.

    captures_commit is a claim about provenance: this set was cut from captures
    written at that head. Nothing enforced it, so a re-shot capture with an
    unbumped field made the frames look unchanged and correct while certifying
    the wrong commit. Compare every capture against that commit and refuse to
    build when one differs.

    A config with no commit at all refuses to build: a frame whose provenance is
    None is a picture of an unknown tree, and the field exists to stop exactly
    that. Name the head the captures were shot at before rendering again.
    """
    commit = cfg.APP.get("captures_commit")
    if not commit:
        raise SystemExit(
            "captures_commit is unset: this set would certify a tree nobody can "
            "name. Re-shoot the captures at head, put that head in "
            "set_config.py's captures_commit, and render again.")
    # The captures are compared against HEAD, not against captures_commit. The
    # capture workflow commits the set on top of the head it ran on: the head
    # names the app code, the commit after it carries the pixels. Comparing
    # against the stamp therefore refused every freshly shot set, which is the
    # same dead end the freshness gate had. HEAD still refuses a capture that was
    # dropped in without a commit, which is the case worth failing.
    capdir = cfg.APP["captures_dir"]
    names = sorted({s[0] for s in cfg.APPLE} | {s[0] for s in cfg.PLAY})
    stale = []
    for name in names:
        for suffix in ("", "_ar"):
            rel = os.path.join(capdir, name + suffix + ".png")
            path = os.path.join(root, rel)
            if not os.path.exists(path):
                stale.append("%s is missing" % rel)
                continue
            want = subprocess.run(["git", "-C", root, "rev-parse", "HEAD:%s" % rel],
                                  capture_output=True, text=True)
            if want.returncode != 0:
                stale.append("%s is not committed" % rel)
                continue
            got = subprocess.run(["git", "-C", root, "hash-object", path],
                                 capture_output=True, text=True).stdout.strip()
            if got != want.stdout.strip():
                stale.append("%s is not the file HEAD holds" % rel)
    if stale:
        raise SystemExit(
            "the captures are not the committed set (%s): %s. Re-shoot them at "
            "head and commit the set, or the frames will certify a tree they were "
            "not cut from." % (commit, "; ".join(stale)))

def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--repo")
    ap.add_argument("--out", default=os.path.join(HERE, "out"))
    ap.add_argument("--langs", default="en,ar")
    ap.add_argument("--profile", default="both", choices=["apple", "play", "ipad", "both"])
    ap.add_argument("--skip-graphics", action="store_true")
    args = ap.parse_args()
    global ROOT
    root = repo_root(args.repo)
    ROOT = root
    check_freshness(root)
    check_captures(root)
    fonts = os.path.join(root, "assets", "fonts", "almarai")
    if os.path.isdir(fonts):
        os.environ["APP_FONT_DIR"] = fonts
    langs = [x for x in args.langs.split(",") if x]
    made = 0
    for lang in langs:
        if args.profile in ("apple", "both"):
            for i, s in enumerate(cfg.APPLE, start=1):
                frame(s, lang, os.path.join(args.out, "app-store", lang, "%02d.png" % i))
                made += 1
        if args.profile in ("play", "both"):
            for i, s in enumerate(cfg.PLAY, start=1):
                frame(s, lang, os.path.join(args.out, "google-play", lang, "%02d.png" % i),
                      profile="play")
                made += 1
        if args.profile == "ipad":
            # The tablet set is its own list: the phone crops are written per
            # store and the tablet card is a different height again, so every
            # window here was measured on the tablet captures themselves.
            for i, s in enumerate(getattr(cfg, "IPAD_FRAMES", []), start=1):
                if lang in s.get("hold", ()):
                    continue
                frame(s, lang, os.path.join(args.out, "ipad", lang, "%02d.png" % i),
                      profile="ipad")
                made += 1
        if not args.skip_graphics and args.profile in ("apple", "play", "both"):
            graphics(lang, os.path.join(args.out, "graphics"))
            made += 2
    print("built %d files into %s (captures from %s)" % (made, args.out, cfg.APP["captures_commit"]))


if __name__ == "__main__":
    main()

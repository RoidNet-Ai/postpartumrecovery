# -*- coding: utf-8 -*-
"""Build the Family Binder store set from the app's own captures.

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


def capture_path(name, lang):
    """Where the store captures live: the app's own captures dir, never test/goldens."""
    d = cfg.APP.get("captures_dir") or os.path.join("test", "goldens")
    # This app's harness writes the language into the file name, ahead of the
    # screen: en_home.png, ar_home.png. One directory, both languages, no
    # guessing which one a bare name belongs to.
    return os.path.join(ROOT, d, lang + "_" + name + ".png")


def pick(value, profile, lang):
    """One value for this store and language: a plain value, a (en, ar) pair, or
    a dict keyed by store. A frame may be scrolled and cut differently in each
    store, and differently again in Arabic."""
    if isinstance(value, dict) and profile in value:
        value = value[profile]
    if isinstance(value, (tuple, list)):
        value = value[0] if lang == "en" else value[1]
    return value


def frame(shot_cfg, lang, out, profile="apple"):
    capture = pick(shot_cfg["capture"], profile, lang)
    offset = pick(shot_cfg["offset"], profile, lang)
    bottom = pick(shot_cfg["bottom"], profile, lang)
    src = capture_path(capture, lang)
    if not os.path.exists(src):
        raise SystemExit("missing capture: " + src)
    # offset is a row in the capture itself, cropped with PIL before the card is
    # built. Cropping in css px with a negative margin put the cut at a position
    # that depended on the card's scale, so the same number landed inside the
    # app's heading in one language and in the gap above it in the other.
    shift = ""
    if offset or bottom:
        from PIL import Image
        cropped = os.path.join(tempfile.gettempdir(),
                               "crop_%s_%s_%d_%s.png" % (capture, lang, offset or 0, bottom))
        im = Image.open(src)
        im.crop((0, offset or 0, im.width, bottom or im.height)).save(cropped)
        src = cropped
    # The card is exactly as tall as the screen it shows. Left to the canvas
    # default it runs to the bottom edge, and a capture shorter than that leaves
    # a strip of blank paper under the app's own tab bar.
    from PIL import Image as _Image
    _w, _h = _Image.open(src).size
    _scale = canvas2.PROFILES[profile]["phone_scale"]
    card_h = int(round(_h * 396.0 / _w * _scale))
    inner = ("<div style='%sline-height:0'><img src='file://%s' "
             "style='display:block;width:396px'></div>" % (shift, src))
    name = cfg.APP["name_en"] if lang == "en" else cfg.APP["name_ar"]
    caption = shot_cfg["cap_en"] if lang == "en" else shot_cfg["cap_ar"]
    html = canvas2.canvas_html(pal(), lang, name, caption, "", inner,
                               motif=cfg.APP["motif"], profile=profile, phone_h=card_h)
    size = (1080, 1920) if profile == "play" else (1290, 2796)
    return shot(html, out, size)


def pick_lang(value, lang):
    """One value per language, for the graphics: a plain value or an (en, ar) pair."""
    if isinstance(value, (tuple, list)):
        return value[0] if lang == "en" else value[1]
    return value


def cropped(src, offset, bottom, tag):
    """The same window a frame gets, for the two graphics."""
    if not offset and not bottom:
        return src
    from PIL import Image
    out = os.path.join(tempfile.gettempdir(), "crop_%s_%s.png" % (tag, os.path.basename(src)))
    im = Image.open(src)
    im.crop((0, offset or 0, im.width, bottom or im.height)).save(out)
    return out


def graphics(lang, out_dir):
    src = cropped(capture_path(cfg.FEATURE["capture"], lang),
                  pick_lang(cfg.FEATURE.get("offset"), lang),
                  pick_lang(cfg.FEATURE.get("bottom"), lang), "feature_" + lang)
    p = pal()
    rtl = lang == "ar"
    fam = "'Almarai', sans-serif" if rtl else "'Noto Sans', 'Almarai', sans-serif"
    name = cfg.APP["name_en"] if lang == "en" else cfg.APP["name_ar"]
    promise = cfg.FEATURE["promise_en"] if lang == "en" else cfg.FEATURE["promise_ar"]
    nsize = 27 if len(name) < 30 else 24
    size = 46 if len(promise) < 34 else (40 if len(promise) < 46 else 35)
    # The feature graphic is text only unless the app's config gives it a device
    # box that fits its own crops. A stretched or shrunken phone tells the reader
    # something untrue about the screen, so the line does the work instead.
    device = cfg.FEATURE.get("device", True)
    sub = cfg.FEATURE.get("sub_en" if lang == "en" else "sub_ar", "")
    tw = 560 if device else 880
    size = (58 if len(promise) < 40 else 50) if not device else size
    dev_html = ('<div class="dev"><img src="file://%s"></div>' % src) if device else ""
    sub_html = ('<p class="sub">%s</p>' % sub) if sub else ""
    html = """<!doctype html><html lang="%s" dir="%s"><head><meta charset="utf-8">
<style>%s
*{margin:0;padding:0;box-sizing:border-box}
body{width:1024px;height:500px;overflow:hidden;font-family:%s}
.g{position:relative;width:1024px;height:500px;overflow:hidden;
  background:linear-gradient(135deg,%s 0%%,%s 72%%,%s 100%%);color:#fff}
.txt{position:absolute;inset-inline-start:64px;top:0;bottom:0;width:%dpx;
  display:flex;flex-direction:column;justify-content:center}
.kicker{display:flex;align-items:center;gap:14px;margin-bottom:22px}
.icon{width:46px;height:46px;border-radius:15px;background:rgba(255,255,255,.18);
  display:flex;align-items:center;justify-content:center;flex:0 0 auto}
.name{font-size:%dpx;font-weight:700;letter-spacing:.01em;color:rgba(255,255,255,.95)}
h1{font-size:%dpx;font-weight:800;line-height:1.14;letter-spacing:-.01em}
.sub{font-size:30px;font-weight:500;line-height:1.4;color:rgba(255,255,255,.86);margin-top:20px}
.dev{position:absolute;inset-inline-end:58px;top:52px;width:224px;height:448px;
  border-radius:26px;overflow:hidden;background:%s;box-shadow:0 30px 70px rgba(0,0,0,.35)}
.dev img{display:block;width:224px}
</style></head><body><div class="g">
<div class="txt"><div class="kicker"><div class="icon">%s</div>
<span class="name">%s</span></div><h1>%s</h1>%s</div>
%s
</div></body></html>""" % (
        lang, "rtl" if rtl else "ltr", fonts_css(rtl), fam,
        p.primary, p.deep, darken(p.deep, 0.22),
        tw, nsize, size, p.paper,
        icon(MOTIFS.get(cfg.APP["motif"], "list"), 26, "#fff"), name, promise,
        sub_html, dev_html)
    shot(html, os.path.join(out_dir, lang, "feature.png"), (1024, 500))

    claim = cfg.SEARCH["claim_en"] if lang == "en" else cfg.SEARCH["claim_ar"]
    src = cropped(capture_path(cfg.SEARCH["capture"], lang),
                  pick_lang(cfg.SEARCH.get("offset"), lang),
                  pick_lang(cfg.SEARCH.get("bottom"), lang), "search_" + lang)
    inner = "<div style='line-height:0'><img src='file://%s' style='display:block;width:396px'></div>" % src
    html = canvas2.canvas_html(p, lang, name, claim, "", inner, motif=cfg.APP["motif"],
                               phone_top=cfg.SEARCH["phone_top"],
                               headline_size=cfg.SEARCH["headline_size"])
    shot(html, os.path.join(out_dir, lang, "search.png"), (1290, 2796))


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--repo")
    ap.add_argument("--out", default=os.path.join(HERE, "out"))
    ap.add_argument("--langs", default="en,ar")
    ap.add_argument("--profile", default="both", choices=["apple", "play", "both"])
    ap.add_argument("--skip-graphics", action="store_true")
    args = ap.parse_args()
    global ROOT
    root = repo_root(args.repo)
    ROOT = root
    fonts = os.path.join(root, "assets", "fonts", "almarai")
    if os.path.isdir(fonts):
        os.environ["APP_FONT_DIR"] = fonts
    latin = os.path.join(root, "assets", "fonts", "noto")
    if os.path.isdir(latin):
        os.environ["APP_NOTO_DIR"] = latin
    langs = [x for x in args.langs.split(",") if x]
    made = 0
    for lang in langs:
        for store, profile in (("app-store", "apple"), ("google-play", "play")):
            if args.profile not in (profile, "both"):
                continue
            # A frame can be marked for one store: some screens have no pair of
            # clean bands at the other store's card height. Numbering runs over
            # the frames this store ships, so neither set has a hole in it.
            shipped = [f for f in cfg.FRAMES if profile in f.get("stores", ("apple", "play"))]
            for i, s in enumerate(shipped, start=1):
                # A frame can also be held for one language: the number stays
                # reserved so the set does not have to be renumbered when it
                # comes back.
                if lang in s.get("hold", ()):
                    continue
                frame(s, lang, os.path.join(args.out, store, lang, "%02d.png" % i),
                      profile=profile)
                made += 1
        if not args.skip_graphics and args.profile in ("apple", "play", "both"):
            # search and feature belong beside the frames they ship with:
            # app-store/<lang>/search.png and feature.png is where the committed
            # set keeps them, and a second copy under graphics/ is two sources of
            # truth for one asset.
            graphics(lang, os.path.join(args.out, "app-store"))
            made += 2
    print("built %d files into %s (captures from %s)" % (made, args.out, cfg.APP["captures_commit"]))


if __name__ == "__main__":
    main()

#!/usr/bin/env python3
"""Refuse a capture set that is not one run of the app at one size.

The frames a release ships are only a set if they came from one execution of the
generator: two runs, two app states, and a folder that looks complete while the
screens in it disagree about what the app holds. That is the pair rule - a set
of frames is shot in one run, not merely from one tree - and this is the check
that makes it a rule rather than a habit.

    python3 capture_check.py test/screenshots [--canvas 1170x2532]
    python3 capture_check.py --dirs    # print the directory that holds the manifest
    python3 capture_check.py --find    # find that directory and check it

What it refuses:

  * no manifest, so the folder is a pile of pictures with no run behind it;
  * more than one manifest, so the folder holds frames from more than one run;
  * a frame on disk the manifest does not list (a stale picture from an earlier
    run that would ship beside fresh ones);
  * a frame the manifest lists that is not on disk;
  * a frame whose pixel size is not the canvas the manifest declares;
  * a seed that claims the first-run example, because an example is not a record
    and a store frame showing one shows a state the app invents.

These are captures, not store frames: 1170x2532 is the phone surface the app is
rendered on. The store set is composed from them by the store-art kit, at each
store's own canvas, and checked by tools/shot_check.py.
"""
import json
import os
import struct
import sys


def png_size(path):
    with open(path, 'rb') as handle:
        head = handle.read(24)
    if len(head) < 24 or head[:8] != b'\x89PNG\r\n\x1a\n':
        return None
    return struct.unpack('>II', head[16:24])


def parse_canvas(text):
    if not text:
        return None
    width, _, height = text.lower().partition('x')
    return int(width), int(height)


# Directories a walk should not descend into: build output that is not a set,
# and the toolchain's own caches. `build/` itself is NOT skipped - most of the
# fleet's harnesses write build/store_shots/<lang>/, and a check that assumed
# test/screenshots found nothing there and called a real set a missing one.
SKIP_DIRS = {'.git', '.dart_tool', '.plugin_symlinks', 'Pods', '.gradle',
             'node_modules', '.idea', '.vscode'}


def find_manifests(root='.'):
    """Every directory under root that holds a manifest.json."""
    found = []
    for base, dirs, files in os.walk(root):
        dirs[:] = [d for d in dirs if d not in SKIP_DIRS]
        if 'manifest.json' in files:
            found.append(os.path.normpath(base))
    return sorted(found)


def check(root, canvas=None):
    problems = []
    if not os.path.isdir(root):
        return ['%s is not a directory' % root]

    manifests = []
    frames = []
    for base, _dirs, files in os.walk(root):
        for name in files:
            path = os.path.join(base, name)
            if name == 'manifest.json':
                manifests.append(path)
            elif name.endswith('.png'):
                frames.append(os.path.relpath(path, root))

    if not manifests:
        return ['no manifest.json: this folder is not a set from one run']
    if len(manifests) > 1:
        problems.append('more than one manifest: %s' % ', '.join(manifests))

    manifest = json.load(open(manifests[0], encoding='utf-8'))
    listed = manifest.get('frames') or []
    size = parse_canvas(canvas or manifest.get('canvas'))
    languages = manifest.get('languages') or []

    for frame in sorted(frames):
        if frame not in listed:
            problems.append('%s is on disk but not in the manifest' % frame)
    for frame in listed:
        if frame not in frames:
            problems.append('%s is in the manifest but not on disk' % frame)

    for frame in sorted(set(frames) & set(listed)):
        if size is None:
            continue
        got = png_size(os.path.join(root, frame))
        if got is None:
            problems.append('%s is not a PNG' % frame)
        elif got != size:
            problems.append('%s is %dx%d, the manifest declares %dx%d'
                            % (frame, got[0], got[1], size[0], size[1]))

    if languages:
        for language in languages:
            shot = [f for f in listed if f.startswith(language + '/')]
            if not shot:
                problems.append('no frame for language %s' % language)

    seed = manifest.get('seed') or {}
    if seed.get('example') is True:
        problems.append('the seed is the first-run example: a frame of a record '
                        'the app invented is not a picture of the app')

    if not listed:
        problems.append('the manifest lists no frames')

    return problems


def main():
    if '--dirs' in sys.argv or '--find' in sys.argv:
        found = find_manifests('.')
        if not found:
            print('no manifest.json under this tree: no harness ran, or its '
                  'output directory is outside the repo (a build must not write '
                  'to a scratch mount such as /downloads)')
            return 1
        if len(found) > 1:
            print('more than one set in this tree: %s' % ', '.join(found))
            return 1
        if '--dirs' in sys.argv:
            print(found[0])
            return 0
        problems = check(found[0])
        if problems:
            print('capture set refused:')
            for problem in problems:
                print('  - %s' % problem)
            return 1
        print('capture set ok: %s' % found[0])
        return 0

    args = [a for a in sys.argv[1:] if not a.startswith('--')]
    canvas = None
    for arg in sys.argv[1:]:
        if arg.startswith('--canvas='):
            canvas = arg.split('=', 1)[1]
    if not args:
        print(__doc__)
        return 2
    problems = check(args[0], canvas)
    if problems:
        print('capture set refused:')
        for problem in problems:
            print('  - %s' % problem)
        return 1
    print('capture set ok: %s' % args[0])
    return 0


if __name__ == '__main__':
    raise SystemExit(main())

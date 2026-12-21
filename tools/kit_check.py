#!/usr/bin/env python3
"""Fail when a managed file no longer matches the kit version this app is pinned to.

This file is written into the app by kitsync and is itself managed, so it stays
current with the kit. It needs nothing but Python 3 and the app: no clone of the
engine, no network, no credentials. That is deliberate - a check that needs the
private kit is a check that only runs on one machine, and a check that only runs
on one machine is not a guard.

    python3 tools/kit_check.py            # exit 1 if anything drifted
    python3 tools/kit_check.py --list     # say what is managed, and how it stands

What it does not do: it cannot tell you the app is behind the kit (that needs the
kit). It answers one question, the one that matters on a push: has anything this
app shares with the kit been changed here, without the kit being updated to
match?
"""
import hashlib
import json
import os
import re
import sys

PIN = "kit.lock.json"

DECL = [
    ("class", re.compile(r"^(?:abstract |base |final |sealed |interface )*class\s+(\w+)")),
    ("enum", re.compile(r"^enum\s+(\w+)")),
    ("mixin", re.compile(r"^(?:base )?mixin\s+(\w+)")),
    ("extension", re.compile(r"^extension\s+(\w+)")),
    ("typedef", re.compile(r"^typedef\s+(\w+)")),
    ("function", re.compile(r"^(?:[A-Za-z_][\w<>, ?]*\s+)+([A-Za-z_]\w*)\s*\(")),
    ("variable", re.compile(r"^(?:const |final |late |static )*(?:[A-Za-z_][\w<>, ?]*)\s+([A-Za-z_]\w*)\s*=")),
]
ENTRY = re.compile(r"'(\w+)':\s*\{")


def sha(text):
    return hashlib.sha256(text.encode("utf-8")).hexdigest()[:32]


def norm(text):
    lines = [line.rstrip() for line in text.replace("\r\n", "\n").split("\n")]
    while lines and not lines[0].strip():
        lines.pop(0)
    while lines and not lines[-1].strip():
        lines.pop()
    return "\n".join(lines)


def declarations(text):
    """Top-level declarations by name, each with its doc comment."""
    out, order = {}, []
    cur_name, cur_lines, pending = None, [], []

    def flush():
        nonlocal cur_name, cur_lines
        if cur_name is not None:
            out[cur_name] = "\n".join(cur_lines).strip("\n")
            order.append(cur_name)
        cur_name, cur_lines = None, []

    for line in text.split("\n"):
        if line.startswith("//") or not line.strip():
            if cur_name is not None and line.strip():
                flush()
            pending.append(line)
            continue
        if line[:1] not in (" ", "\t", ""):
            name = None
            if line.startswith(("import ", "export ", "part ")):
                name = "directive:" + line.strip()
            else:
                for _, rx in DECL:
                    m = rx.match(line)
                    if m:
                        name = m.group(1)
                        break
            if name is not None:
                flush()
                cur_name, cur_lines = name, list(pending) + [line]
                pending = []
                continue
        if cur_name is None:
            pending.append(line)
        else:
            cur_lines.append(line)
    flush()
    return out, order


def code(text):
    lines = text.split("\n")
    while lines and (lines[0].startswith("//") or not lines[0].strip()):
        lines.pop(0)
    return "\n".join(lines).strip("\n")


def map_entries(text):
    out = {}
    for m in ENTRY.finditer(text):
        depth, i = 0, text.find("{", m.start())
        while i < len(text):
            if text[i] == "{":
                depth += 1
            elif text[i] == "}":
                depth -= 1
                if depth == 0:
                    end = i + 1
                    while end < len(text) and text[end] in ", \n":
                        end += 1
                    out[m.group(1)] = text[m.start():end].rstrip(",\n")
                    break
            i += 1
    return out


def block_text(text, record):
    begin, end = record["begin"], record["end"]
    i = text.find(begin)
    if i == -1:
        return None
    j = text.find(end, i)
    if j == -1:
        return None
    return text[i:j + len(end)]


def current_hashes(record, text):
    mode = record["mode"]
    if mode == "stamp":
        return {"expect": sha(text)}
    if mode == "block":
        region = block_text(text, record)
        return {"expect": None if region is None else sha(norm(region))}
    decls, order = declarations(text)
    if mode == "decl":
        return {"decls": {n: sha(norm(code(decls[n])))
                          for n in order if not n.startswith("directive:")}}
    body = decls.get(record["decl"])
    if body is None:
        return {"keys": {}}
    return {"keys": {k: sha(norm(v)) for k, v in map_entries(body).items()}}


def drift(record, text):
    current = current_hashes(record, text)
    mode = record["mode"]
    if mode in ("stamp", "block"):
        if record.get("expect") is None:
            return []
        if current["expect"] is None:
            return ["the marked region is gone"]
        return [] if record["expect"] == current["expect"] else ["the file changed"]
    field, label = ("decls", "declaration") if mode == "decl" else ("keys", "key")
    out = []
    for name, want in record.get(field, {}).items():
        have = current[field].get(name)
        if have is None:
            out.append("%s %s: removed" % (label, name))
        elif have != want:
            out.append("%s %s: changed" % (label, name))
    return out


def main(argv):
    app = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
    path = os.path.join(app, PIN)
    if not os.path.exists(path):
        # A guard that passes when it is not configured is not a guard: an app
        # with no pin would go green forever and nobody would notice the check
        # had never run. Exit 2 so "not pinned" cannot be mistaken for "clean".
        print("NOT PINNED: no %s in %s. Run kitsync.py init <app> --write in the "
              "engine checkout." % (PIN, app))
        return 2
    pin = json.load(open(path, encoding="utf-8"))
    bad = 0
    for rel, record in sorted(pin["files"].items()):
        target = os.path.join(app, rel)
        if not os.path.exists(target):
            if record.get("absent"):
                continue
            print("DRIFT  %s  the file is gone" % rel)
            bad += 1
            continue
        problems = drift(record, open(target, encoding="utf-8").read())
        if problems:
            print("DRIFT  %s" % rel)
            for problem in problems:
                print("         " + problem)
            bad += 1
        elif "--list" in argv:
            state = record.get("state", "match")
            print("ok     %-9s %s" % (state, rel))
    print("%d managed, %d drifted (kit %s)"
          % (len(pin["files"]), bad, pin["kit"]["sha"][:10]))
    return 1 if bad else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))

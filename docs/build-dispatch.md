# Dispatching a build on this repo

## What happened on 21 December 2026

Four release builds were cancelled here between 06:13 and 06:42: the runs created
at 06:19, 06:24, 06:33 and 06:40. Every one of them was triggered by the org
token identity our own agents dispatch with, and the pattern is cancel and
re-dispatch rather than failure:

- 06:24:30 a screenshot run and 06:24:31 a build run were cancelled in the same
  second, then both were dispatched again.
- The 06:40 build had its `checks` job pass at 06:42:05 while its `apk` job was
  cancelled mid-step, inside "Build release APK", at 06:42:37.
- `build.yml`'s concurrency group is `workflow-ref-event_name`, so a
  push-triggered run cannot cancel a `workflow_dispatch` run.
- The 06:40 run had no successor in that workflow, so nothing was waiting to
  replace it.

That rules out the innocent explanations. These were explicit cancels from our
own automation while an agent iterated on the screenshot pipeline, and the last
one left the repo with no build at all.

## The rule

Before dispatching anything here, check that no other agent is mid-pipeline on
this repo. Two dispatches on the same ref cancel each other silently through
`cancel-in-progress`, and an explicit cancel by another agent is invisible to the
agent whose build it was: neither side sees it, and the losing side reports a
build it believes it started.

If you have to re-dispatch, record it in the shared todo first, so the next agent
reads a dispatch in flight rather than discovering a cancellation later.

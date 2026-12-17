---
id: dcr-01ma28rm9er8
title: Flag Annotations whose lines changed since the Hand-off
status: open
type: feature
priority: 1
mode: afk
created: '2026-12-17T15:08:38.036060951Z'
updated: '2026-12-17T16:38:03.253998890Z'
parent: dcr-01ma28gnxmzg
acceptance:
- title: A handed-over Annotation whose line the agent edited is flagged as touched, and one whose line is the same is not, even when it moved
  done: false
- title: An edit in the middle of a range flags its Annotation
  done: false
- title: Unsent and settled Annotations are never flagged, nor are those on a file or the whole Review
  done: false
- title: The header counts touched Annotations
  done: false
- title: 'One test covers the whole exchange: annotate, copy, commit on the branch, move the tip, see what is new and touched, settle, add an Annotation, and copy only that one'
  done: false
- title: GLOSSARY gains Touched, and README describes the second pass from start to finish
  done: false
- title: eldev test -B, eldev lint and eldev compile are clean
  done: false
deps:
- dcr-01ma28rjej76
- dcr-01ma28rk9zxk
- dcr-01ma28rkvdbs
---

## Description

After the agent has worked, the reviewer wants to check first the Annotations it seems to have acted on.

### What to build

An Annotation that was handed over, is not settled, and whose lines have changed since is flagged as touched on its heading, and the header counts them. The reviewer still decides whether it is done.

### Decisions

- Point 10 of the spec's implementation decisions.
- An Annotation is touched when the text it was anchored on is no longer at its Placement, or when a line in its range is new since the Hand-off. An orphaned one that was handed over is touched.
- It is derived and never persisted. It is shown beside the Anchor state, which keeps its meaning: an Annotation can be fresh by its context and still touched.
- Annotations on a file or on the whole Review are never touched.
- This ticket completes the spec, so it carries the test of the whole exchange.

Settled by the user in the revu /iris session (2026-12-17T16:37Z, "Aprove all five"), approving the glossary entries G1-G5 under "Glossary entries" on /home/jonasrodrigues/wikis/revu/mandates/2026-12-17-land-review-again-epic-report.md:

- Add this entry (G4) to `GLOSSARY.md`'s `## Language` list, directly after the **New since the Hand-off** entry, since a Touched Annotation is one whose lines are new since the Hand-off. The text is approved verbatim, without the indent:

    ~~~markdown
    **Touched**:
    A handed-over, unsettled Annotation whose lines have changed since the
    Hand-off. Derived, never persisted.
    _Avoid_: Stale, outdated, moved (an Anchor state)
    ~~~

The whole spec is the parent epic, dcr-01ma28gnxmzg.

---
id: dcr-01ma28rkvdbs
title: Settle an Annotation with S
status: open
type: feature
priority: 1
mode: afk
created: '2026-12-17T15:08:37.608771878Z'
updated: '2026-12-17T15:08:37.608771878Z'
parent: dcr-01ma28gnxmzg
acceptance:
- title: S on an Annotation folds and dims it, S again restores it, and both survive a reload
  done: false
- title: Settled Annotations are in neither W, with or without a prefix argument, nor E, nor the revdiff copy
  done: false
- title: The header counts settled Annotations, and does not count them as waiting to be handed over
  done: false
- title: S away from an Annotation says so and changes nothing
  done: false
- title: A settled Annotation can be unfolded and read
  done: false
- title: With the Sidecar changed on disk, S refuses under the write guard
  done: false
- title: S is in both maps and the palette
  done: false
- title: GLOSSARY gains Settled, ADR-0006, ADR-0007 and ADR-0010 are amended, and README and CHANGELOG describe it
  done: false
- title: eldev test -B, eldev lint and eldev compile are clean
  done: false
deps:
- dcr-01ma28rjwcfb
---

## Description

The agent's answers stay in its chat, so a Review never learns that an Annotation is dealt with, and they pile up.

### What to build

S settles the Annotation at point, and S again undoes it. A settled Annotation is folded and dimmed, left out of every copy and Export, and counted in the header.

### Decisions

- Point 10 of the spec's implementation decisions, without touched, which is a later ticket.
- Settled is an optional field on the Annotation. The schema stays at 1.
- revu never settles anything itself. A Reply still means answered, and does not settle.
- W with a prefix argument copies every unsettled Annotation. E and the revdiff copy leave settled ones out too.
- An Annotation settled before it was ever copied is not copied. Unsettling it makes it unsent again only if it was never sent.
- This changes ADR-0007, which chose no resolved flag because a Reply was the answered signal. Amend it here.
- S is bound in the canonical map, in evil's normal and motion states, and in the palette.

The whole spec is the parent epic, dcr-01ma28gnxmzg.

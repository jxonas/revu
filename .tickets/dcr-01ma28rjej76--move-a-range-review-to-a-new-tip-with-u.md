---
id: dcr-01ma28rjej76
title: Move a range Review to a new tip with u
status: open
type: feature
priority: 1
mode: afk
created: '2026-12-17T15:08:36.169036788Z'
updated: '2026-12-17T15:08:36.169036788Z'
parent: dcr-01ma28gnxmzg
acceptance:
- title: After a commit on feature, u on a main..feature Review shows the new diff with its Annotations re-located and the marks on unchanged hunks still holding
  done: false
- title: u works the same after the tip was amended
  done: false
- title: u on a..b asks for the tip, offers HEAD, and renames the Review to a..c with its Sidecar, Export and buffer
  done: false
- title: A Review the reviewer named keeps its name, and so does one with no typed record
  done: false
- title: A prefix argument asks for a tip on a followed head too
  done: false
- title: u says so and changes nothing when the tip has not moved, when the Source is not a range, and when the new tip differs from the base by nothing
  done: false
- title: u refuses when another Review already has the new name, naming it, and leaves both as they were
  done: false
- title: With the Sidecar changed on disk, u refuses under the write guard
  done: false
- title: The header's notice is gone after the move
  done: false
- title: u is in both maps and the palette, ADR-0005 and ADR-0010 are amended, and README and CHANGELOG describe it
  done: false
- title: eldev test -B, eldev lint and eldev compile are clean
  done: false
deps:
- dcr-01ma28rj6ss2
- dcr-01ma28rjac5d
---

## Description

When the agent moves the tip, the reviewer has to start a new, empty Review to see the result.

### What to build

u moves a range Review to a new tip and keeps its Annotations and Reviewed marks. Annotations are re-located against the new tip, and marks hold on hunks whose content did not change.

- **Followed head that has moved:** u goes to where the name points now, without a prompt.
- **Fixed head, or a Sidecar with no typed record:** u asks for the tip and offers HEAD.
- **Prefix argument:** u asks for a tip on any range.

### Decisions

- Point 3 of the spec's implementation decisions. Only this command moves the tip, and the base never moves.
- The new diff is taken before anything is written, so a refusal leaves the Review, its files and its buffer as they were.
- A Review still called by the name derived from what was typed takes the name derived from its new ends, and its files and buffer follow. So main..feature keeps its name, and a..b becomes a..c. A name the reviewer chose is kept, as is the name of a Review with no typed record.
- The typed record is updated to the new tip as it was given.
- u is bound in the canonical map, in evil's normal and motion states, and in the palette.

The whole spec is the parent epic, dcr-01ma28gnxmzg.

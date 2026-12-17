---
id: dcr-01ma28rjac5d
title: Say in the header when a range's tip has moved
status: open
type: feature
priority: 1
mode: afk
created: '2026-12-17T15:08:36.044710422Z'
updated: '2026-12-17T15:08:36.044710422Z'
parent: dcr-01ma28gnxmzg
acceptance:
- title: After a commit on feature, reloading or reopening a main..feature Review shows in the header that feature has moved and by how many commits
  done: false
- title: After an amend of the tip, the header says it was rewritten
  done: false
- title: A name that no longer resolves gives no notice and no error
  done: false
- title: A range typed as commit ids, and a Sidecar with no typed record, show no notice and open as they do today
  done: false
- title: Opening a range whose Sidecar predates the typed record is not treated as a parted Source
  done: false
- title: A render that is not an open or a reload runs no git command for the notice
  done: false
- title: ADR-0005 is amended, and README and CHANGELOG describe the notice
  done: false
- title: eldev test -B, eldev lint and eldev compile are clean
  done: false
---

## Description

A Review of main..feature stays on the commit it recorded. Today only the echo area says that feature has moved on, and only when the Review is opened again.

### What to build

A range Review remembers its Revisions as the reviewer typed them, and its header says when the head's name now points at another commit: how many commits ahead it is, or that it was rewritten when the recorded head is not its ancestor.

### Decisions

- Points 2 and 4 of the spec's implementation decisions. The range Source gains an optional record of its base and head as typed. The schema stays at 1.
- The typed record identifies nothing. Comparing a recorded Source with a caller's ignores it, or every older Sidecar would look parted from its own Source.
- A head is followed when what was typed is a name, and fixed when it is a commit id, abbreviated or whole. A fixed head, and a Sidecar with no typed record, get no notice.
- The lookup happens on open and on reload and is remembered between renders.
- Reload and reopening still never move the Review.

The whole spec is the parent epic, dcr-01ma28gnxmzg.

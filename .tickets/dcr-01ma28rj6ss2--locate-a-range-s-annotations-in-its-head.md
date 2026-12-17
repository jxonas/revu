---
id: dcr-01ma28rj6ss2
title: Locate a range's Annotations in its head
status: open
type: bug
priority: 1
mode: afk
created: '2026-12-17T15:08:35.928953898Z'
updated: '2026-12-17T15:08:35.928953898Z'
parent: dcr-01ma28gnxmzg
acceptance:
- title: With another branch checked out and lines shifted above the Target, a range Annotation is drawn on its line as fresh and exported with the head's line number
  done: false
- title: An Annotation on a file that is in the range's head but not on disk is not orphaned
  done: false
- title: RET on a range's Source line, and on an Annotation, lands on that line in the file on disk when it has shifted there, and follows a rename
  done: false
- title: RET says so and stays put when the line is not in the file on disk
  done: false
- title: Placement and visiting in worktree, staged, patch and plain-file Reviews are unchanged, and their tests pass unedited
  done: false
- title: ADR-0003, ADR-0004 and ADR-0006 are amended and CHANGELOG records the fix
  done: false
- title: eldev test -B, eldev lint and eldev compile are clean
  done: false
---

## Description

A range Review locates its Annotations in the files on disk. With another branch checked out, an Annotation made on line 40 was drawn under the file heading as moved and exported as line 43. RET on a range line opens the file on disk at the head's line number, which is the wrong line as soon as the two differ.

### What to build

A range Review reads its content from its own head, whatever is checked out. For a range Source, a path's current content is its blob at the recorded head, and Path resolution compares base with head. Removed lines still re-locate in the base blob. Worktree, staged, patch and plain-file Sources do not change.

Visiting is the exception, because it opens the file on disk. RET takes the line as it is in the head and re-locates it into the file on disk with the existing Anchor search, following a rename. When it finds nothing it says so and leaves point where it is.

### Decisions

- This is point 1 of the spec's implementation decisions. Every consumer of a Placement gets it without knowing about it, the revdiff Export included.
- It reverses ADR-0004 for ranges, which asks about the worktree on purpose, and narrows ADR-0003 and ADR-0006: for a range, "today" is its head. Amend all three here.

The whole spec is the parent epic, dcr-01ma28gnxmzg.

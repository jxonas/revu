---
id: dcr-01ma2dwswkgz
title: Locate a staged Review's Annotations in the index
status: open
type: bug
priority: 3
mode: afk
created: '2026-12-17T16:38:17.735292356Z'
updated: '2026-12-17T16:38:17.735292356Z'
tags:
- needs-triage
links:
- dcr-01ma28rj6ss2
- dcr-01ma28gnxmzg
---

## Description

A staged Review locates its Annotations in the files on disk. Its Anchors are taken in the index (`revu-annotate--head-content`), but its Placements are read from the worktree, so once the worktree drifts from what was staged, an Annotation can be drawn as moved or orphaned and exported with the disk's line number. It is the same fault dcr-01ma28rj6ss2 fixed for ranges (revu@9921d60). That ticket's spec point 1 kept staged Sources unchanged on purpose, so this was left out of it.

### What to build

A staged Review reads its current content from the index, whatever the worktree holds, as a range now reads its head. Visiting still opens the file on disk, re-locating the index's line there as RET does for a range.

### Where to look

- `revu-annotate--content-of` and `revu-annotate-locate-on-disk` in revu-annotate.el: a range reads its head blob, and every other Source reads the disk.
- `revu-diff-resolve-paths` in revu-diff.el: a staged Source compares `<base>` against the disk.
- The class sweep on dcr-01ma28rj6ss2, whose "out" list names staged current content.

Whether Path resolution for a staged Review should compare with the index, and what ADR-0003, ADR-0004 and ADR-0006 then say, is for triage to settle.

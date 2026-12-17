---
id: dcr-01ma28rj6ss2
title: Locate a range's Annotations in its head
status: open
type: bug
priority: 1
mode: afk
created: '2026-12-17T15:08:35.928953898Z'
updated: '2026-12-17T16:10:45.378908872Z'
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

Settled by the user in the revu /iris session (2026-12-17T16:09Z, "all as recommended"), approving the ADR amendment drafts and the answers on /home/jonasrodrigues/wikis/revu/mandates/2026-12-17-land-review-again-epic-report.md:

- Add this amendment to `docs/adr/0003-annotation-record-and-anchor-model.md`, as a new section at the end, after "every git Source records a base". The text is approved verbatim; the comment line names the target and is not part of the ADR:

    ~~~markdown
    <!-- docs/adr/0003-annotation-record-and-anchor-model.md, a new section at the end, after "every git Source records a base" -->
    ## Amendment: a range is located in its head

    A range's Anchor is taken in its head, `git show <head>:<path>`, but it was
    located in the file on disk, as every git Source's was. The two are the same
    file only while the head is checked out. With another branch on disk, an
    Annotation made on line 40 was drawn as `moved` and exported as line 43.

    So for a range Source the current content of a path is its blob at the
    recorded head, and the disk takes no part. A removed line still re-locates in
    the base blob. Every other Source is located as before. Every consumer of a
    Placement gets this without asking for it: the render, the header's figures
    and the Export.

    Visiting is the one consumer that wants the disk, because it opens the file
    there. `RET` takes the line as the head has it and re-locates it in the file
    on disk with the same Anchor search, following a rename. When the search finds
    nothing it says so and stays put, rather than land on the head's line number
    in a file that does not hold that line.
    ~~~

- Add this amendment to `docs/adr/0004-re-anchoring-across-renames-and-deleted-paths.md`, as a new section at the end. The text is approved verbatim; the comment line names the target and is not part of the ADR:

    ~~~markdown
    <!-- docs/adr/0004-re-anchoring-across-renames-and-deleted-paths.md, a new section at the end -->
    ## Amendment: a range resolves its paths between its base and its head

    The decision above asks about `<base>..worktree` for every git Source, and for
    a range it did so on purpose: the question was what became of a path by now.
    But a range's head is the content the reviewer read and annotated, and the
    disk may hold another branch, where a file the head holds can be missing.

    So a range resolves a path by comparing its base with its head. A path is
    missing when the head does not hold it, and `git diff -M --name-status <base>
    <head>` says whether it was renamed or deleted. A file the head holds and the
    disk does not keeps its Annotations. The worktree, staged and plain-file
    Sources still ask the disk, and a patch still asks nothing.
    ~~~

- Add this amendment to `docs/adr/0006-revdiff-export-renders-the-resolved-present.md`, as a new section at the end. The text is approved verbatim; the comment line names the target and is not part of the ADR:

    ~~~markdown
    <!-- docs/adr/0006-revdiff-export-renders-the-resolved-present.md, a new section at the end -->
    ## Amendment: for a range, today is its head

    "Paths and line numbers are today's" meant the files on disk, for every
    Source. For a range, today is now its head (ADR-0003's amendment): the head is
    what the reviewer read, and with another branch checked out, the disk's line
    number sent the agent to the wrong line. Every other Source exports as before.
    ~~~

- Also amend the RET bullet of `docs/adr/0010-keymap-and-first-party-evil-bindings.md` with exactly this sentence: "For a range, the line is re-located in the file on disk (ADR-0003's amendment)."

The whole spec is the parent epic, dcr-01ma28gnxmzg.


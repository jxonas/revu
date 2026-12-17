---
id: dcr-01ma2dwswkgz
title: Locate a staged Review's Annotations in the index
status: closed
type: bug
priority: 3
mode: afk
created: '2026-12-17T16:38:17.735292356Z'
updated: '2026-12-17T21:50:39.929388854Z'
closed: '2026-12-17T21:50:39.929388854Z'
links:
- dcr-01ma28rj6ss2
- dcr-01ma28gnxmzg
tags:
- settled
acceptance:
- title: With two unstaged lines put in above a staged line, its Annotation is fresh on the index's line 2 and the revdiff Export writes `## beta.txt:2 (+)`
  done: true
- title: A file the index holds and the disk lacks keeps its staged Annotations fresh
  done: true
- title: A path `git rm --cached` took out of the index resolves `deleted` and its Annotation is orphaned, though the disk still holds the line
  done: true
- title: An Annotation on a path the index holds as intent-to-add, or on a conflicted path, is orphaned with its path `present`, and nothing signals
  done: true
- title: '`RET` on a staged line or a staged Annotation lands on the shifted line in the file on disk, follows a rename after `git add -N`, says the file is gone after a plain `mv`, and stays put with a message when the line is not on disk'
  done: true
- title: ADR-0003, ADR-0004 and ADR-0006 carry the staged amendments, ADR-0010's RET bullet is replaced and CHANGELOG's Fixed has the entry, each as quoted under Decisions
  done: true
- title: '`eldev compile`, `eldev lint` and `eldev test -B` are clean'
  done: true
---

## Description



A staged Review locates its Annotations in the files on disk. Its Anchors are taken in the index (`revu-annotate--head-content`), but its Placements are read from the worktree, so once the worktree drifts from what was staged, an Annotation can be drawn as moved or orphaned and exported with the disk's line number. It is the same fault dcr-01ma28rj6ss2 fixed for ranges (revu@9921d60). That ticket's spec point 1 kept staged Sources unchanged on purpose, so this was left out of it.

### What to build

A staged Review reads its current content from the index, whatever the worktree holds, as a range now reads its head. Visiting still opens the file on disk, re-locating the index's line there as RET does for a range.

### Where to look

- `revu-annotate--content-of` and `revu-annotate-locate-on-disk` in revu-annotate.el: a range reads its head blob, and every other Source reads the disk.
- `revu-diff-resolve-paths` in revu-diff.el: a staged Source compares `<base>` against the disk.
- The class sweep on dcr-01ma28rj6ss2, whose "out" list names staged current content.

Out:
- After `git restore --staged` the Annotation is re-found on HEAD's line as `fresh` by the ladder's context rung: existing behaviour, not this fix (implementation note 9).
- A conflicted path has no one content in the index, so its line Annotations stay orphaned until it is resolved and staged: a test, no code (note 6).
- The revdiff Export, `E`, sends the index's line number, which is wrong for an agent working in a worktree with unstaged lines above: the accepted cost the ADR-0006 amendment below records.

### Decisions

Option (a): a staged Review compares with the index throughout. The user chose it by answering "as recommended" at 2026-12-17T21:30Z, in the revu /iris session, which approved the texts below as written. They were checked against 477c7b1.

Every quoted block below is indented by 4 spaces instead of fenced, because knot ends a section at a "##" line even inside a code fence. A lander strips that indent when copying the text into the ADR, ADR-0010 or the CHANGELOG.

#### ADR-0003 amendment

Target: docs/adr/0003-annotation-record-and-anchor-model.md, a new section at the end, after "a range is located in its head".

    ## Amendment: a staged Review is located in the index

    A staged Review's Anchor is taken in the index, `git show :<path>`, but it was
    located in the file on disk. The two are the same file only while the worktree
    holds what was staged. With two lines put in above the Target and left
    unstaged, an Annotation made on line 2 was drawn under its file's heading as
    `moved` and exported as line 4, and one on a file deleted or moved on disk but
    still staged was orphaned.

    So a staged Source is located as a range is, with the index in place of the
    head: the current content of a path is its blob in the index, and the disk
    takes no part. A removed line still re-locates in the base blob. This narrows
    the range amendment's "Every other Source is located as before": a range and a
    staged Source are located in their own content, the worktree and plain-file
    Sources on disk, and a patch anchors in nothing.

    Visiting still opens the file on disk. `RET` takes the line as the index has it
    and re-locates it in the file on disk with the same Anchor search. To find the
    file it compares the index with the disk: a path the disk lacks is followed to
    the name `git diff -M --name-status`, the index against the worktree, gives it.
    git sees a rename there only when the new name is in the index too, as after
    `git add -N`; a file moved with a plain `mv` reads as deleted, and `RET` says the
    file is gone. When the search finds nothing it says so and stays put.

#### ADR-0004 amendment

Target: docs/adr/0004-re-anchoring-across-renames-and-deleted-paths.md, a new section at the end, after "a range resolves its paths between its base and its head".

    ## Amendment: a staged Review resolves its paths between its base and the index

    A staged Review read the index, not the disk, so asking the disk what became of
    a path resolved a file deleted or moved on disk but still staged as `deleted`,
    and orphaned its Annotations. So a staged Review resolves a path by comparing
    its base with the index, as a range compares its base with its head. A path is
    missing when `git ls-files --cached` does not list it, and `git diff -M
    --name-status --cached <base>` says whether it was renamed or deleted. A file
    the index holds and the disk does not keeps its Annotations, and a file the
    disk holds and the index does not, after `git rm --cached`, is `deleted`.

    This narrows the range amendment's last sentence: the worktree and plain-file
    Sources still ask the disk, and a patch still asks nothing. It also narrows the
    Consequences' "one extra git call on load, only when a path is missing from the
    worktree": that holds for the worktree Source. A range and a staged Source pay
    one git call on every load that has an annotated path, `git ls-tree` for a range
    and `git ls-files` for a staged Source, to learn what is missing, and the rename
    call only when something is.

#### ADR-0006 amendment

Target: docs/adr/0006-revdiff-export-renders-the-resolved-present.md, a new section at the end, after "for a range, today is its head".

    ## Amendment: for a staged Review, today is the index

    "The consumer of an Export acts on today's files" sent the line numbers of the
    files on disk. For a staged Review that sentence no longer decides the number:
    the Export gives the line as the index has it (ADR-0003's staged amendment).
    A staged diff numbers its added and context lines in the new file, which is
    the index, under the numbering rule ADR-0003 takes from revdiff. So the index's
    number is the one the diff on screen shows beside the Annotation, and the one
    revdiff's own `--staged` review gives the same line.

    The cost is known and accepted. With unstaged lines put in above a Target, the
    file on disk holds the line that many lines further down, and the revdiff
    Export, `E` and the revdiff copy, carries only a path and a number and quotes
    nothing, so it sends an agent working in the worktree to the wrong line. The
    chat Export, `W`, quotes each line, so an agent handed that one can find the
    line by its text.

    This narrows the range amendment's "Every other Source exports as before": a
    range exports its head's numbers and a staged Review the index's, the worktree
    and plain-file Sources export the disk's, and a patch exports the lines its
    Annotations were recorded on.

#### ADR-0010 bullet replacement

In the RET bullet of docs/adr/0010-keymap-and-first-party-evil-bindings.md, replace

    For a range, the line is re-located in the file on disk (ADR-0003's amendment).

with

    For a range or a staged Review, the line is re-located in the file on disk (ADR-0003's amendments "a range is located in its head" and "a staged Review is located in the index").

#### GLOSSARY

No change. Placement and Path resolution are defined at load time without naming a Source kind, as for the range fix (9921d60 left GLOSSARY.md unchanged).

#### CHANGELOG (### Fixed)

- A staged Review locates its Annotations in the index, not in the files
      on disk. With unstaged lines above a staged line, an Annotation was
      drawn under its file's heading as moved and exported with the disk's
      line number, and one on a file deleted or moved on disk was orphaned.
      `RET` re-locates the line in the file on disk and stays put when it is
      not there.

#### Implementation notes

1. Current content. `revu-annotate--current-content` (revu-annotate.el:136-144) returns `revu-annotate--head-content` for a staged Source as for a range. head-content already reads the disk for the worktree and plain-file Sources, so the function can become head-content for every Source; the kind test goes.

2. Path resolution. `revu-diff--name-status-arguments` (revu-diff.el:379-389): `("staged" (and base (list "--cached" base)))`; the worktree branch keeps `(and base (list base))`. `revu-diff--missing-paths` (409-424): a staged Source holds what `git ls-files -z --cached -- <paths>` lists (one call, through `revu-diff--call`, as the range branch uses `ls-tree`).

3. RET for staged (M2). The range branch of `revu-annotate-locate-on-disk` (revu-annotate.el:165-169) resolves against `(revu-source-worktree head)`, which asks `git diff -M --name-status <head>`, head against the worktree. Staged has no head, and a worktree Source with a nil base cannot stand in: `revu-diff--name-status-arguments` returns nil for it, and nil means "ask nothing" (`revu-diff--renames` runs git only `when arguments`). The index-against-disk question is the argument list `("--")`, that is `git diff -M --name-status --`: non-nil, so it runs, and with no Revision git compares the index with the worktree. Shape: `revu-diff--renames` takes an argument list instead of a Source (its caller in `revu-diff-resolve-paths` passes `(revu-diff--name-status-arguments source)`), and a new `revu-diff-resolve-on-disk (root paths)` takes missing as `file-exists-p` and renames from `("--")`. The staged branch of locate-on-disk calls it; the head content it re-locates from is `revu-annotate--head-content`, the index blob. Checked in a scratch repository: after `git mv a b; mv b c`, `git diff -M --name-status --` gives `D b`; after `git add -N c` it gives `R100 b c`.

4. L3, intent-to-add. `git add -N c` puts c in the index as the empty blob: `git ls-files --cached` lists it and `git show :c` prints nothing (checked). `git diff --cached` does not show such a file, so no line Annotation is made on it in a staged Review; one made earlier resolves `present` and its line Annotations orphan against empty content. That is honest (nothing is staged for the file) and needs no code; add a test that it orphans and does not signal.

5. L4, `git rm --cached`. Test: annotate `+beta two staged`, run `git rm --cached beta.txt` (the file stays on disk), reload: the path resolves `deleted` (ls-files does not list it; `diff --cached <base>` names D) and the Annotation is orphaned, though the disk still holds the line.

6. L5, unmerged index. During a conflict `git ls-files --cached` lists the path once per stage, and `git show :<path>` fails ("in the index, but not at stage 0"; checked), so revu-diff-show-file returns nil and the path's line Annotations orphan while it resolves `present`. `git diff --cached` shows the path as `* Unmerged path` with no lines, so no Anchor is taken there and the same gap in Anchor taking (revu-annotate.el:82) is not reachable for a line Target. What the fix should do: nothing in code. The index holds no one content for the path until the conflict is resolved, and reading stage 2 or the disk would locate against a side the reviewer did not stage. Annotations come back on their own once it is resolved and staged. Add a test that an Annotation on a conflicted path is orphaned, its path `present`, and nothing signals.

7. L7, stale docstrings: revu-annotate.el:136-144 and 152-161 (range only); revu-diff.el:381-384 ("`<base>..worktree' for the worktree and staged Sources") and 440-442 (range paragraph of `revu-diff-resolve-paths`), 409-412 (`--missing-paths`); revu-keymap.el:106-112 and 131-139 (range wording), 153-159 (`revu-visit`: "a range line the file on disk does not hold"). Each becomes "a range or staged" and cites the staged amendment.

8. Tests, the staged twins of 9921d60's: Placement fresh and Export `## beta.txt:2 (+)` with two unstaged lines put in above; a file the index holds and the disk lacks keeps its Annotations; RET on an Annotation and RET on a Source line (the `revu-target` branch of `revu-visit`, revu-keymap.el:164-169) land on the shifted disk line; RET stays put with the message when the line is not on disk; a staged rename followed after `git add -N`. The prototype ran the existing 459 tests unchanged and green, so no current test pins the on-disk behaviour.

9. After `git restore --staged` the index holds HEAD's line where the staged one was; the context rung re-finds the Annotation on that line as `fresh` (the ladder's existing behaviour, revu-anchor.el:187-192). Not part of this fix.

The merge-conflict case (note 6) gets a test and no code.

#### Class sweep

Class: every load-time or visit-time read of what a git Source's path holds today that asks the disk when the Source's diff was taken from other content (a range's head, a staged Review's index).

Searches at f1d1d50, with each hit's outcome:

- `rg -n 'file-content|file-regular-p|file-exists-p|insert-file-contents|find-file-noselect' --glob '*.el' --glob '!test/**'`:
  - `revu-annotate--current-content` (revu-annotate.el): **in**, note 1.
  - `revu-annotate-locate-on-disk` (revu-annotate.el): **in**, note 3.
  - `revu-diff--missing-paths` (revu-diff.el): **in**, note 2.
  - `revu-annotate--head-content` (revu-annotate.el): **out**, it already reads the index for a staged Source; it is where Anchors are taken.
  - `revu-visit--file` (revu-keymap.el): **in**, through locate-on-disk; docstring per note 7.
  - `revu--file-content` (revu.el:396, 463): **out**, it reads a plain-file Source, whose content is the disk.
  - revu.el:534, 549, 754, 899, 1226, revu-sidecar.el, revu-since.el:382, revu-export.el:306, revu-diff.el:348, 374: **out**, each reads a Sidecar, an Export, the ignore list or a temporary index, not a Source's path.
- `rg -n '"range"' --glob '*.el' --glob '!test/**'` (every branch a range fix could have added):
  - revu-diff.el `revu-diff--name-status-arguments`: **in**, note 2.
  - revu.el:292 `revu--look-up-moved` and :638 the move-the-tip command: **out**, a staged Review has no head to move.
  - revu.el:816 `revu--parted`: **out**, its docstring records that a staged Source never parts.
  - revu.el:311, 455, revu-record.el, revu-chat.el:71, 108, revu-export.el:150, revu-annotate.el:248: **out**, Target-kind or description branches; the Export and chat Export take the Placement's line, so they follow note 1 with no change.
- `rg -n 'located-content|content-of' revu-chat.el revu-annotate.el`: the chat Export's quote and `revu-annotate--touched-p` read the content a Placement was located in, through `revu-annotate--content-of`: **in** by consequence, no change.
- Reviewed marks (revu-reviewed.el) digest diff hunks, and the Hand-off comparison (revu-since.el) compares diffs: **out**, both read `git diff --cached` output, not the disk.

Mechanism: the default, the staged branch at each site. The class-wide mechanism, one "content this Source's diff is taken from" reader that every Placement and Path resolution goes through, is what note 1 makes `revu-annotate--head-content` for current content; no further adoption is proposed.

Door sweep: none. The slice adds no rule that refuses or allows anything; it changes where a staged Review reads its content.

#### Trial

Trial at f1d1d503f75644c943c9ec76d7bc0fac395f62f3 in a scratch worktree, removed after. Patch: /tmp/refine-dcr-01ma2dwswkgz-trial.patch, base f1d1d503f75644c943c9ec76d7bc0fac395f62f3, 11 files (revu-annotate.el, revu-diff.el, revu-keymap.el, the three test files, ADR-0003, -0004, -0006, -0010, CHANGELOG.md); `git apply --check` and apply on a clean checkout of the base, then `eldev compile`, were clean.

- Code as notes 1-3 and 7: `revu-annotate--current-content` is `revu-annotate--head-content`; `revu-diff--renames` takes an argument list; a shared `revu-diff--resolution` builds the alist for `revu-diff-resolve-paths` and the new `revu-diff-resolve-on-disk`; `revu-diff--missing-paths` lists the index with `ls-files -z --cached`.
- Ten new tests, eight red at the base and green after: Placement fresh at line 2 and Export `## beta.txt:2 (+)` with two unstaged lines above; a file the index holds and the disk lacks stays fresh; `git rm --cached` resolves `deleted` and orphans; intent-to-add resolves `present` and orphans; a conflicted path (`UU`) resolves `present` and orphans, nothing signals; RET on a staged line lands on line 4; RET follows a rename after `git add -N`; RET stays put when the line is not on disk. Two pass at the base and guard behaviour the fix must keep: RET on a staged Annotation lands on line 4, and RET after a plain `mv` says the file is gone.
- `eldev compile` clean, `eldev lint` "Linters have no complaints" (one doc-linter hit, a docstring line opening with `(`, fixed in the trial), `eldev test -B` 476 of 476 (466 at the base, all unchanged and green). The `\\='` grep shows only the existing plural possessive in revu-record.el.

- Reconciled at f1d1d503f75644c943c9ec76d7bc0fac395f62f3.

## Notes

**2026-12-17T21:50:39.929388854Z**

A staged Review reads its current content and resolves its paths in the index (git ls-files --cached, git diff -M --name-status --cached <base>); RET re-locates the index's line in the file on disk through the new revu-diff-resolve-on-disk (index against worktree). Ten tests for the staged twins of the range fix; ADR-0003, -0004, -0006 amendments, ADR-0010 RET bullet and CHANGELOG Fixed entry as approved. eldev compile, lint and test -B (476/476) clean.

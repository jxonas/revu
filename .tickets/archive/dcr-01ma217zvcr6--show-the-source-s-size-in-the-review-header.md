---
id: dcr-01ma217zvcr6
title: Show the Source's size in the Review header
status: closed
type: feature
priority: 2
mode: afk
created: '2026-12-17T12:57:12.812643270Z'
updated: '2026-12-17T13:09:00.374115858Z'
closed: '2026-12-17T13:09:00.374115858Z'
acceptance:
- title: 'A diff Review header shows Files: (total and non-zero status breakdown) and Lines: (+N −M, diff faces) between Source/Narrowing and Annotations'
  done: true
- title: Counts come from the parsed hunks; files with no hunks count as changed with 0 lines; a patch Source works
  done: true
- title: A plain-file Review shows neither line
  done: true
- title: While Ignored paths are hidden, Files, Lines and the Reviewed figures (read, total, stale) leave them out; toggling them shown counts them in
  done: true
- title: 'The Ignored line carries the hidden paths'' line share: N paths hidden (+X −Y), with the Annotations warning kept'
  done: true
- title: Hide-reviewed and annotated-only change no header figure; the Annotations line still counts the whole Review
  done: true
- title: README and CHANGELOG describe the new lines and the Reviewed change; eldev test -B, lint and compile are clean
  done: true
---

## Description

The header of a diff Review shows the Source's size, in files and lines, next to how much of it has been reviewed. While Ignored paths are hidden, they are left out of every size and progress figure, and the Ignored line shows their share.

- New header lines go between Source (or Narrowing) and Annotations:
  `Files:     38 changed (32 modified · 3 added · 1 deleted · 2 renamed)`
  `Lines:     +1204 −312`
  The status breakdown adds up to the total and leaves out any status with a count of zero, using the same " · " separator as the Annotations line. A rename with edits counts only as `renamed`.
- Counts come from the parsed hunks (added and removed Origins), not from `git diff --shortstat`, so a patch Source works too. A file with no hunks (binary, a pure rename, a mode change) still counts as a changed file with 0 lines.
- `+N` is drawn in `diff-added` and `−N` in `diff-removed`. The file count has no face.
- A plain-file Source has no Files or Lines line.
- While Ignored paths are hidden, they are out of Files, Lines **and** Reviewed. The Reviewed hunk total, the reviewed count and the stale count all leave them out. Today `revu.el` passes every file (`revu--files`) to the Reviewed figure, so the total includes Ignored hunks the reviewer never means to read. That is a fix to existing behaviour.
- The Ignored line adds the line share of the hidden paths: `23 paths hidden (+9120 −40), 2 with Annotations`. After `revu-ignore-toggle` the hidden paths count like any other path, and the Ignored line goes away, as it does today.
- Hide-reviewed and annotated-only change no figure: they are views of progress, not of what the review is about. Rewrite the docstring of `revu-render--header-reviewed` to say why Ignored is the exception.
- The Annotations line still counts the whole Review. Annotations on Ignored paths are still exported, and the Ignored line already flags them.

### Decisions

- The size figure is computed in `revu-diff.el` as `revu-diff-size` over a list of `revu-diff-file`s, returning the file count per status and the added and removed line totals. It is a pure function of the parse, beside the structs it reads.
- `revu-header` gains a `size` slot: nil for a plain-file Source, so the render draws neither line. Its `ignored` slot grows the hidden paths' added and removed lines.
- `revu--header` in `revu.el` decides which files count: `revu--files` minus the hidden Ignored paths. It passes those files to both `revu-diff-size` and `revu-reviewed-totals`, and passes the hidden files to the Ignored figure.
- Status order in the breakdown is modified, added, deleted, renamed. The minus sign is U+2212 as the ticket writes it.
- Class sweep:
  - Class: every header figure computed over the buffer's whole file list while Ignored paths are hidden.
  - Searches: `rg -n "revu--files" revu*.el`; `rg -n "revu-reviewed-totals" .`.
  - Mechanism: `revu--header` passes the counted files in place of `revu--files`. Class-wide alternative, for information only: none needed, since the header assembly is the one entry point.
  - `revu.el` `:reviewed (revu--header-reviewed review revu--files source)`: **in**.
  - `revu.el` `revu-render-diff revu--files ...`: **out**. The render already leaves hidden paths out through `keep-p`.
  - `revu-reviewed.el` `revu-reviewed-toggle` `(files revu--files)`: **out**. It marks what point is on and draws no figure.
  - `revu-ignore.el` `revu-ignore-paths`: **out**. It has to match every file to find the Ignored ones.
  - Annotations figures (kinds, answered, orphaned): **out**. The ticket keeps the Annotations line over the whole Review.

## Notes

**2026-12-17T13:09:00.374115858Z**

The diff Review header gains Files (total with a non-zero status breakdown) and Lines (+N −M in the diff faces), counted from the parse by revu-diff-size, so a patch has them and a file with no hunks counts with 0 lines; a plain file has neither. While Ignored paths are hidden, revu--header splits them off once (revu-ignore-split) and leaves them out of Files, Lines and Reviewed (read, total, stale); the Ignored line carries their line share. Hide-reviewed and annotated-only change no figure, the Annotations line still counts the whole Review. README gains a header section, CHANGELOG an Added and a Fixed entry.

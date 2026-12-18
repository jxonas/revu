# Changelog

All notable changes to this project are documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

### Added

- Every prompt that asks for a Revision completes: the base and head of
  `revu-diff-range`, the tip a range Review moves to, and the Revision of
  `revu-diff-since` and `revu-diff-commit`. Each offers `HEAD` and the
  local branches and tags, and still takes any other Revision as typed.
  At the base prompt each end of a range completes on its own, so
  `main..fea` completes to `main..feature`.
- `c` shows only what changed since the Hand-off: it hides every hunk
  unchanged since then, and `c` again shows them. A hunk that holds an
  unsettled Annotation stays, and a file with nothing left to show
  is hidden whole. It is a view like the other filters: it belongs to
  the buffer, is never saved, changes no figure in the header and
  combines with them. Before the first Hand-off it says there is nothing
  to compare with. It is `c` in evil's normal and motion states too, and
  in the palette.
- After a Hand-off, an Annotation that was handed over, is not settled,
  and whose lines have changed since is touched: its heading says
  `touched` beside its Anchor state, and the header counts it. Its lines
  have changed when its text is no longer on its line, a line in its
  range is new since the Hand-off, or it is orphaned. An Annotation whose
  line only moved is not touched, and neither is one on a file or on the
  whole Review. Only the reviewer settles: touched does not settle.
  README describes the second pass from start to finish.
- After a Hand-off, a worktree, staged or range Review marks what is new
  since: a bar in front of each line the diff at the Hand-off did not
  have, `new` or `changed` on the heading of each hunk new or changed
  since, and a `Hand-off` line in the header counting the changed, new
  and gone hunks. `W` keeps the diff on screen in `.revu/hand-offs/`, beside the
  Sidecar, and only the next `W` replaces it, so `revu-reload` and `u`
  keep comparing with the same one. `revu-rename` moves it and
  `revu-discard` deletes it. When the kept diff is missing or
  unreadable, revu says so once and opens the Review without the
  comparison.
- `S` settles the Annotation at point, and `S` again unsettles it. A
  settled Annotation is drawn folded and dimmed, and `TAB` still opens
  it. It is left out of every copy and Export: `W` with or without a
  prefix argument, `E` and the revdiff copy. The header counts settled
  Annotations, and does not count them as not handed over. Only the
  reviewer settles, and a Reply does not. The Sidecar gains the optional
  `settled` on an Annotation, and the contract an agent is handed tells
  it not to set or clear it; the schema stays at 1. It is `S` in evil's
  normal and motion states too, and in the palette.
- `W` copies the Annotations not yet handed over for an agent's chat:
  the Source and the commit read, then each Annotation numbered, with
  its Kind and the lines it is about quoted, Annotations on the Review as
  a whole first. That copy is the Hand-off: it marks what it copied as
  sent, so the next `W` copies only what was added or edited since, and
  an edited Annotation keeps its number. `C-u W` copies every
  Annotation. The buffer shows each number beside the Kind, a deleted
  number is never given again, and the header counts the Annotations not
  yet handed over. The Sidecar gains the optional `number` and `sent` on
  an Annotation and `handed_off` and `next_number` on the Review; the
  schema stays at 1.
- `u` moves a range Review to a new tip and keeps its Annotations and
  Reviewed marks. A head typed as a name follows it without a prompt; a
  head typed as a commit id, a Review saved before the typed record, and
  a prefix argument ask for the tip and offer `HEAD`. A Review still
  under the name derived from what was typed is renamed after its new
  ends, with its Sidecar, Export and buffer; a name the reviewer chose,
  and the name of a Review saved before the typed record, are kept. It is
  `u` in evil's normal and motion states too, and in the palette.
- The header of a range Review says when the name typed as its head has
  moved: a `Head` line counts the commits it is ahead, or says it was
  rewritten after an amend or a rebase. It is looked up on open and on
  `revu-reload`, and the Review stays on the commit it recorded. A range
  typed as commit ids gets no notice. The Sidecar's range Source records
  its Revisions as typed, in an optional `typed` object; the schema
  stays at 1.
- `revu-diff-commit` reviews one commit against its first parent, as the
  Review of the range `parent..commit` named in abbreviated commit ids.
  It is `d c` in the palette, and refuses a root commit. The magit Bridge
  now opens a commit through it, so both reach the same Review.
- `revu-diff-range` takes a range at its first prompt, `main..feature`
  or `main...feature`, and skips the head prompt. Three dots review from
  the merge-base, as the magit Bridge does, and an end left out is HEAD.
- A Review of a diff hides the paths the repository's `.review/ignore`
  matches, legu's ignore list in gitignore syntax. The header counts the
  hidden paths and the ones among them with Annotations, `i` in the
  palette shows them again, and `revu-hide-ignored` turns the default off.
  The Sidecar and the Export still hold every path.
- The header of a diff Review says how big the change is: `Files` counts
  the changed files with a breakdown by status, and `Lines` the lines
  added and removed. The Ignored line adds the lines its hidden paths
  add and remove.

### Changed

- `W` no longer puts the revdiff markdown on the kill ring.
  `revu-export-kill` still does, from `w` in the palette only, and `E`
  is unchanged.

### Fixed

- A staged Review locates its Annotations in the index, not in the files
  on disk. With unstaged lines above a staged line, an Annotation was
  drawn under its file's heading as moved and exported with the disk's
  line number, and one on a file deleted or moved on disk was orphaned.
  `RET` re-locates the line in the file on disk and stays put when it is
  not there.
- A Sidecar whose Source `base`, `head` or `path`, or whose
  `updated`, is not a string is refused on load and on reload, naming
  the field. A number or a JSON null in one of those, or a missing one,
  made reload, a resume or the chat Export fail inside git or a string
  function, and an `updated` that was not a string made `revu-open`
  fail for every Review.
- A Sidecar in which two Annotations share an id is refused on load and
  on reload, naming both. `W`, `e`, `S` and deleting act on an
  Annotation by its id, so an agent that copied one and kept its id lost
  at least one of the two bodies when any of those acted on either.
- `C-u E` on a Review with nothing to export no longer deletes the
  file you named. Only an Export at the default destination,
  `.revu/exports/<review>.md`, is deleted.
- A range Review locates its Annotations in its head, not in the files
  on disk. With another branch checked out, an Annotation was drawn as
  moved and exported with the disk's line number, and one on a file the
  disk lacked was orphaned. `RET` on a range re-locates the line in the
  file on disk, following a rename, and stays put when it is not there.
- While Ignored paths are hidden, `Reviewed` leaves them out, as
  `Files` and `Lines` do. The hunk total used to count the hunks on
  paths the ignore list says are not worth reading, so it could not
  reach its end without them.
- A malformed Sidecar is refused with the right line and column on
  Emacs 29 and 31 as well as 30. Each signals `json-parse-error` with
  differently shaped data, so the place is now counted from the offset,
  which all three put last.

## [0.1.0] - 2026-09-10

### Added

- Review buffers built on `magit-section` for the worktree against HEAD or
  any revision, the index, a revision range, a unified diff in a buffer,
  and a plain file.
- Annotations of three Kinds, `question`, `change` and `note`, on a line,
  a range, a hunk, a file or the Review as a whole.
- Anchors that re-locate an Annotation after the file changes, shown as
  `fresh`, `moved` or `orphaned`, and followed across renames and deleted
  paths.
- Reviewed marks on hunks and files, tied to a digest of the content they
  were taken over, with render filters to hide what is reviewed or show
  only what is annotated.
- The Sidecar: one JSON file per Review under `.revu/reviews/`, written
  atomically on every change, with a write guard against a file an agent
  changed since it was read and a deliberate `revu-force-write` past it.
- Round trip with agents: an agent answers a `question` by writing a reply
  into the Sidecar and may append Annotations of its own; `revu-reload`
  shows both.
- Export as revdiff markdown to `.revu/exports/`, or onto the kill ring,
  with the path and its contract an agent writes under.
- Reviews resumed by name derived from their Source, with `revu-open`,
  `revu-rename` and `revu-discard`.
- A canonical keymap on top of `magit-section`, first-party evil bindings,
  and a `revu-dispatch` transient palette.
- `revu-magit-mode`, experimental: a switch on the `magit-diff` transient
  that routes magit's diff commands into a Review.

[Unreleased]: https://github.com/jxonas/revu/compare/v0.1.0...HEAD
[0.1.0]: https://github.com/jxonas/revu/releases/tag/v0.1.0

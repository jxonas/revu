---
id: dcr-01ma28rjej76
title: Move a range Review to a new tip with u
status: closed
type: feature
priority: 1
mode: afk
created: '2026-12-17T15:08:36.169036788Z'
updated: '2026-12-17T17:10:27.392485532Z'
closed: '2026-12-17T17:10:27.392485532Z'
parent: dcr-01ma28gnxmzg
acceptance:
- title: After a commit on feature, u on a main..feature Review shows the new diff with its Annotations re-located and the marks on unchanged hunks still holding
  done: true
- title: u works the same after the tip was amended
  done: true
- title: u on a..b asks for the tip, offers HEAD, and renames the Review to a..c with its Sidecar, Export and buffer
  done: true
- title: A Review the reviewer named keeps its name, and so does one with no typed record
  done: true
- title: A prefix argument asks for a tip on a followed head too
  done: true
- title: u says so and changes nothing when the tip has not moved, when the Source is not a range, and when the new tip differs from the base by nothing
  done: true
- title: u refuses when another Review already has the new name, naming it, and leaves both as they were
  done: true
- title: With the Sidecar changed on disk, u refuses under the write guard
  done: true
- title: The header's notice is gone after the move
  done: true
- title: u is in both maps and the palette, ADR-0005 and ADR-0010 are amended, and README and CHANGELOG describe it
  done: true
- title: eldev test -B, eldev lint and eldev compile are clean
  done: true
deps:
- dcr-01ma28rj6ss2
- dcr-01ma28rjac5d
links:
- dcr-01ma2cap2epj
tags:
- settled
---

## Description

When the agent moves the tip, the reviewer has to start a new, empty Review to see the result. Today a range Review stays on the commit it recorded through reload and reopening; the header's `Head` line (dcr-01ma28rjac5d) only says that the name has moved.

### What to build

u moves a range Review to a new tip and keeps its Annotations and Reviewed marks. Annotations are re-located against the new tip, and marks hold on hunks whose content did not change.

- **Followed head that has moved:** u goes to where the name points now, without a prompt.
- **Fixed head, or a Sidecar with no typed record:** u asks for the tip and offers HEAD.
- **Prefix argument:** u asks for a tip on any range.

Out:
- Moving the base, including re-taking a merge-base after a rebase: the epic's Out of Scope.
- A file the branch added and the agent then renamed: its Annotations orphan after u; dcr-01ma2cap2epj, linked.
- The Hand-off's saved diff file: it does not exist yet; dcr-01ma28rjwcfb adds it and story 49 makes rename and discard take it along, which u reaches through the same file move.
- Whether a range Review reads as its Source's scratch bucket (`revu-review-scratch-name-p`, the header's scratch flag and the open prompt's "(scratch)"): unchanged; u decides its own name from the typed record, as the approved text says.
- A Review with no typed record gains none on u: nothing says how its base was typed, and the code writes the typed record only where `revu-diff-range` builds a Source.
- Moving the tip is not a Hand-off (epic point 3); there is no Hand-off yet.
- A range typed with `HEAD` as its head (the head prompt's offer, or an end left out of `A..`) is followed, so a plain u moves it to whatever is checked out, without a prompt: the approved rule for a followed head, and dcr-01ma28rjac5d's Out line that a typed `HEAD` is a name.
- Only the literal answer `HEAD` at the u prompt is recorded as a commit, as the approved Decision says of accepting the offer; another spelling (`@`, `HEAD^0`, `HEAD~1`) is recorded as typed and followed.
- An agent given the Sidecar's path with `p` before a u that renames the Review writes to a path that no longer exists, as after `revu-rename` today; the echo names the new name.
- The Export moves with the Review and still holds what `E` last wrote, as after a reload; it is a snapshot written on `E`.
- A Review opened by `revu-diff-commit` (`parent..commit`, fixed) becomes a range of several commits on u, renamed `parent..<new>`: the approved `a..b` to `a..c` rule.

### Decisions

- Point 3 of the spec's implementation decisions. Only this command moves the tip, and the base never moves.
- The new diff is taken before anything is written, so a refusal leaves the Review, its files and its buffer as they were.
- A Review still called by the name derived from what was typed takes the name derived from its new ends, and its files and buffer follow. So main..feature keeps its name, and a..b becomes a..c. A name the reviewer chose is kept, as is the name of a Review with no typed record.
- The typed record is updated to the new tip as it was given.
- u is bound in the canonical map, in evil's normal and motion states, and in the palette.

Settled by the user in the revu /iris session (2026-12-17T16:09Z, "all as recommended"), approving the ADR amendment drafts and the answers on /home/jonasrodrigues/wikis/revu/mandates/2026-12-17-land-review-again-epic-report.md:

- Add this amendment to `docs/adr/0005-sidecar-schema-and-write-policy.md`, as a new section at the end, after the typed-record amendment. The text is approved verbatim; the comment line names the target and is not part of the ADR:

    ~~~markdown
    <!-- docs/adr/0005-sidecar-schema-and-write-policy.md, a new section at the end, after the typed-record amendment -->
    ## Amendment: `u` moves a range to a new tip, and nothing else does

    The record decides, and a Review does not move under its Annotations. That
    stands. What changes is that the reviewer can now change the record on
    purpose. A range Review lasts for the whole exchange with an agent, and the
    agent moves the tip. Starting a new Review for each pass left the Annotations
    and Reviewed marks behind in the old one. So one command, on `u`, moves a range
    Review to a new tip, and nothing else moves a tip: reload and reopening still
    read the record as it stands.

    A followed head that has moved goes where its name points now, with no prompt.
    A fixed head, or a Sidecar with no typed record, asks for the tip and offers
    `HEAD`. A prefix argument asks for the tip on any range, so work that changed
    branch can be followed. The base never moves. The typed record takes the new
    tip as it was given. Annotations re-locate against the new head, and a
    Reviewed mark holds wherever a hunk's content did not change, because the
    mark is a digest (ADR-0009).

    The new diff is taken before anything is written, so a refusal leaves the
    Review, its files and its buffer as they were. `u` refuses, and says why, for:
    a Source that is not a range, a tip that has not moved, a new tip that differs
    from the base by nothing, a new name another Review already has, and a
    Sidecar changed on disk (ADR-0007's write guard).

    The name follows the tip only when the reviewer never chose it. A Review still
    called by the name derived from what was typed takes the name derived from its
    new ends, and its files and buffer move as `revu-rename` moves them. So `a..b`
    becomes `a..c`, and `main..feature` keeps its name. A name the reviewer chose
    is kept, and so is the name of a Review with no typed record, since nothing
    says what was typed.
    ~~~

- Add this amendment to `docs/adr/0010-keymap-and-first-party-evil-bindings.md`, as a new section at the end. The text is approved verbatim; the comment line names the target and is not part of the ADR:

    ~~~markdown
    <!-- docs/adr/0010-keymap-and-first-party-evil-bindings.md, a new section at the end -->
    ## Amendment: `u` moves a range to its new tip

    Moving the tip (ADR-0005's amendment) is how every second pass starts, so it
    has a key and not only a place in the palette. `u` is bound in the canonical
    map, in normal and motion states, and in the palette. In evil, `u` is undo,
    which a read-only render has nothing for, and it is no motion, so the rule
    above lets the letter stand in both maps.
    ~~~

- When the reviewer accepts the offered HEAD at the u prompt, the tip is recorded as the commit it resolves to, abbreviated: a fixed head, so the Review is named a..<id>.
- Out of scope: after u, a file the branch added and the agent then renamed cannot be followed (`git diff -M --name-status <base> <head>` has no entry for a path the base lacks), so its Annotations orphan, as the worktree does today. It is a separate bug ticket linked to this one.

Assumed (carried by the approval above; the code's conventions decide):

- The command is `revu-move-tip` in `revu.el`, beside `revu-rename`, with an optional ASK argument that interactively is the prefix argument. `revu-rename`'s two file steps become shared helpers in `revu.el`: `revu--check-name-free` (the Sidecar and the Export under the new name, and a buffer already called `*revu: NEW*`, which may be another project's Review and would make `rename-buffer` fail after the files moved) and `revu--move-review-files` (move the Sidecar, and the Export when there is one); `revu-rename` calls both and behaves as it does today, except that it too now refuses a new name whose buffer already exists, before any file moves.
- `revu-record.el` gains `revu-review-move-tip` (REVIEW HEAD TYPED-HEAD NAME): it sets the Source's `head`, the typed record's `head` when the Source has a typed record, the name and `updated`, through `revu--put`, so every other Source field, an agent's included, keeps its place.
- The tip prompt is `revu--read-tip`, a `read-string` with `HEAD` as initial input, like `revu--read-head`. The literal answer `HEAD` is recorded as the abbreviated commit it resolves to (`revu--abbreviated-revision`); any other answer, `HEAD~1` included, is recorded as typed. A followed head reached without a prompt is never rewritten, so a range typed as `main..HEAD` still follows `HEAD`. A prefix argument on a followed head offers `HEAD` too, not the followed name: the prefix is there to name another tip, and the followed name is what plain u already goes to.
- Order: refuse a Source that is not a range; resolve the tip (`revu--resolve` refuses a name that names nothing); refuse a tip whose commit equals the recorded head resolved with the non-signalling `revu-diff-resolve-revision` (so a hand-abbreviated recorded head is the same commit, and a recorded head the repository no longer holds, after an amend and a gc, reads as moved); take and parse the diff from the recorded base commit (never the typed base, which may have moved) to the resolved tip commit, with the Narrowing; refuse an empty diff, naming the Narrowing as entry commands do; derive the name; refuse a taken name through `revu--check-review-name` and `revu--check-name-free` when the name changes; check the write guard; then move the files, write the Sidecar, rename the buffer, set `revu--files` and `revu--moved`, render, and echo "Moved OLD to SHORT", adding ", now called NEW" when the name changed. Every refusal is a `user-error`, or `revu-sidecar-changed` for the guard, before the first write.
- The name rule: the Review is still under its derived name when its name equals `revu-review-name-for-source` of a range Source built from the typed base and typed head with the Source's Narrowing; the new name is the same derivation with the new typed head. So a narrowed Review keeps its `--path` slug.
- The header's notice is set again from the written Source with `revu--look-up-moved`, so after a move to where the name points it is gone; the `revu--revisions` memo stays, since a Revision's description is immutable.
- A failure after the guard (a `rename-file` or the atomic write) is surfaced as the error itself and leaves what `revu-rename` leaves today; no rollback.
- Keys: `u` in `revu-mode-map`, `u` in `revu-keymap-bind-evil`'s normal and motion states, and `u` "move to a new tip" under "This Review" in `revu-dispatch`. The keymap Commentary and the evil docstring name it.
- README: a `u` row in the Keys table and a paragraph under "The header" after the `Head` paragraph. CHANGELOG: one entry under Unreleased/Added.
- Tests go through the command in a new `test/revu-move-tip-test.el`, on the fixture; a commit on feature that changes beta.txt is built in a scratch `GIT_INDEX_FILE` with `commit-tree` and `update-ref`, so the worktree, index and checked-out branch stay as they are. `test/revu-keymap-test.el` gains `u` in the canonical map, evil and palette lists.

Class sweep:

- Class: every command that moves a Review's files or changes the Source its Sidecar records, and every place that must follow such a change (the buffer name, the moved-tip memo, the keys).
- Searches: `rg -n "rename-file|delete-file|rename-buffer" revu*.el`; `rg -n "revu-source-range|revu-review-create" revu*.el`; `rg -n "revu--moved" revu*.el`; `rg -n "revu-export-file-name|revu-sidecar-file-name|revu-directory " revu*.el`; added by the design skeptic: `rg -n "revu-buffer-name|get-buffer" revu*.el`, `rg -n "write-region" revu*.el`, `rg -n "revu-sidecar-path|hand-off" revu*.el`, and the buffer-local memos (`rg -n "defvar-local" revu*.el`).
- Mechanism: the default fix is `revu-move-tip` reusing `revu-rename`'s file steps, extracted into shared helpers so the two cannot drift. Class-wide, for information: one helper that moves every file a Review owns, which is what the shared helper is; adopting it needs no new design.
- `revu.el` `revu-rename` (`rename-file` ×2, `rename-buffer`, the taken-name `dolist`): **in**, the shared helpers.
- `revu.el` `revu-discard` (`delete-file` ×2): **out**, it deletes and moves nothing; it names the same two files the helper moves.
- `revu-sidecar.el` `revu--sidecar-write-text` (temporary file rename): **out**, the atomic write u goes through unchanged.
- `revu-export.el` 295 and `revu-diff.el` 375 (`delete-file`): **out**, an Export's temporary and a scratch index; neither is a Review's file.
- `revu-record.el` `revu-source-range`, `revu-review-create` and `revu.el` `revu-diff-range`, `revu--open`: **out**, they build a new Source or Review; u changes an existing one through `revu-review-move-tip`.
- `revu--moved` in `revu--open` and `revu-reload`: **in** by the same rule, set again after the move.
- `revu-buffer-name` / `get-buffer-create` in `revu--open`, `rename-buffer` in `revu-rename`: **in**, a buffer under the new name is a taken name, checked in `revu--check-name-free`.
- `write-region` in `revu-export.el` (the Export written under the name on `E`): **out**, see Out; the file moves with the Review.
- `revu-sidecar-path` and the Export's path hand-off: **out**, see Out; a path handed to an agent is not tracked by any rename.
- `revu-ignore--memo`: **out**, keyed by `eq` on `revu--files`, which u replaces, so it resets itself. `revu--revisions`: **out**, keyed by full commit id. The magit-section fold memo: **out**, keyed by section value, and a hunk that did not change keeps its fold.
- `revu-sidecar-file-name`/`revu-export-file-name` callers (`revu--reviews`, `revu--read-review`, `revu-open`, `revu-discard`, `revu--open`): **out**, they read a name; none caches one u would leave stale.

Door sweep (u writes a new head, a typed head and possibly a new file name into the Sidecar store):

- Rule: u writes a new tip into a range Review's record, and moves its files to a derived name, only when the tip resolves, differs from the recorded head, gives a non-empty diff, the derived name is a valid name no other Review has, and the Sidecar is unchanged on disk.
- Doors: `u` in the canonical map, `u` in evil's normal and motion states, `u` in the palette, and `M-x revu-move-tip` / a Lisp call; all run the one function, so each refusal is tested once, through it.
- What the fix reads from input it does not control: the typed record in the Sidecar, which an agent may write; the reviewer's prompt answer. A typed head is passed to `git rev-parse --verify` as one argument (`revu--resolve`), never to a shell; a derived name is slugged (`revu--slug`) and checked by `revu--check-review-name`, so an agent-written typed head with `/` or `..` cannot file the Sidecar outside `reviews/`.
- Cost: one `rev-parse` for the tip, one for the recorded head, one `git diff` base..tip, and the open path's `--is-ancestor`/`rev-list` for the notice; one per keypress, bounded by git.
- 1, What revu trusts: nothing beyond two strings in the typed record and the commit git resolves. 2, Boundary: the Sidecar and the prompt into the record and the file name. 3, Where the check lives: `revu-move-tip`, before its first write, with the name checks shared with `revu-rename`. 4, Mechanism: a check, since the refusals depend on git's answer at the time of the keypress; the one-function door and the shared helpers make a second path impossible.
- Refused-case tests, in `test/revu-move-tip-test.el`: `revu-move-tip-refuses-a-source-that-is-not-a-range`, `revu-move-tip-says-so-when-the-tip-has-not-moved` (followed, and asked with the same commit), `revu-move-tip-refuses-a-tip-that-differs-from-the-base-by-nothing`, `revu-move-tip-refuses-a-name-another-review-has`, `revu-move-tip-refuses-under-the-write-guard`; each asserts the Sidecar text, the buffer name and the buffer text unchanged.

Upstream check: no third-party library workaround; does not apply.

Trial (2026-12-17, scratch worktree detached at e5f3fce, removed after):

- After a commit on feature changing beta.txt, `u` (through the key in `revu-mode-map`) shows `+beta two on feature`, the Annotation on alpha is `fresh`, `Reviewed: 1/2 hunks` (the mark on the unchanged alpha hunk holds), the name stays `main..feature`, the Sidecar's head is the new commit with the typed record `main`/`feature`, and the `Head` line is gone: pass (`revu-move-tip-follows-a-moved-name-and-keeps-what-was-done`).
- After an amend (`feature was rewritten`), u moves with no prompt: pass (`revu-move-tip-follows-a-rewritten-tip`). After an amend and `git reflog expire` plus `git gc --prune=now`, u still moves: pass (`revu-move-tip-follows-a-tip-whose-recorded-head-is-gone`).
- `revu-diff-commit "feature"` (`a..b` in short ids), annotated and exported, then u answering the new short id: buffer, Sidecar and Export renamed to `a..c`, the old files and buffer gone, typed head the short id, the Annotation carried: pass. Answering `HEAD` with HEAD on feature's new tip records the abbreviated commit and names the Review `a..<id>`: pass.
- A Review named `mine` keeps its name; a Sidecar stripped of its typed record asks, keeps `main..feature` and gains no typed record: pass.
- `C-u u` on `main..feature` answering `elsewhere` moves to it and renames to `main..elsewhere`: pass.
- Refusals, each with the Sidecar text, buffer name and buffer text unchanged: tip not moved (plain, and asked with the same commit), a worktree Source, a tip equal to the base, a name another Review has (the message names it, the other Sidecar untouched), a buffer already under the new name, and the Sidecar changed on disk (`revu-sidecar-changed`): pass.
- Keys: `u` in the canonical map, in the evil block and in the palette (`test/revu-keymap-test.el` extended): pass.
- ADR-0005 and ADR-0010 amendments appended verbatim (checked byte for byte against the quoted text), README Keys row and paragraph, CHANGELOG entry written.
- `eldev compile`: no warnings. `eldev test -B`: 397 tests, 397 as expected. `eldev lint`: no complaints (one checkdoc "imperative" false positive on the command's first docstring line was reworded).
- Design skeptic: 2026-12-17, 8 findings, each folded into the slice or the Out list (the lost recorded head, the buffer-name collision, the recorded base, the prefix offer, the `HEAD` spellings, the path handed to an agent, the stale Export, the `revu-diff-commit` range; plus four class-sweep searches).
- Trial patch: `/tmp/refine-dcr-01ma28rjej76-trial.patch` (applies at e5f3fce with `git apply --check`).

The whole spec is the parent epic, dcr-01ma28gnxmzg.

## Notes

**2026-12-17T17:06:51.631503070Z**

proposed amendment (cold skeptic, landing): with a prefix argument, 'not moved' compares only the commit, so C-u u to another name at the recorded commit (git branch other feature; C-u u other on main..feature) is refused and the Review cannot switch to following a new branch until it gains a commit. Option: under ASK, treat the tip as moved when the typed head differs, (or (not ask) (equal typed-head (revu-source-typed-head source))). Code kept to the Decision's order as written; every criterion met.

**2026-12-17T17:10:27.392485532Z**

u moves a range Review to a new tip (revu-move-tip), keeping Annotations and Reviewed marks; renames a Review still under its derived name, with its Sidecar, Export and buffer; revu-rename shares the name and file-move helpers and now refuses a taken buffer name. ADR-0005 and ADR-0010 amended, README and CHANGELOG updated.

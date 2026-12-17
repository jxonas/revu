---
id: dcr-01ma28rk9zxk
title: Mark what is new since the Hand-off
status: closed
type: feature
priority: 1
mode: afk
created: '2026-12-17T15:08:37.050311660Z'
updated: '2026-12-17T18:04:45.809957629Z'
closed: '2026-12-17T18:04:45.809957629Z'
parent: dcr-01ma28gnxmzg
acceptance:
- title: A line edited inside a hunk after W is marked new and its hunk says changed, while the other lines of that hunk are unmarked
  done: true
- title: A hunk that only shifted in the file is unchanged, and one that lost lines is changed
  done: true
- title: The header counts changed, new and gone hunks, and says nothing of this before the first Hand-off
  done: true
- title: Two hunks merged into one, repeated identical lines, a renamed file and an untracked file are compared as decided
  done: true
- title: It works in worktree, staged and range Reviews, and survives several reloads and closing and reopening the Review
  done: true
- title: A missing or unreadable saved diff is said once and the Review opens without a comparison
  done: true
- title: Rename moves the saved diff and discard deletes it
  done: true
- title: With the Sidecar changed on disk, W refuses and the saved diff is as it was
  done: true
- title: Annotating, visiting and copying on a marked line work as on any other
  done: true
- title: The render cost test covers a Review with a Hand-off through the real render
  done: true
- title: GLOSSARY gains New since the Hand-off, ADR-0005 is amended, and README and CHANGELOG describe it
  done: true
- title: eldev test -B, eldev lint and eldev compile are clean
  done: true
- title: A patch or plain-file Review keeps no diff and shows no comparison
  done: true
- title: The Hand-off count leaves out the hidden Ignored paths of the diff on screen, and a rename onto a name whose kept diff is still there is refused
  done: true
- title: An edit to a context line between two changes marks only that line, and a rename staged after the Hand-off keeps the lines it had
  done: true
deps:
- dcr-01ma28rjwcfb
tags:
- settled
---

## Description

When an agent's work comes in, every updated hunk is shown whole. The reviewer has to find by eye which lines changed since the pass they already did. Today W records the Hand-off in the Sidecar (numbers, sent marks, `handed_off`) but keeps no diff, so nothing can be compared with it.

### What to build

W also keeps the diff the reviewer was looking at. From then on a worktree, staged or range Review marks each line that diff did not have, says on each hunk's heading whether it is new or changed, and counts changed, new and gone hunks on a `Hand-off` line of the header. It needs no Reviewed marks. Reload and u keep comparing with the same Hand-off; only the next W replaces the kept diff. Rename moves the kept diff and discard deletes it. A missing or unreadable kept diff is said once, and the Review opens without a comparison.

Out:
- Drawing gone hunks, a history of Hand-offs, and a comparison for patch and plain-file Reviews: out of scope in the spec.
- The c filter (dcr-01ma28rm2745), touched Annotations (dcr-01ma28rm9er8), word-level changes (dcr-01ma292aasgv) and dimming moved code (dcr-01ma292agxmv): their own slices, which wait for this one.
- A file with no hunks (a binary file, a pure rename, a mode change) has no line or hunk to mark or count, so its change since the Hand-off is not shown. How c counts it is dcr-01ma28rm2745's decision.
- A Review handed off before this lands has `handed_off` and no kept diff: each buffer opened on it says once that there is nothing to compare with, until its next W. "Once" is per buffer: a new buffer or a new Emacs says it again. That is the approved missing-diff behaviour.
- A Sidecar write that fails after the kept diff was written leaves the new diff beside the old `handed_off`, and the next comparison is with the new diff. The approved order writes the diff first.
- A gone hunk of an Ignored path that is no longer in the diff is counted: the hidden paths are read off the diff on screen, as the Ignored line reads them.
- The kept diff leaves out what the parser does not keep: the `index` line, the real file modes and the "No newline at end of file" note. The status lines the parser does read are written, with a placeholder mode (`new file mode 100644`, `deleted file mode 100644`, `rename from`/`rename to`). The comparison reads nothing it leaves out.
- Text an agent or a person writes into the kept diff is read like any diff: text that parses to no file is unreadable, and any other text is compared as written. Whoever can write `.revu/` can already write the Sidecar.
- Once one comparison has filled 4,000,000 alignment-table cells in all (about 2000 by 2000 changed lines of one Origin), what is left is aligned greedily. That keeps the order of both diffs but can mark more lines new than the longest alignment would. It is a bound on cost, measured below.
- A rename git detects only once both sides are staged, after a Hand-off that had the file as deleted and untracked, marks no line but reads `changed` on its heading: the deleted file at the Hand-off lost the lines the rename keeps. That is the approved hunk rule.
- Once every Annotation of a Review is settled (dcr-01ma28rkvdbs), W has nothing to copy, so there is no Hand-off and the kept diff stays as it was. That is the approved rule: with nothing to copy there is no Hand-off.

### Decisions

- Points 6 to 9 of the spec's implementation decisions, for the saved diff and what is new; the c filter of point 9 is dcr-01ma28rm2745.
- The unified diff text is saved as it was shown, one file per Review, in a directory of its own under .revu and not in the Sidecar. Each Hand-off overwrites it. It is written after the guard and before the Sidecar. Rename and discard take it along. Patch and plain-file Reviews save none.
- The saved text goes through the existing parser. Files are paired by path, following a rename through the old path. Within a file, the added and removed lines of the two diffs are aligned in order by Origin and text. Context lines and line numbers take no part.
- A line with no partner is new. A hunk is new when none of its changed lines has a partner. It is changed when some do and some do not, or when an old hunk it shares a partner with has lost lines. Otherwise it is unchanged. An old hunk with no partners is gone: counted, not drawn.
- The comparison is made when the Source or the saved diff changes and kept between renders. Files whose diff is the same skip the alignment.
- The marker does not rest on colour alone and changes neither the line's text nor its Target. The state on the heading is independent of the Reviewed glyph.
- Only a Hand-off resets the comparison. Reload and a change of tip do not.

Settled by the user in the revu /iris session (2026-12-17T16:09Z, "all as recommended"), approving the ADR amendment drafts and the answers on /home/jonasrodrigues/wikis/revu/mandates/2026-12-17-land-review-again-epic-report.md:

- Add this amendment to `docs/adr/0005-sidecar-schema-and-write-policy.md`, as a new section at the end. The text is approved verbatim; the comment line names the target and is not part of the ADR:

    ~~~markdown
    <!-- docs/adr/0005-sidecar-schema-and-write-policy.md, a new section at the end -->
    ## Amendment: a Hand-off keeps the diff it was made on, beside the Sidecar

    To show what is new since the Hand-off (ADR-0006's amendment), a Review needs
    the diff as the reviewer saw it at that moment. The Sidecar is the wrong place
    for it: agents read the Sidecar, and a diff can be large. So each Hand-off
    writes the unified diff text, as it was shown, to one file per Review. The
    file sits in a directory of its own under `.revu/`, named for the glossary
    noun as `reviews/` and `exports/` are. Each Hand-off overwrites it, and no
    history is kept. It is written after the write guard and before the Sidecar.
    Every command that moves or deletes a Review's Sidecar moves or deletes this
    file too. A patch or plain-file Review saves none. The `/.revu/` exclusion of
    the untracked-files amendment already keeps it out of a worktree Review.

    What is new is derived, never persisted, as Anchor state is. The saved text
    goes through the same parser as the Source. Files are paired by path, following
    a rename, and their added and removed lines are aligned in order by Origin and
    text. Only a Hand-off replaces the saved diff. Reload and a move of the tip
    compare with the diff already saved, so any number of passes keep comparing
    with what was handed over. A missing or unreadable saved diff means there is
    nothing to compare with, and revu says so once.
    ~~~

- The saved-diff directory is `.revu/hand-offs/`.

Settled by the user in the revu /iris session (2026-12-17T16:37Z, "Aprove all five"), approving the glossary entries G1-G5 under "Glossary entries" on /home/jonasrodrigues/wikis/revu/mandates/2026-12-17-land-review-again-epic-report.md:

- Append this sentence (G2) to the **Hand-off** entry in `GLOSSARY.md`, as its own line after "Each Annotation copied is marked as sent and keeps the number it was given." and before the `_Avoid_` line. The text is approved verbatim:

    ~~~markdown
    The Review keeps the diff as it was then.
    ~~~

- Add this entry (G2) to `GLOSSARY.md`'s `## Language` list, directly after the **Hand-off** entry, since it is defined by it. The text is approved verbatim, without the indent:

    ~~~markdown
    **New since the Hand-off**:
    Said of a line, or of the hunk holding it, that the diff at the Hand-off did
    not have. Derived, never persisted.
    _Avoid_: Changed, fresh (an Anchor state)
    ~~~

Assumed (carried by the approvals above; the code's conventions decide):

- What is kept is `revu-diff-text` of `revu--files`, the parsed Source the buffer drew, written back as unified diff text in `revu-diff.el` beside the parser, so that `revu-diff-parse` reads it back as the same files. It is the diff as it was shown at the Hand-off, even when the disk has moved on since the last reload, and it needs no raw text carried beside `revu--files` through the seven places that read a Source.
- The file is `.revu/hand-offs/<name>.diff`. `revu.el` owns `revu-hand-offs-directory-name` and `revu-hand-off-file-name` beside the Sidecar and Export names, and `revu-hand-off-keeps-diff-p`, true for worktree, staged and range Sources. It is written atomically through the Sidecar's writer, made public as `revu-sidecar-write-text` (temporary file in the same directory, mode 600, rename).
- A new module `revu-since.el` owns the comparison: `revu-since-compare` (old and new parsed diffs to a `revu-since`), `revu-since-line-new-p`, `revu-since-hunk-state`, `revu-since-counts` (with the paths to leave out) and `revu-since-read` (the kept file to parsed files, or `missing` / `unreadable`). Depth: four questions over one value; the alignment, pairing and hunk rules stay inside. `revu-render.el` requires it to read the value and derives nothing.
- Alignment: removed lines are aligned only with removed lines and added lines only with added lines, by their text, so a hunk git regrouped (all its `-` lines before its `+` lines, after an edit to a context line between two changes) keeps every partner. The runs both sides share at either end are paired first, so a file whose lines are the same on both sides is paired by that pass alone, with no table. The middle is a longest common subsequence by the textbook table while the comparison's budget of `revu-since-table-limit` (4,000,000 cells, across all files) lasts; past it each new line takes the first old line with its key after the last one taken, through a key-to-positions index, so every position is looked at once.
- Pairing, per Origin: a file's removed lines are aligned with the old file that has the same old path (else the same path), and its added lines with the old file that has the same path (else its old path). A file of the old diff gives its lines of one Origin to one file only. A rename staged or unstaged since the Hand-off still finds its lines.
- A hunk's state waits until every file is aligned, since an old hunk can lend lines to two files; an old hunk none of whose changed lines found a partner is gone, counted under the path it had.
- The buffer keeps the comparison in `revu--since`, made by `revu--compare` in `revu--open`, `revu-reload`, `revu-move-tip` and `revu-hand-off`. It is nil before the first Hand-off (`handed_off` absent) and for a patch or plain file, whatever file lies under `hand-offs/`. `revu-render` passes it to `revu-render-diff` as a new last optional argument, and its counts to the header.
- The kept diff is read literally and decoded as UTF-8, as the Sidecar is (`revu-since-read`), so it reads back as the text that was written.
- The mark is a `line-prefix` text property: `revu-render-new-glyph` (U+258E LEFT ONE QUARTER BLOCK) in the face `revu-new-since` (inheriting `diff-indicator-added`) on a new line, and one space on every other source line of a compared Review, so lines stay aligned. No line carries a prefix while there is nothing to compare with. The line's text and its `revu-target` are unchanged. `revu-mode` sets a buffer-local `filter-buffer-substring-function` that drops `line-prefix`, so a line copied with `M-w` or evil's `y` yanks without the mark.
- A hunk heading gains the word `new` or `changed` after the `@@` text and before the Reviewed badge, in `revu-new-since`; an unchanged hunk gets no word. File headings get none.
- The header gains a `Hand-off` line after `Reviewed`: `N hunk(s): C changed · W new · G gone`, each zero part left out, or `no hunk changed`. It counts over the Source less the hidden Ignored paths, as every other figure does. `revu-header` gains a `since` slot.
- Said once: `revu--compare` returns the notice the first time a buffer meets a missing ("No diff was kept at the last Hand-off of NAME; nothing to compare with until the next one") or unreadable ("The diff kept at the last Hand-off of NAME cannot be read (FILE); …") kept diff, and a buffer-local flag keeps it from being said again until a kept diff reads. `revu--open` says it after the resume echo, so the echo does not cover it; reload and u append it to their own message. A kept file that is empty is the diff of nothing; one with text that parses to no file is unreadable.
- Order of a Hand-off, failures: the Placements, numbering and text are computed with no side effect; then `revu-sidecar-ensure-unchanged` (a refusal writes nothing, the kept diff included); then the kept diff (a write error signals and leaves the Sidecar and the kill ring alone); then `revu-sidecar-write`; then `revu--compare`, `revu-render` and `kill-new`. With nothing to copy nothing is written and the kept diff stands.
- Rename and u's rename move the kept diff in `revu--move-review-files` beside the Export, and `revu--check-name-free` refuses a name whose kept diff is still there, as it does for an Export. Discard deletes it with the Export.
- The render cost test's synthetic lines now open with their Origin (`+` or space), as a parsed diff's do, so the synthetic Source reads back from its text.
- Tests: `test/revu-since-test.el` through the entry commands; `test/revu-render-cost-test.el` gains a Review with a real Hand-off.

Class sweep:

- Class: every command that moves or deletes a Review's files; every place that reads a Source into the buffer (each must remake the comparison); every place a Hand-off happens; every Source kind; every header figure counted over the Source; every list of what lives under `.revu/`.
- Searches: `rg -n "rename-file|delete-file" revu*.el`, `rg -n "setq revu--files|revu--files files" revu*.el`, `rg -n "revu-review-hand-off" revu*.el`, `rg -n '"(worktree|staged|range|file|patch)"' revu.el revu-chat.el`, `rg -n "revu-ignore-split|counted" revu.el`, `rg -n "exports/|reviews/" README.md revu*.el docs CONTRIBUTING.md`.
- Mechanism: the change at each site. Class-wide mechanism, for information: one function that sets `revu--files` and remakes the comparison together; not adopted, as the three sites already differ in what else they set.
- `revu--move-review-files` (rename, and u's rename): **in**, moves the kept diff. `revu--check-name-free`: **in**, refuses a name whose kept diff is there. `revu-discard`: **in**, deletes it.
- `revu-sidecar.el` temporary-file rename and delete, `revu-diff.el` throwaway index delete, `revu-export.el` Export delete: **out**, they move or delete no Review's files.
- `revu--open`, `revu-reload`, `revu-move-tip` setting `revu--files`: **in**, each remakes the comparison. `revu-hand-off`: **in**, remakes it after keeping the diff.
- Worktree, staged, range Sources: **in**. Patch and plain-file Sources: **out**, the approved text saves none, and a stale file under `hand-offs/` is never read for them.
- Header figures: the `Hand-off` count leaves out the hidden Ignored paths, **in**, as `Files`, `Lines` and `Reviewed` do.
- `revu.el` commentary naming `reviews/` and `exports/`: **in**, names `hand-offs/`. Prose that lists a Review's files as "the Sidecar and the Export" (`rg -n "Sidecar and (its )?Export|Sidecar, Export" revu*.el test`): the `revu-chat.el` commentary on the order of a Hand-off, the docstrings of `revu--check-name-free`, `revu--move-review-files`, `revu-rename`, `revu-move-tip` and `revu-discard`, and `revu-diff--untracked-exclude`: **in**, each names the kept diff. `test/revu-untracked-test.el`'s test that a Review never lists its own files: **in**, it also writes `.revu/hand-offs/worktree.diff`.
- Copying text out of the buffer (`rg -n "filter-buffer-substring|yank-excluded" revu*.el`, no hits): **in**, the buffer-local filter above. README's Sidecar section (`.revu/reviews/`) and the `E` section (`.revu/exports/`): **out**, each names one file of its own subject; the new README section names `.revu/hand-offs/`. ADR-0002, ADR-0005's earlier amendments and ADR-0006: **out**, the approved amendment is where the kept diff is recorded. CONTRIBUTING.md (`.revu/reviews/`): **out**, it is about the Sidecar.
- `revu-diff--untracked-exclude` (`/.revu/`): **out**, it already keeps `hand-offs/` out of a worktree Review, as the approved text says.

Door sweep (W gains a second write behind the write guard, and the kept diff is a new file revu reads back):

- Rules: W writes neither the kept diff nor the Sidecar when the Sidecar changed on disk since revu read it. A kept diff that is missing or does not parse to a diff gives no comparison and is said once.
- Doors: `revu-hand-off` (the one writer); `revu--compare` from `revu--open` (every entry command and `revu-open`), `revu-reload`, `revu-move-tip` and `revu-hand-off` (the readers); `revu-rename`, `revu-move-tip` and `revu-discard` (move and delete, each behind `revu-sidecar-ensure-unchanged`).
- Class sweep: the class sweep above.
- Untrusted input the fix reads: the kept diff under `.revu/hand-offs/`, which any process that can write `.revu/` can change.
- Cost: one file read and one parse per open, reload, u and W, and the alignment: linear in the changed lines where the two diffs share their ends, at most 4,000,000 table cells for the whole comparison, and linear past that (measured in the trial). The render looks each line up in a hash table and costs what it did (measured, and held by the render cost test).
- What revu trusts: nothing about the kept diff but that it parses; a file that parses to no diff is unreadable.
- Boundary: the file under `.revu/hand-offs/` into the comparison.
- Where the check lives: `revu-since-read`, and the write guard in `revu-hand-off` before the kept diff is written.
- Mechanism: the one read path, through the same parser as the Source, and the one write path behind the guard; a check, because a diff text has no schema to hold.
- Refused-case tests: `revu-since-w-refuses-and-keeps-the-diff-when-the-sidecar-changed` (no kept diff written before the first Hand-off; the kept diff's bytes unchanged after a later refusal) and `revu-since-says-once-when-the-kept-diff-is-missing-or-unreadable`.

Upstream check: no third-party library workaround; does not apply.

Trial (2026-12-17, scratch worktree detached at 761f9b2, then the patch re-applied with `git apply -3` on 11cb560 after dcr-01ma28rkvdbs landed, both removed after):

- A line added inside a read hunk after W is the only line marked, its hunk heading ends in `changed`, the hunk's other lines carry a blank prefix and their Target is unchanged, and an untouched hunk says nothing: pass (`revu-since-marks-a-line-edited-inside-a-read-hunk`).
- An edit to the context line between two changes, which git regroups, marks only `-alpha five` and `+alpha five changed`: pass (`revu-since-marks-only-the-edit-when-git-regroups-a-hunk`). The design skeptic found that one alignment over both Origins marks `+A` or `-b` there too.
- A hunk that only shifted is unchanged and one that lost a line is `changed`, `1 hunk: 1 changed`: pass (`revu-since-keeps-a-shifted-hunk-unchanged`).
- Before the first Hand-off there is no `Hand-off` line and no line prefix; right after W it reads `no hunk changed`; after edits `3 hunks: 1 changed · 1 new · 1 gone`, with the README hunk `new`: pass (`revu-since-header-counts-changed-new-and-gone-hunks`).
- A hidden Ignored path's new hunk is not counted: pass (`revu-since-header-leaves-out-hidden-ignored-paths`).
- Two hunks merged into one read `changed` with only the edit between them marked, a third identical line marks one `+same`, an untracked file no Hand-off saw is `new`, and `git mv` of a handed-off file marks nothing: pass (`revu-since-compares-merged-hunks-repeats-renames-and-untracked`).
- A file moved on disk at the Hand-off (deleted plus untracked) and staged as a rename after it marks nothing: pass (`revu-since-follows-a-rename-staged-after-the-hand-off`).
- A staged Review marks a line staged after W: pass (`revu-since-works-in-a-staged-review`).
- A range Review moved with u keeps comparing with the Hand-off through three reloads and through killing and reopening its buffer: pass (`revu-since-survives-reloads-a-tip-move-and-reopening`).
- A pasted diff and a plain file hand off with no `hand-offs/` directory written and no `Hand-off` line: pass (`revu-since-keeps-no-diff-for-a-patch-or-a-plain-file`).
- A deleted kept diff is said once on open ("No diff was kept at the last Hand-off of worktree; …"), not again on reload, and the Review shows no comparison; a kept diff of `not a diff` is said as unreadable: pass (`revu-since-says-once-when-the-kept-diff-is-missing-or-unreadable`).
- Rename moves the kept diff to `kept.diff` byte for byte, a rename onto a name whose kept diff is there is refused, and discard deletes it: pass (`revu-since-rename-moves-the-kept-diff-and-discard-deletes-it`).
- With the Sidecar changed on disk W signals `revu-sidecar-changed` and writes no kept diff before the first Hand-off, and leaves the kept diff's bytes as they were after one: pass (`revu-since-w-refuses-and-keeps-the-diff-when-the-sidecar-changed`).
- The kept diff parses back `equal` to `revu--files`, renames and deletions included: pass (`revu-since-keeps-the-diff-it-showed`).
- On a marked line, an Annotation is placed, W quotes `> alpha seven again` with no mark, `M-w` copies `+alpha seven again` with no `line-prefix`, and RET visits line 7 of alpha.txt: pass (`revu-since-marked-lines-annotate-visit-and-copy-as-any-other`).
- Render cost, through `revu-render` over a Review with a real Hand-off (kept diff written, `handed_off` recorded, comparison made by `revu--compare`), 500 files with every first hunk changed: the twelfth render stays under 2.0 times the first and under 1.5 times a render without the Hand-off (`revu-render-cost-with-a-hand-off-is-what-it-was-without`); measured at 0.555 s with and 0.555 s without for this input. The test's synthetic lines now open with their Origin so the Source reads back from its text.
- Comparison cost, measured at these inputs: 500 files with one line changed each, 0.050 s; 500 identical files, 0.051 s; one file of 2000 added lines with every other one rewritten, 0.125 s (table); 4000 such lines, 0.004 s and 20000, 0.028 s (greedy, past the budget); ten files of 2000 such lines, 0.145 s (the first by table, the rest greedily).
- `test/revu-untracked-test.el`: a kept diff under `.revu/hand-offs/` is not listed as untracked: pass.
- On 761f9b2: `eldev compile` no warnings, `eldev lint` no complaints, `eldev test -B` 432 tests, 432 as expected. On 11cb560 with the patch: compile no warnings, lint no complaints, 445 tests, 445 as expected. The docstring-apostrophe grep finds only the existing plural possessive.
- No commit hook: the repository has no hooks and the trial changes none.
- Design skeptic: 2026-12-17, 9 findings, each folded into the slice or the Out list (alignment per Origin, pairing per Origin with one claim per old file, one table budget for the whole comparison with an indexed greedy fallback and the measurements, the copy filter, the prose that lists a Review's files, reading the kept diff literally as UTF-8, the status lines the writer keeps, "said once" per buffer, criterion 14 reworded to the paths on screen and an Out line for a Review whose Annotations are all settled).
- Trial patch: `/tmp/refine-dcr-01ma28rk9zxk-trial.patch`, against 11cb560 (13 files: CHANGELOG.md, GLOSSARY.md, README.md, ADR-0005, revu-chat.el, revu-diff.el, revu-render.el, revu-sidecar.el, revu-since.el, revu.el, test/revu-render-cost-test.el, test/revu-since-test.el, test/revu-untracked-test.el). It applies with `git apply`. The first version, against 761f9b2, conflicted on 11cb560 only in CHANGELOG.md and the `revu-header` slot list; both are resolved in the patch.
- Carried forward from the old Decisions: every line, the first narrowed to say that point 9's c filter is dcr-01ma28rm2745, and both approvals verbatim; none retired.

The whole spec is the parent epic, dcr-01ma28gnxmzg.

## Notes

**2026-12-17T18:00:43.922785611Z**

land: the Assumed buffer-local filter-buffer-substring-function was dropped. magit-section-mode already filters copies through magit-section--remove-text-properties, which strips every property (the line-prefix mark included); revu's setq-local replaced that advice, so copies carried magit-section, revu-target and face properties. Criterion 9 holds through magit's filter, asserted by revu-since-marked-lines-annotate-visit-and-copy-as-any-other (M-w yields text with no properties).

**2026-12-17T18:04:45.809957629Z**

W keeps the diff on screen under .revu/hand-offs/; worktree, staged and range Reviews mark lines new since the Hand-off, say new or changed on hunk headings and count changed, new and gone hunks on a Hand-off header line. Rename moves the kept diff, discard deletes it; ADR-0005 amended, GLOSSARY, README and CHANGELOG updated.

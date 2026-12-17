---
id: dcr-01ma28rjac5d
title: Say in the header when a range's tip has moved
status: closed
type: feature
priority: 1
mode: afk
created: '2026-12-17T15:08:36.044710422Z'
updated: '2026-12-17T16:42:12.568524492Z'
closed: '2026-12-17T16:42:12.568524492Z'
parent: dcr-01ma28gnxmzg
acceptance:
- title: After a commit on feature, reloading or reopening a main..feature Review shows in the header that feature has moved and by how many commits
  done: true
- title: After an amend of the tip, the header says it was rewritten
  done: true
- title: A range typed as commit ids, and a Sidecar with no typed record, show no notice and open as they do today
  done: true
- title: Opening a range whose Sidecar predates the typed record is not treated as a parted Source
  done: true
- title: A render that is not an open or a reload runs no git command for the notice
  done: true
- title: ADR-0005 is amended, and README and CHANGELOG describe the notice
  done: true
- title: eldev test -B, eldev lint and eldev compile are clean
  done: true
- title: A name that no longer resolves gives no notice and no error, on reload and on reopening with revu-open
  done: true
tags:
- settled
---

## Description


A Review of main..feature stays on the commit it recorded. Today only the echo area says that feature has moved on, and only when the Review is opened again: `revu--open` passes the names as typed to the resume echo and records only the commits.

### What to build

A range Review remembers its Revisions as the reviewer typed them, and its header says when the head's name now points at another commit: how many commits ahead it is, or that it was rewritten when the recorded head is not its ancestor. The header gains a `Head` line under `Source`, in the warning face, drawn only while there is something to say: `feature is 2 commits ahead`, `feature is 1 commit ahead`, `feature was rewritten`. The Review itself does not move.

Out:
- The base of a range: the notice is about the head only (ADR-0005 amendment); a moved base is still said by the resume echo, and moving the base is out of the epic.
- A worktree Review's base: the ADR amendment gives the notice to a range; a worktree base that moved is still said by the resume echo.
- A typed `HEAD`, or a head relative to it, is a name and so followed, as the approved ADR rule says: after a checkout of another branch the Head line says HEAD moved or was rewritten. Treating it as fixed would change the approved text.
- A branch reset behind the recorded head reads as rewritten, as the ADR rule says (the recorded head is not its ancestor); there is no "behind" wording.
- A Review reopened under a chosen name with other typed Revisions keeps the typed record it was written with: on resume the record is the truth (ADR-0005), and dcr-01ma28rjej76 owns changing it.
- A typed head an agent writes into the Sidecar as an expensive revision expression (`:/text`, `x^{/re}`) costs one git history walk per open and reload; an agent that can write the Sidecar already chooses what revu reads, and git bounds the walk.
- `followed` and `fixed` stay ADR-0005 vocabulary; no GLOSSARY entry in this slice.
- Whether a range Review reads as its Source's scratch bucket (`revu-review-scratch-name-p`): naming from the typed record belongs to dcr-01ma28rjej76, which renames on a move.
- Backfilling the typed record into a Sidecar written before it: such a Sidecar gets no notice (ADR-0005 amendment); dcr-01ma28rjej76 asks for a tip for it.

### Decisions

- Points 2 and 4 of the spec's implementation decisions. The range Source gains an optional record of its base and head as typed. The schema stays at 1.
- The typed record identifies nothing. Comparing a recorded Source with a caller's ignores it, or every older Sidecar would look parted.
- A head is followed when what was typed is a name, and fixed when it is a commit id, abbreviated or whole. A fixed head, and a Sidecar with no typed record, get no notice.
- The lookup happens on open and on reload and is remembered between renders.
- Reload and reopening still never move the Review.

Settled by the user in the revu /iris session (2026-12-17T16:09Z, "all as recommended"), approving the ADR amendment drafts and the answers on /home/jonasrodrigues/wikis/revu/mandates/2026-12-17-land-review-again-epic-report.md:

- Add this amendment to `docs/adr/0005-sidecar-schema-and-write-policy.md`, as a new section at the end. The text is approved verbatim; the comment line names the target and is not part of the ADR:

    ~~~markdown
    <!-- docs/adr/0005-sidecar-schema-and-write-policy.md, a new section at the end -->
    ## Amendment: a range records its Revisions as typed, and its header says when its head has moved

    The worktree-vs-Revision amendment leaves a range's parting to the resume echo.
    That is said once, only on reopening, and the next message wipes it. A
    reviewer whose agent commits on the branch learns nothing from `revu-reload`.

    So a range Source may carry its base and head as the reviewer typed them. A
    head is **followed** when what was typed is a name, and **fixed** when it is a
    commit id, abbreviated or whole. On open and on reload, the header resolves a
    followed head and says how many commits ahead of the recorded head it now is,
    or that the tip was rewritten when the recorded head is not its ancestor. A
    fixed head, a name that no longer resolves, and a Sidecar written before this
    amendment get no notice. The answer is remembered between renders, so a render
    that is neither an open nor a reload asks git nothing.

    The typed record identifies nothing. Whether a Sidecar is over the caller's
    Source is asked with the typed record left out, or every Sidecar older than
    this amendment would read as parted from its own Source. The rule above still
    holds: reload and reopening never move the Review. The header only says that
    it could move.

    No schema bump: the record is optional, and an older reader keeps it untouched.
    ~~~

- JSON key names: the ADRs describe fields in prose only, and this slice picks the keys for the typed record of the base and head. Picked (assumed tier, under that approval): the range Source carries `"typed": {"base": "<as typed>", "head": "<as typed>"}`, written only when `revu-diff-range` builds the Source; `revu-source-range` takes it as an optional fourth argument, a cons of base and head.

Assumed (carried by the approval above; the code's conventions decide):

- `revu-record.el` owns the record: `revu-source-typed-head`, `revu-source-identity` (the Source with `typed` removed) and `revu-source-followed-head`. A typed head is fixed when it is 4 to 64 hex digits and the recorded head starts with it, case-insensitive; anything else typed, `HEAD` and `HEAD~2` included, is a name and is followed.
- `revu--open` compares `revu-source-identity` of the recorded and the caller's Source where it compared the Sources whole. Opening an older Sidecar through `revu-diff-range` writes no typed record into it.
- `revu-diff.el` gains `revu-diff-commits-ahead`: `git merge-base --is-ancestor`, then `git rev-list --count recorded..now`; a recorded head the repository no longer holds is no ancestor, so it reads as rewritten.
- The lookup is a buffer-local memo `revu--moved` in `revu.el`, a cons of the name and the count or `rewritten`, set by `revu--open` (from the recorded Source) and by `revu-reload`, and handed to the header through a new `moved` slot of `revu-header`. `revu-render` never looks it up. dcr-01ma28rjej76 sets it again on a move.
- A name that no longer resolves, or that still names the recorded head, sets the memo to nil. `revu-reload` sets the memo after `revu-sidecar-reload` returns, from the Review just reloaded, so a refused Sidecar leaves the buffer's Review and its memo as they were. The notice writes nothing.
- `revu-diff-commits-ahead` runs `--is-ancestor` through `revu-diff--call`, so exit 1 and exit 128 (a recorded head the repository lost) both read as not an ancestor and never signal; it takes only the recorded and the resolved commit ids, never the typed string.
- The lookup checks the Source kind before it reads `typed`, so a well-formed `typed` on another kind is ignored.
- The header line is labelled `Head`, not `Moved`: `moved` is an Anchor state in GLOSSARY.md and the buffer draws it.
- The typed record is validated like the Source's `paths`: a `typed` that is not an object with a string `base` and a string `head` refuses the Sidecar whole, the existing malformed-record rule in `revu-review-validate`.
- Tests go through the entry commands in `test/revu-header-test.el` and `test/revu-record-test.el`. A commit on feature is made with `git commit-tree` and `git update-ref`, so the fixture's worktree and index stay as they are.

Class sweep:

- Class: every place a range Source is built from Revisions the reviewer typed, and every place a recorded Source is compared with a caller's Source.
- Searches: `rg -n "revu-source-range" *.el`, `rg -n "equal[^\n]*source|source[^\n]*equal" revu*.el`, every caller of `revu-diff-range` (`rg -n "revu-diff-range" revu*.el`), and every read of a recorded Source (`rg -n "revu-review-source" revu*.el`), which also finds a comparison split over lines or made with `member`, `assoc` or `seq-find`.
- Mechanism: the typed record is added at the one place a range Source is built from typed input (`revu-diff-range`), and the one Source comparison drops it through `revu-source-identity`. Class-wide mechanism, for information: none needed; every range entry point already funnels through `revu-diff-range`.
- `revu.el` `revu-diff-range` builds the recorded Source: **in**.
- `revu.el` `revu-diff-range` builds a typed-only Source for the derived name: **out**, it carries typed strings as base and head and is never recorded.
- `revu.el` `revu-diff-commit` passes abbreviated ids to `revu-diff-range`: **in**, as a fixed head; tested.
- `revu-magit.el` `revu-magit--range` passes branch names as they are and full ids abbreviated: **in** through `revu-diff-range`, followed for a name and fixed for an id, with no code of its own.
- `revu.el` `revu--read-range` and `revu--range-ends`: **in** through `revu-diff-range`; a three-dot base is an abbreviated merge-base, and the head is as typed.
- `revu.el` `revu--open` `(equal recorded source)`: **in**, compares identities.
- `revu-record.el` `revu-review-scratch-name-p`: **out**, it compares a name with the name the recorded commits derive, never two Sources; see Out.
- `revu.el` `revu--parted-revisions`: **out**, it compares the base and head commits field by field, which the typed record does not touch.
- `rg -n "revu-review-source"` hits in `revu-annotate.el` (211, 327), `revu-record.el` (validation), and `revu.el` (header, render, reload, `revu--scratch-p`, `revu-open`, `revu--resumed-message`, `revu--open`): **out** except `revu--open`, which is above; each reads fields of one Source and compares none.
- `revu-annotate.el`, `revu-ignore.el`, `revu-diff.el` and `revu.el` hits on `(equal (revu-source-kind source) ...)`: **out**, they compare a kind, not a Source.

Door sweep (the typed record's validation is an ingress rule on the Sidecar):

- Rule: a Sidecar whose Source carries a `typed` that is not an object with a string `base` and a string `head` is refused whole.
- Doors: `revu-sidecar-load` (every entry command on resume, `revu-open`, the `revu--reviews` listing, which leaves an unreadable file out) and `revu-sidecar-reload` (`revu-reload`, the write guard). Both decode through `revu-review-decode`, which calls `revu-review-validate`.
- Class sweep: the class sweep above; for this rule, the siblings are the Source's other optional fields, `paths` (validated today) and `text` (validated for a patch).
- Untrusted input the fix reads: the Sidecar JSON an agent may write.
- Cost: one type check per load; the record is two strings. On open and reload, one `rev-parse` of the typed head and, when it moved, one `merge-base --is-ancestor` and one `rev-list --count`; an agent-written revision expression is on the Out list.
- What revu trusts: nothing in `typed` beyond its two strings; a typed head is only ever passed to `git rev-parse --verify` as one argument.
- Boundary: the Sidecar file on disk into the Review record.
- Where the check lives: `revu-review-validate`, beside the `paths` check.
- Mechanism: the one decode path every door crosses; it is a check, because JSON gives no type to hold the shape.
- Refused-case test: `revu-sidecar-refuses-a-typed-record-that-is-no-base-and-head` (a string, an object with no head, a head that is a number).

Upstream check: no third-party library workaround; does not apply.

Trial (2026-12-17, scratch worktree detached at 64096a6, removed after):

- After a commit on feature, reload shows `Head: feature is 1 commit ahead` in the warning face; a second commit and reopening through `revu-diff-range` show `feature is 2 commits ahead`, the Source line and the recorded head unchanged: pass (`revu-header-says-how-far-a-followed-head-has-moved`).
- An amend of the tip shows `feature was rewritten`: pass (`revu-header-says-a-followed-head-was-rewritten`).
- `git branch -D feature`, then reload, then reopening with `revu-open`: no Head line, no error: pass (`revu-header-says-nothing-of-a-name-that-no-longer-resolves`). Reopening through `revu-diff-range` refuses with "No such revision" before any Review opens, as it does today for any name that names nothing.
- `revu-diff-commit` (abbreviated ids) and a range typed with a whole id: no Head line after a commit on feature: pass (`revu-header-says-nothing-of-a-fixed-head`).
- A Sidecar stripped of its typed record, reopened through `revu-diff-range`: the echo is `Resumed main..feature: 1 Annotation (0 orphaned)` with no `against` clause, no Head line after a commit on feature, and no typed record written into it: pass.
- A render and an Annotation after open make no `rev-list`, `--is-ancestor` or `rev-parse feature` call, and a reload does: pass (`revu-header-asks-git-nothing-for-the-notice-outside-open-and-reload`).
- A malformed typed record refuses the Sidecar: pass.
- ADR-0005 amendment appended verbatim, README "The header" and CHANGELOG Unreleased/Added written.
- `eldev test -B`: 375 tests, 375 as expected. `eldev lint`: no complaints. `eldev compile`: no warnings.
- Design skeptic: 2026-12-17, 10 findings, each folded into the slice or the Out list (the Head label, the reopen criterion, the reload order, the wider search, the ancestor exits, the kind check, and five Out lines).
- Trial patch: `/tmp/refine-dcr-01ma28rjac5d-trial.patch`.

The whole spec is the parent epic, dcr-01ma28gnxmzg.

## Notes

**2026-12-17T16:42:12.568524492Z**

The header of a range Review says when its followed head has moved or been rewritten; the range Source records its Revisions as typed; ADR-0005 amended, README and CHANGELOG updated

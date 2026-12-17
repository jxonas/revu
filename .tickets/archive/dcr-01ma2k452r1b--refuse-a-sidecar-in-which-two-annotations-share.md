---
id: dcr-01ma2k452r1b
title: Refuse a Sidecar in which two Annotations share an id
status: closed
type: bug
priority: 3
mode: afk
created: '2026-12-17T18:09:41.456938779Z'
updated: '2026-12-17T21:31:29.288366068Z'
closed: '2026-12-17T21:03:09.245120718Z'
tags:
- settled
links:
- dcr-01ma28gnxmzg
- dcr-01ma2ynn0p1x
- dcr-01ma2ynn4fsw
acceptance:
- title: A Sidecar in which two Annotations share an id is refused by `revu-sidecar-load` with `revu-invalid-sidecar`, naming both positions and the id, and the file is left untouched
  done: true
- title: '`revu-reload` on such a Sidecar refuses it, keeps the buffer''s last good Review on screen, and leaves the file as the agent wrote it'
  done: true
- title: '`eldev compile`, `eldev lint` and `eldev test -B` are clean'
  done: true
---

## Description

Every command that acts on one Annotation finds it by its id. `e` and `S` replace each Annotation that carries the id with the one edited, `W` puts the first one, body, Reply and settled mark included, in place of each, and deleting removes all of them. So an agent that copies an Annotation and keeps its id loses at least one of the two bodies at the next write.

Reading a Sidecar refuses one in which two Annotations share an id, whole, as it refuses any broken record (ADR-0007). The refusal names both records by position and the id they share, for example `annotations[0] and annotations[1] share the id 01AAAAAAAAAAAAAAAAAAAAAAAA`. Every door that reads a Sidecar refuses it: opening or resuming a Review, `revu-open`'s list of Reviews (which leaves out a Sidecar it cannot read, as it does today), and `revu-reload`, which keeps the buffer's last good Review and leaves the file as the agent wrote it.

Found in the review of the epic dcr-01ma28gnxmzg.

Out:
- Two Reviewed marks with one digest: revu never makes such a pair, because `revu-reviewed--mark` skips a digest already marked, and the digest is the mark's identity (ADR-0009). A pair an agent wrote with different paths loses only the locality of a stale mark when `revu-review-remove-marks` removes both; no Annotation is lost.
- Two Annotations with different ids and one Hand-off number: no command selects an Annotation by its number, so nothing is lost at a write. It is an ambiguity in what the reviewer and the agent read, not this data loss.
- revu itself making two Annotations with one id: `revu-ulid` is monotonic inside one Emacs, and `revu-review-add-annotation` has one caller, which passes `revu-annotation-create`'s fresh ULID.
- The agent contract text: `revu-export-agent-contract` already tells the agent to append with fresh ULIDs.
- A field repeated inside one JSON object, such as a second `reply` in one Annotation or a second top-level `annotations`: a different class, decided by the JSON parser before any record exists. Emacs 30's `json-parse-string` keeps both keys, revu reads the first and `json-serialize` drops the second at the next write; Emacs 29's parser keeps the last. It needs its own design, so it is a ticket candidate, not this slice.
- Two Sidecars whose inner `name` is the same: a different class, across files. `revu-discard`, the kept Hand-off diff and the Export find a Review's other files by that name, so one Review can delete or overwrite the other's. A ticket candidate.

### Decisions

Scope approved by the user (2026-12-17T20:48Z, relayed in the coordinator's brief): "Agree, let's fix 1-4 in the next session".

- The check lives in `revu-review-validate` (`revu-record.el`), in its loop over the Annotations, after each record's own checks, through `revu--check`. Every door reads a Sidecar through `revu-review-decode`, which calls it, so one check covers all of them. This is the ticket's "refused on load", and the whole-file refusal ADR-0007 sets.
- The message names the first and the second index and the id: `annotations[%d] and annotations[%d] share the id %s`.
- No ADR and no `GLOSSARY.md` change: ADR-0003 makes `id` the record's identity, and ADR-0007 refuses the whole file for a broken record. The check enforces the two.
- The docstrings of `revu-review-validate` and `revu-review-decode` name the new refusal. CHANGELOG gets a Fixed entry.

Door sweep:
- Rule: a Sidecar in which two Annotations share an id does not enter a Review's memory.
- Doors: the entry commands' resume (`revu--open`, `revu.el`, via `revu-sidecar-load`); `revu-sidecar-open`; `revu-open` and its list of Reviews (`revu--reviews`, `revu.el`, via `revu-sidecar-load`; the list leaves a refused one out under `ignore-errors`); `revu-reload` (via `revu-sidecar-reload`). All read through `revu-review-decode`. In memory, `revu-review-add-annotation` takes only fresh ULIDs, and `revu-sidecar-force-write` writes the Review already in memory, which was read through the check.
- Refused-case tests: `revu-sidecar-refuses-two-annotations-that-share-an-id` (`test/revu-record-test.el`, through `revu-sidecar-load`, asserts the error type, both positions, the id, and the file left untouched) and `revu-reload-refuses-two-annotations-that-share-an-id` (`test/revu-reload-test.el`, through `revu-reload`, asserts the rendered buffer and the file unchanged). Both red at the base commit.
- Untrusted input the fix reads: each Annotation's `id`, already checked to be a string by the per-record check before it is hashed.
- Cost: one `equal` hash table over the Annotations, expected linear in their count, the same order as the per-record checks already run. No bound is claimed.
- 1, trust: revu trusts no id in the file to be unique. 2, boundary: the JSON text of the Sidecar becomes a Review in memory. 3, the check lives in `revu-review-validate`. 4, mechanism: a check at the one boundary every door crosses; keying Annotations by id in memory would make the duplicate impossible but changes every reader of `revu-review-annotations`, for no case the check leaves open.

Class sweep:
- Class: a key that a command uses to pick one record out of a Sidecar array, which the code assumes unique but a Sidecar written by an agent may repeat. A field repeated inside one record and a name repeated across Sidecars are outside it; see Out.
- Searches: `grep -n "annotation-id\|revu-mark-digest\|revu-annotation-number" *.el`, `grep -n "revu-review-decode\|revu-review-validate\|revu-sidecar-load\|json-parse" *.el`.
- Mechanism: the check at load, as above. Class-wide alternative (information): hold Annotations in a table keyed by id.
- Siblings: Annotation `id` in `revu-review-replace-annotation`, `revu-review-remove-annotation`, `revu-review-hand-off`, `revu-review-annotation`, `revu-chat-text`'s number table, `revu-keymap.el` and `revu-render.el` lookups: in, all fixed by the one check. Reviewed-mark digest (`revu-review-remove-marks`, `revu-reviewed.el`): out, by design, see Out. Hand-off `number`: out, no command selects by it, see Out.

Design skeptic: 2026-12-17, 6 findings, each folded into the slice or the Out list (two siblings outside the class to Out as ticket candidates; the description of `W` and deleting, the cost wording and the marks Out reason corrected; the trial patch's CHANGELOG hunk met the dcr-01ma2p789vdg entry, so the patch was rebased onto f96f00e).

Trial (2026-12-17): the two refused-case tests ran red at b78408b and green with the fix. Rebased onto f96f00e, where only the CHANGELOG hunk moved: `eldev compile` clean, `eldev lint` "Linters have no complaints", `eldev test -B` 463 tests, 463 as expected. The patch, `/tmp/refine-dcr-01ma2k452r1b-trial.patch` (base f96f00e3e5bd68060139d59252252f86f52f645c), applies with `git apply --check` to the base and compiles. It touches `revu-record.el`, `CHANGELOG.md`, `test/revu-record-test.el`, `test/revu-reload-test.el`.

## Notes

**2026-12-17T21:03:09.245120718Z**

A Sidecar in which two Annotations share an id is refused by revu-review-validate, so every door (resume, revu-sidecar-open, revu-open and its list, revu-reload) refuses it whole with "annotations[i] and annotations[j] share the id X", leaving the file untouched and the buffer's last good Review on screen. Tests: revu-sidecar-refuses-two-annotations-that-share-an-id, revu-reload-refuses-two-annotations-that-share-an-id. CHANGELOG Fixed entry.

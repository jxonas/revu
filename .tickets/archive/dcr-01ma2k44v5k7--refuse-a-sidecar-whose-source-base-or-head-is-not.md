---
id: dcr-01ma2k44v5k7
title: Refuse a Sidecar whose Source base, head or path, or whose updated, is not a string
status: closed
type: bug
priority: 3
mode: afk
created: '2026-12-17T18:09:41.215112985Z'
updated: '2026-12-17T21:31:30.017222075Z'
closed: '2026-12-17T21:17:14.103969077Z'
tags:
- settled
links:
- dcr-01ma28gnxmzg
- dcr-01ma2ynnac7z
- dcr-01ma2ynnfzn4
- dcr-01ma2ynnnk66
- dcr-01ma2ynnv8yf
acceptance:
- title: Reload refuses a Sidecar whose Source base is not a string, names the field, and leaves the buffer and the file as they were
  done: true
- title: Loading a Sidecar refuses a worktree, staged or range Source whose base is not a string, a range Source whose head is not a string, and a file Source whose path is not a string, each as a number, a JSON null or a missing field
  done: true
- title: Loading a Sidecar refuses a base or a head that is present and not a string on a Source of any kind
  done: true
- title: Loading a Sidecar refuses an updated that is present and not a string, so the Review list leaves that Sidecar out instead of signalling
  done: true
- title: eldev compile, eldev lint and eldev test -B are clean
  done: true
---

## Description

A Sidecar is the JSON file an agent edits. On load, revu validates it and refuses a malformed one with a message that names the field, and the buffer keeps the Review it had (ADR-0007). Today the validation does not check the type of the Source fields that a reload or a resume reads again, or of the Review's `updated`. An agent that writes `"base": 3`, a JSON null, or leaves the field out makes reload or reopen signal `wrong-type-argument` or a git failure instead of the refusal.

After this slice, a Sidecar is refused on every load (reload, resume through an entry command, `revu-open` and its Review list) when:

- a worktree, staged or range Source has a `base` that is not a string (a number, null, or missing);
- a range Source has a `head` that is not a string;
- a file Source has a `path` that is not a string;
- a Source of any kind carries a `base` or a `head` that is present and not a string;
- the Review's `updated` is present and not a string.

The message names the kind and the field. The patch Source's text check stays as it is.

Out:
- A `base` or `head` string that names no Revision (`""`, `"nosuch"`): checking it at load means a git call per Sidecar, and `revu--reviews` loads every Sidecar each time `revu-open` prompts. Reported to the coordinator as a ticket candidate, with the reload ordering it exposes.
- A `base` or `head` string shaped like a git option (`"--output=/path"`): this slice checks type only. Reported to the coordinator as a security ticket candidate.
- A file Source `path` that is absolute or climbs out with `..`: it only reads, and the type rule does not judge paths. Reported as a ticket candidate.
- An Annotation's Anchor fields: they need a shape check per Target kind, which is a design of its own. Reported as a ticket candidate.
- A `path` or `text` on a kind that does not record one: no reader of that kind uses it, and `revu-review-decode` keeps keys it does not understand.
- The Review's `created`, an Annotation's `created` and `updated`, a Reviewed mark's `created` and `path`: no code reads them as strings (the accessors have no callers; the mark path is compared with `equal`), so a wrong type breaks nothing.
- A Sidecar with no `updated` sorts first in the Review list, because nil compares as "nil": absent stays allowed.

### Decisions

- The checks go in `revu-review-validate` (revu-record.el), through one private helper beside it, `revu--validate-source-fields`, that checks by kind and takes over the patch-text check. `revu-sidecar-load` -> `revu-review-decode` -> `revu-review-validate` is the only decode path, so every door is covered. Depth: no new seam; the validate interface does not change.
- A missing base, head or path on a kind that records it is refused like a non-string one. Every Sidecar revu has written since the first commit (ac42a9b, 5ca3364) records a resolved base for worktree and staged, base and head for range, and a path for file; the patch-text check already refuses a missing field. A staged Source with no base also breaks a reader today: the chat Export abbreviates a nil base through `call-process`.
- A `base` or `head` on any kind is checked when present, because `revu--parted-revisions` reads the recorded Source's base and head by the kind of the command that resumes it, so `C-u revu-diff-worktree` on a file Review with `"base": 3`, or `C-u revu-diff-range` on a worktree Review with `"head": 3`, reaches `call-process` with a number.
- `updated` follows the `handed_off` convention: absent passes, JSON null and any non-string are refused.
- Messages: "the Sidecar's <kind> Source <field> is not a string" for base, head and path; "the Sidecar's patch Source carries no diff text" stays; "the Sidecar's updated is not a timestamp".
- Tests: a load-level table in test/revu-record-test.el (number, null and missing per kind and field, a stray head on worktree and patch, a stray base on file; number and null for updated), and a reload-level test in test/revu-reload-test.el through `revu-reload-test--refusal` (buffer and file unchanged, message names the field). Each hand-written fixture that is about something else and has a worktree Source with no base gains `"base":"HEAD"`, so it still fails on what it tests: `revu-sidecar-refuses-a-whole-file-for-one-broken-record` and `revu-sidecar-refuses-two-annotations-that-share-an-id` (landed in db4de9c).
- No ADR or GLOSSARY change: ADR-0005 already lists base, head and path as Source fields, and ADR-0007 already refuses a malformed Sidecar.

Door sweep:
- Rule: a Sidecar whose Source base, head or path, or whose updated, is not a string is refused on load.
- Doors: reload (`g`, `revu-reload`); resume through `revu--open` from each entry command (`revu-diff-worktree`, `revu-diff-since`, `revu-diff-staged`, `revu-diff-range`, `revu-diff-commit`, `revu-diff-buffer`, `revu-file`, the magit Bridge); `revu-open` and its Review list (`revu--reviews`). All decode through `revu-review-validate`. Refused-case tests: the load-level table covers every door, since each calls `revu-sidecar-load`; the reload test runs the real reload path.
- The fix reads only the decoded alist; it costs one type check per field per load, nothing that grows with input.
- 1 trust: the type of the Source's base, head and path and of updated, once checked; nothing about what a string names. 2 boundary: the JSON file on disk into the in-memory Review. 3 check: `revu-review-validate`. 4 mechanism: a check, not a mechanism; the single decode funnel is what makes it total.

Class sweep:
- Class: a Sidecar field that some reader uses as a string (a git argument, `format`, `expand-file-name`, `string>`) and that `revu-review-validate` does not type-check.
- Searches: `grep -rn "revu-source-base\|revu-source-head\|revu-source-path\|revu-source-text" revu*.el`; `grep -rn "alist-get 'base\|alist-get 'head\|alist-get 'path\|alist-get 'text" revu*.el`; `grep -n "'created\|'updated\|revu-review-updated\|revu-annotation-created\|revu-annotation-updated\|revu-mark-created" revu*.el`; the field lists of `revu-review-validate`, `revu--validate-annotation` and `revu--validate-mark`; the design skeptic's sweep of `anchor` and the mark `path`.
- Mechanism: a `stringp` check per field in `revu-review-validate`. Class-wide alternative, for information: a schema table of field types that validate walks; not adopted.
- Siblings:
  - worktree base, staged base, range base, range head: in (the ticket's case).
  - file path: in (reload: `wrong-type-argument sequencep`; reopen: `stringp`).
  - base or head on a kind that does not record it: in (read by `revu--parted-revisions`).
  - Review updated: in (`revu--reviews` sorts with `string>` and signals on a number, so `revu-open` fails for every Review).
  - Anchor fields: to file (see Out; a shape check per Target kind is its own design).
  - patch text, typed base and head, paths, kind, name, schema, handed_off, next_number, Annotation id, kind, body, reply, number, sent, settled and Target fields, mark digest and span: out, already checked.
  - Review created, Annotation created and updated, mark created and path: out, see the Out list.

Design skeptic: 2026-12-17, 10 findings, each folded into the slice or the Out list. Anchor fields: Out and a ticket candidate. Stray base or head read by `revu--parted-revisions`: folded in. Option-shaped Revision: trust line reworded, Out and a ticket candidate. Non-resolving Revision and the reload ordering: Out and a ticket candidate. Base-less fixture in dcr-01ma2k452r1b's work: folded into the Tests decision. Doors `revu-diff-buffer` and `revu-diff-commit`: added. Mark path and the already-checked list: fixed. Absent updated sorting first: Out. Message wording: changed to "<field> is not a string"; staged-base reader added. Absolute file path: Out and a ticket candidate.

Trial (2026-12-17, scratch worktree detached at db4de9c; patch /tmp/refine-dcr-01ma2k44v5k7-trial.patch, base db4de9c05c9c740f9e4e715e709af9923ec1c5b2, touching revu-record.el, test/revu-record-test.el, test/revu-reload-test.el):
- Before the fix, through the real path (probe at b78408b; the Source and updated checks are the same at db4de9c): base=3, null or missing, path=3, null or missing, and head=3 or null each made `revu-reload` or a reopen signal `wrong-type-argument` or `revu-git-failed`; updated=3 made `revu--reviews` signal `(wrong-type-argument stringp 3)`.
- After the fix: each case is refused with `revu-invalid-sidecar` naming the field; the reload test shows the buffer and the file unchanged; `revu--reviews` leaves the bad Sidecar out of the list.
- The three new tests are red at db4de9c and green with the patch. Suite: 463 tests at db4de9c, 466 with the patch, all passing. `eldev compile` and `eldev lint` clean. The saved patch passes `git apply --check` on db4de9c, applies, and compiles.

## Notes

**2026-12-17T21:16:20.917060626Z**

revu-review-validate refuses a Sidecar whose worktree, staged or range base, range head or file path is missing or not a string, whose base or head is present and not a string on any kind, or whose updated is present and not a string, naming the kind and field, through revu--validate-source-fields. Load table, reload test and CHANGELOG entry added; 469 tests, compile and lint clean.

**2026-12-17T21:17:14.103969077Z**

revu-review-validate refuses a Sidecar whose worktree, staged or range base, range head or file path is missing or not a string, whose base or head is present and not a string on any kind, or whose updated is present and not a string, naming the kind and field, through revu--validate-source-fields. Load table, reload test and CHANGELOG entry added; 466 tests, compile and lint clean.

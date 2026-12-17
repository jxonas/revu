---
id: dcr-01ma2p789vdg
title: Keep a named destination when C-u E has nothing to export
status: closed
type: bug
priority: 3
mode: afk
created: '2026-12-17T19:03:48.789133095Z'
updated: '2026-12-17T20:56:29.881884399Z'
closed: '2026-12-17T20:56:29.881884399Z'
tags:
- settled
links:
- dcr-01ma28gnxmzg
acceptance:
- title: With a named destination that holds a file and a Review with nothing revdiff can carry, revu-export returns nil, leaves the file's contents unchanged and echoes "nothing was written" (test beside revu-export-writes-where-it-is-told-to)
  done: true
- title: At the default destination .revu/exports/<review>.md, an empty Export still deletes a stale Export, whether the destination is defaulted or named as that path
  done: true
- title: The revu-export docstring says an empty Export deletes only the file at the default destination
  done: true
- title: eldev compile, eldev lint and eldev test -B are clean
  done: true
---

## Description


`C-u E` asks for a destination file. When the Review says nothing revdiff can carry (every Annotation settled, or none left), `revu-export` today deletes whatever file sits at that destination before it says "nothing was written".

The deletion is right for the default destination, `.revu/exports/<review>.md`: an Export left there from an earlier pass would hand an agent withdrawn feedback, and no file is the truthful empty Export. A destination the reviewer named is a different case. It may be a file revu never wrote, or one the reviewer keeps for another purpose, and an empty Review is no reason to remove it.

After this slice, an empty Export deletes a file only at the default destination. At a named destination it leaves the file as it was, writes nothing, returns nil and echoes the same "nothing was written" message. Naming the default path itself still counts as the default destination.

Found while refining dcr-01ma28rkvdbs (settled Annotations leave every Export).

Out:
- A named destination that reaches the default Export through a symlink or another spelling of the path is treated as named, so its file is kept. That errs on the side of keeping a file, which is the point of this slice.
- `revu-export-kill` writes no file, so it has nothing to delete.

### Decisions

Approved by the user (2026-12-17T20:48Z, "Agree, let's fix 1-4 in the next session"), relayed in the coordinator's brief that named this ticket among the four.

- The check sits in `revu-export` (revu-export.el): it computes the default path with `revu-export-file-name` once, and deletes only when the expanded destination is `string=` to it. No new function, no new parameter.
- At a named destination the message is the existing one ("This Review says nothing revdiff can carry; nothing was written"), with the dropped-Annotations note in front when there is one. It is true at both destinations, so no new wording.
- The return value stays nil at both destinations.
- The `revu-export` docstring says which file an empty Export deletes and which it leaves. README does not mention the deletion or `C-u E` and needs no edit; no ADR or GLOSSARY.md term changes.
- Step failure: the one side effect is the deletion at the default destination, unchanged from today; a failing `delete-file` signals to the reviewer as it does now.
- Tests sit beside `revu-export-writes-where-it-is-told-to` in test/revu-export-test.el: one for a named file kept, one for the default path named explicitly still taken back. `revu-export-takes-back-an-export-the-review-no-longer-earns` keeps covering the default destination unchanged.
- Not a door: the slice narrows a deletion and refuses no work, so no door sweep.

Class sweep:
- Class: every place revu deletes, renames or overwrites a file at a path that the reviewer, not revu, may have chosen.
- Searches: `grep -n "delete-file\|delete-directory\|rename-file\|write-region\|copy-file\|read-file-name" revu*.el`.
- Mechanism: the default-path check at the site. The class-wide mechanism, a guard around every delete, is not needed: `revu-export` is the only command that takes a path from the reviewer (the one `read-file-name` hit).
- revu-export.el `delete-file` in `revu-export`: **in**, the ticket's case.
- revu-export.el `write-region` in `revu-export`: **out**, writing the named file is what the reviewer asked for.
- revu-diff.el `delete-file` of a temporary index and its lock: **out**, revu made both.
- revu-sidecar.el `write-region` / `rename-file` / `delete-file`: **out**, a temporary file revu made and the Sidecar path revu names.
- revu.el `revu-discard` `delete-file` and `revu--move-review-files` `rename-file`: **out**, both act only on paths `revu--review-file-namers` and `revu-sidecar-file-name` name, never on a named destination.

Trial (scratch worktree detached at b78408b, removed after):
- Patch: /tmp/refine-dcr-01ma2p789vdg-trial.patch, base b78408b7c0e1ffd0371529ddb8e1b0cd9cf2eb4c (revu-export.el, test/revu-export-test.el). `git apply --check` and apply on a clean base passed; the patched files compiled.
- New test `revu-export-leaves-a-named-destination-alone-when-it-has-nothing` fails on the base (the file is deleted) and passes with the patch.
- New test `revu-export-takes-back-a-stale-export-named-by-its-own-path` passes with the patch.
- `eldev compile` clean, `eldev lint` "Linters have no complaints", `eldev test -B` 461 of 461 as expected (459 on the base plus the two new tests). The docstring apostrophe grep from standards.md finds nothing in the two files.

## Notes

**2026-12-17T20:56:29.881884399Z**

An empty Export now deletes a file only at the default destination .revu/exports/<review>.md, defaulted or named; a named destination keeps its file, revu-export returns nil and says nothing was written. Two tests beside revu-export-writes-where-it-is-told-to, the revu-export docstring, and a CHANGELOG Fixed entry.

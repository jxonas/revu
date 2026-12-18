---
id: dcr-01ma3gmg769p
title: Complete Revisions at every Revision prompt, both ends of a range included
status: closed
type: feature
priority: 2
mode: afk
created: '2026-12-18T02:45:25.862472933Z'
updated: '2026-12-18T02:55:19.689892016Z'
closed: '2026-12-18T02:55:19.689892016Z'
acceptance:
- title: Base-or-range, head and tip prompts complete over local branches, tags and HEAD
  done: true
- title: Text after the last .. or ... completes as its own Revision
  done: true
- title: Since and commit prompts use the same reader
  done: true
- title: Free text that is not a candidate is still accepted
  done: true
- title: ERT tests exercise the completion table directly; eldev test -B, lint and compile clean
  done: true
tags:
- settled
---

## Description

`revu-diff-range` reads its base-or-range and head with `read-string`, and so does the prompt that moves a range Review to a new tip (`revu--read-tip`). None of them complete, while `revu-diff-since` and `revu-diff-commit` already complete over `revu-diff-revision-names`. Typing `main..fea` should complete the end after the `..` the way magit's range prompt does.

### Decisions

Settled by the user (Jonas Rodrigues, 2026-12-18, "all agreed", "yes to all"):

- **One reader for every Revision prompt.** The base-or-range, head and tip prompts get completion, and the since and commit prompts move onto the same reader, so all five offer the same candidates.
- **Each end of a range completes.** A completion table function reports completion boundaries, so only the text after the last `..` or `...` is completed. No `completing-read-multiple` and none of magit's framework workarounds. The answer stays one string, which `revu--range-ends` already parses.
- **Candidates.** What `revu-diff-revision-names` returns (local branches and tags, no remotes), plus `HEAD`, added at the prompt. `revu-diff-revision-names` itself is unchanged.
- **Free text is accepted.** No required match: shas, `@{u}`, `main~3` and remote branches still go through, and `revu--resolve` refuses a name git can't resolve.
- **Defaults are unchanged.** No default for the base or range; `HEAD` for the head, the tip and the commit.
- **Tests** call the completion table directly (`"main..fea"` completes to `"main..feature"`, the same for `...`, free text and `HEAD` come through). Existing tests that stub `read-string` for these prompts move to stubbing `completing-read`.
- Reconciled at 6484acbfb2b90acd0d41e1cf9eb59fa66acae505.

## Notes

**2026-12-18T02:55:19.689892016Z**

Every Revision prompt completes over HEAD and the local branches and tags, through one reader: the base-or-range, head and tip prompts that used read-string, and the since and commit prompts. At the base prompt the text after the last .. or ... completes on its own, through completion boundaries. Free text is still taken; defaults unchanged.

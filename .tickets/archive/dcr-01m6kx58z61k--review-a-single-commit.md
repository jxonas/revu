---
id: dcr-01m6kx58z61k
title: Review a single commit
status: closed
type: feature
priority: 2
mode: afk
created: '2026-11-04T18:29:22.021945480Z'
updated: '2026-11-04T18:38:12.282671321Z'
closed: '2026-11-04T18:38:12.282671321Z'
acceptance:
- title: revu-diff-commit on HEAD opens the range Review from HEAD's first parent to HEAD, named P..C in abbreviated ids
  done: true
- title: The same commit opened through the magit Bridge resumes that Review
  done: true
- title: A root commit is refused with a user-error
  done: true
- title: A merge commit is diffed against its first parent
  done: true
- title: A Revision naming no commit is refused with the wording revu--resolve uses
  done: true
- title: The Bridge test asserts revu-magit-revision-plan returns a revu-diff-commit plan
  done: true
- title: revu-dispatch offers dc; README and CHANGELOG list the command
  done: true
- title: eldev test -B, eldev lint and eldev compile are clean
  done: true
---

## Description

A reviewer can review one commit without typing both ends of a range. Today only the magit Bridge can do this: `revu-magit-revision-plan` (revu-magit.el) maps a commit C onto `revu-diff-range` over `C^..C`. Outside magit, the reviewer has to type the parent and the commit into `revu-diff-range` by hand.

## Design

### Settled decisions

1. **A commit is a range, not a new Source kind.** Reviewing commit C opens a `range` Source over `P..C`, where P is C's first parent. No Sidecar schema change, no new reload path, no new name derivation.
2. **`revu-diff-commit`** is a new autoloaded entry command in revu.el. It prompts with `completing-read` over `revu-diff-revision-names` (local branches and tags), takes any free text, and defaults to `HEAD`. It has the same `NAME`/`PATHS` contract as `revu-diff-range`: `revu--name-argument` for the prefix argument, and PATHS only from Lisp.
3. **A root commit is refused** with the wording the Bridge uses today: "<rev> is a root commit; revu reviews a range with a base".
4. **A merge is diffed against its first parent** (`C^`), without comment.
5. **The derived name comes from resolved, abbreviated ids.** Resolve C and P, abbreviate both the way `revu-magit--abbreviate` does, and pass them to `revu-diff-range`. The name comes out as `P..C` in short ids, the same Review the Bridge opens. `HEAD` typed today never resumes as a different commit tomorrow.
6. **The magit Bridge delegates.** `revu-magit-revision-plan` returns `(revu-diff-commit REV nil FILES)` and drops its own parent lookup and root-commit refusal. The command's `user-error` is what the reviewer sees, as `revu-magit--run` already shows for a `refuse` plan. If the abbreviation helper is needed in revu.el, move it out of revu-magit.el rather than duplicating it.
7. **The header stays the range header** (`P subject .. C subject`). There is no special case in `revu--source-description`.
8. **No glossary or ADR change.** Reviewing a commit is reviewing the range from its first parent; Revision and Source already cover it.
9. **Wiring:** add `("dc" "a single commit" revu-diff-commit)` to the "Review something else" column of `revu-dispatch`. Add `revu-diff-commit` to all five README `:commands` lists, a README command-table row ("One commit, against its first parent.") and a CHANGELOG entry. No `revu-mode-map` key.

## Notes

**2026-11-04T18:38:12.282671321Z**

revu-diff-commit reviews one commit as the range Review from its first parent, named parent..commit in abbreviated ids; root commits and unknown revisions are refused. The magit Bridge's d c delegates to it, so both reach the same Review. It is dc in revu-dispatch and listed in README and CHANGELOG.

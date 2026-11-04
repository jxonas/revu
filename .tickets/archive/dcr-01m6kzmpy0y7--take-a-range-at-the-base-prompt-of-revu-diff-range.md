---
id: dcr-01m6kzmpy0y7
title: Take a range at the base prompt of revu-diff-range
status: closed
type: feature
priority: 2
mode: afk
created: '2026-11-04T19:12:44.992153998Z'
updated: '2026-11-04T20:11:57.123983923Z'
closed: '2026-11-04T20:11:57.123983923Z'
acceptance:
- title: Typing main..feature at the base prompt opens the main..feature Review without a head prompt, and resumes the Review typed as main then feature
  done: true
- title: Typing main...feature opens the Review from their merge-base to feature, named <abbrev-mergebase>..feature, the same Review the Bridge opens for that range
  done: true
- title: A three-dot range with no shared history is refused in the Bridge's wording
  done: true
- title: main.. reviews main..HEAD and ..feature reviews HEAD..feature
  done: true
- title: A base without a range still prompts for the head, defaulting to HEAD
  done: true
- title: The Bridge parses ranges through the shared function and its tests still pass
  done: true
- title: README and CHANGELOG mention the range at the base prompt
  done: true
- title: eldev test -B, eldev lint and eldev compile are clean
  done: true
---

## Description

Interactively, `revu-diff-range` (revu.el) asks for a base Revision and then a head Revision. A reviewer who already thinks of the Review as `main..feature` has to type it in two parts. When the first answer is a range, revu should take both Revisions from it and skip the head prompt.

## Design

### Settled decisions

1. **Only the prompt splits a range.** The `interactive` form of `revu-diff-range` parses what the reviewer typed at the first prompt. BASE and HEAD stay two Revisions for every Lisp caller (the Bridge, `revu-diff-commit`, the tests), and the function never splits its BASE argument.
2. **Two and three dots, parsed in one place.** The `A...B` / `A..B` matching in `revu-magit-plan` (revu-magit.el) moves out into a function that both the prompt and the Bridge call, so a range means the same thing whichever way it arrives. `A...B` reviews from where A and B last diverged (`revu-diff-merge-base`) to B, and is refused when they share no history, in the Bridge's wording.
3. **A missing end is HEAD**, as in git and `revu-magit--endpoint`: `main..` is main..HEAD and `..feature` is HEAD..feature. A bare `..` falls through to the existing "changes nothing" refusal.
4. **Name.** `A..B` is passed on as typed, so its derived name matches typing A and B at the two prompts and it resumes that Review. For `A...B` the base is the merge-base abbreviated with `revu--abbreviated-revision`, so the name is `<abbrev-mergebase>..B`, the same Review the Bridge opens.
5. **Prompt text** becomes "Base revision or range: ". Input without a range still leads to the "Head revision: " prompt, which still defaults to HEAD.
6. **No glossary or ADR change.** A range is notation for two Revisions, not a concept of its own.
7. **Wiring:** README and CHANGELOG mention that the base prompt takes a range.

## Notes

**2026-11-04T20:11:57.123983923Z**

revu-diff-range's first prompt takes a range: A..B is both Revisions and skips the head prompt, A...B reviews B from the merge-base under the name the Bridge gives it, and an end left out is HEAD. The prompt and the magit Bridge parse ranges through one function, revu--range-ends, which also refuses a three-dot end naming no commit as naming nothing. A head passed from Lisp with no base is kept.

---
id: dcr-01m3pnes4sza
title: Hide Ignored paths in a Review
status: closed
type: feature
priority: 2
mode: afk
created: '2026-09-29T13:25:22.713126691Z'
updated: '2026-09-29T13:46:50.999116013Z'
closed: '2026-09-29T13:46:50.999116013Z'
parent: dcr-01m3pnes22p3
acceptance:
- title: With .review/ignore present, matching files are absent from a diff Review by default
  done: true
- title: Palette i shows and hides them again without changing the Sidecar or the Review name
  done: true
- title: A defcustom turns the default off
  done: true
- title: Untracked, renamed and deleted paths are matched as described
  done: true
- title: The header counts hidden paths and hidden paths with Annotations
  done: true
- title: Export still includes Annotations on Ignored paths
  done: true
- title: README and CHANGELOG describe the filter; eldev test -B, lint and compile are clean
  done: true
---

## Description

A Review of a diff hides the files that the repository's `.review/ignore` (legu's ignore list, in gitignore syntax) says are not worth reading. See **Ignored path** in CONTEXT.md.

- This is a view filter, not a Narrowing. The Source, the Review and its Sidecar still hold every path. Compose it through the `keep-p` seam of `revu-render-diff`, next to hide-reviewed and annotated-only.
- On by default when `.review/ignore` exists. A defcustom turns the default off, and palette `i` in `revu-dispatch` toggles it per buffer.
- Patterns come from the working tree's `.review/ignore`, even in a range Review.
- Each path is matched whether or not git tracks it: the new path of a rename or an addition, the old path of a deletion. git does the gitignore matching, as legu does with `git ls-files -i --exclude-from=.review/ignore`. Untracked paths need a form of that call that covers them too.
- The buffer header says how many paths are hidden and how many of those carry Annotations.
- Export is unaffected: it renders the Review, not the buffer (ADR-0006).
- Without `.review/ignore`, or outside git, nothing is hidden.

## Notes

**2026-09-29T13:46:50.999116013Z**

A diff Review hides the paths .review/ignore matches, on by default (revu-hide-ignored) and toggled per buffer with palette i. git matches every path through a throwaway index (git ls-files -i -c --exclude-from), so untracked, renamed (new path), deleted (old path) and range paths all match against the worktree's list. The filter composes through keep-p, the header adds an Ignored line (hidden paths, how many carry Annotations), and Sidecar and Export are untouched. ADR-0010 amended for the third palette-only filter; README and CHANGELOG updated.

---
id: dcr-01m3pnes7jnv
title: Take Coverage marks from a Review
status: open
type: feature
priority: 2
mode: afk
created: '2026-09-29T13:25:22.802556826Z'
updated: '2026-09-29T13:25:22.802556826Z'
parent: dcr-01m3pnes22p3
acceptance:
- title: m on a hunk of a working-tree Review runs legu mark path:start-end over the hunk's new side and takes its Reviewed mark
  done: false
- title: m on a hunk whose new side no longer matches disk refuses and writes nothing
  done: false
- title: A range Review on a clean checkout of its head can be marked
  done: false
- title: A run over several hunks is all or nothing on the content check
  done: false
- title: C-u m on a file marks the whole file
  done: false
- title: Missing .review/ or legu executable gives a clear user-error
  done: false
- title: Tests stub the legu process; README and CHANGELOG describe the command; eldev test -B, lint and compile are clean
  done: false
---

## Description

Mark the hunk, file or run of headings at point as read in legu, from inside a Review. See **Coverage mark** in GLOSSARY.md and ADR-0014.

- One Coverage mark per hunk, over the hunk's whole new side including context lines. A deletion-only hunk marks its surrounding context. A hunk with an empty new side is skipped with a message.
- On a file heading: one mark per hunk. With `C-u`: a single `legu mark <path>` over the whole file. A plain-file Source marks the whole file.
- Gate: a hunk may be marked only when its new-side lines equal the file on disk at those line numbers, whatever the Source kind. A mark over several hunks checks every one first and writes nothing if any fails, naming the ones that failed.
- Writes go only through the `legu` executable, run asynchronously. revu never writes `.review/` and does not depend on legu.el. When legu.el is loaded, call its refresh for the file if that is cheap; otherwise skip it.
- Taking a Coverage mark also takes that hunk's Reviewed mark (fold and move to the next sibling, as `r` does). A Reviewed mark never takes a Coverage mark.
- Available whenever the project has `.review/` and `legu` is on PATH. With neither, the command says which is missing. There is no opt-in mode.
- Show legu's stderr warnings in the echo area (e.g. excluded by .review/ignore, not tracked by git). Show its errors as well, including a signed store with no key. If the CLI fails partway through a multi-hunk mark, name the hunks that did land.
- Keys: `m` in `revu-mode-map`, `m` in `revu-dispatch`, `gm` in the evil bindings.

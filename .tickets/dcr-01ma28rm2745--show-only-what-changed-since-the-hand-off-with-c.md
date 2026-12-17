---
id: dcr-01ma28rm2745
title: Show only what changed since the Hand-off with c
status: open
type: feature
priority: 1
mode: afk
created: '2026-12-17T15:08:37.820424421Z'
updated: '2026-12-17T16:10:46.592984502Z'
parent: dcr-01ma28gnxmzg
acceptance:
- title: c leaves only new and changed hunks and those holding an unsettled Annotation, and c again restores the rest
  done: false
- title: A file with nothing to show is hidden whole, and file and orphaned Annotations that are unsettled stay visible
  done: false
- title: Header figures are the same with the filter on and off
  done: false
- title: The filter combines with the other three
  done: false
- title: Before the first Hand-off, c says there is nothing to compare with and changes nothing
  done: false
- title: When nothing changed since the Hand-off, c says so
  done: false
- title: c is in both maps and the palette, ADR-0010 is amended, and README and CHANGELOG describe it
  done: false
- title: eldev test -B, eldev lint and eldev compile are clean
  done: false
deps:
- dcr-01ma28rk9zxk
- dcr-01ma28rkvdbs
---

## Description

The new lines are marked, but the second pass still means scrolling past everything that did not change.

### What to build

c hides every hunk that is unchanged since the Hand-off, and c again shows them. A hunk holding an unsettled Annotation stays. A file with nothing left to show is hidden whole.

### Decisions

- Point 9 of the spec's implementation decisions. It is a view like the other filters: buffer-local, never persisted, and it changes no header figure.
- It combines with the other filters, and a hunk is shown only when all of them keep it.
- A file with no hunks, such as a binary file or a pure rename, counts as unchanged when the saved diff has it the same.
- c is bound in the canonical map, in evil's normal and motion states, and in the palette.

Settled by the user in the revu /iris session (2026-12-17T16:09Z, "all as recommended"), approving the ADR amendment drafts and the answers on /home/jonasrodrigues/wikis/revu/mandates/2026-12-17-land-review-again-epic-report.md:

- Add this amendment to `docs/adr/0010-keymap-and-first-party-evil-bindings.md`, as a new section at the end. The text is approved verbatim; the comment line names the target and is not part of the ADR:

    ~~~markdown
    <!-- docs/adr/0010-keymap-and-first-party-evil-bindings.md, a new section at the end -->
    ## Amendment: `c` filters to what changed since the Hand-off, and has a key

    The three filters above live in the palette alone because they are seldom
    wanted. Showing only what changed since the Hand-off is wanted on every second
    pass, which is the pass it exists for, so it is the first filter with a key:
    `c`, in the canonical map, in normal and motion states, and in the palette.
    Otherwise it is a filter like the others: buffer-local, never persisted, and
    it changes no figure in the header. It combines with them, so a hunk shows
    only when every filter keeps it, and it keeps a hunk that holds an unsettled
    Annotation. In evil, `c` is the change operator, which a read-only render has
    no use for, and it is no motion.
    ~~~

The whole spec is the parent epic, dcr-01ma28gnxmzg.


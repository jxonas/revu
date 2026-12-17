---
id: dcr-01ma28rm2745
title: Show only what changed since the Hand-off with c
status: closed
type: feature
priority: 1
mode: afk
created: '2026-12-17T15:08:37.820424421Z'
updated: '2026-12-17T18:41:22.824510729Z'
closed: '2026-12-17T18:41:22.824510729Z'
parent: dcr-01ma28gnxmzg
acceptance:
- title: c leaves only new and changed hunks and those holding an unsettled Annotation, and c again restores the rest
  done: true
- title: A file with nothing to show is hidden whole, and file and orphaned Annotations that are unsettled stay visible
  done: true
- title: Header figures are the same with the filter on and off
  done: true
- title: The filter combines with the other three
  done: true
- title: Before the first Hand-off, c says there is nothing to compare with and changes nothing
  done: true
- title: When nothing changed since the Hand-off, c says so
  done: true
- title: c is in both maps and the palette, ADR-0010 is amended, and README and CHANGELOG describe it
  done: true
- title: eldev test -B, eldev lint and eldev compile are clean
  done: true
deps:
- dcr-01ma28rk9zxk
- dcr-01ma28rkvdbs
tags:
- settled
---

## Description

The new lines are marked, but the second pass still means scrolling past everything that did not change.

### What to build

c hides every hunk that is unchanged since the Hand-off, and c again shows them. A hunk holding an unsettled Annotation stays. A file with nothing left to show is hidden whole, but a file that holds an unsettled Annotation on the file or an orphaned one stays, with that Annotation under its heading. A file with no hunks, such as a binary file or a pure rename, stays when the diff at the Hand-off did not have it the same. The filter is a view like the other three: it belongs to the buffer, is never saved, survives a reload and a render, changes no header figure, and combines with them, so a hunk shows only when every filter keeps it. Before the first Hand-off, and in a patch or plain-file Review, c says there is nothing to compare with and changes nothing. When nothing changed since the Hand-off, c turns the filter on all the same and says that nothing has changed.

Out:

- Patch and plain-file Reviews: they keep no diff at the Hand-off (the epic's Out of Scope), so c says there is nothing to compare with.
- Gone hunks: counted in the header and never drawn (the epic's Out of Scope), so c has nothing of them to show.
- A mode change on a file with no hunks: the parser keeps no file mode, so a mode flipped again since the Hand-off reads as the same file.
- Annotations on the Review and on a file the Source does not carry: they render outside every file section, so no filter hides them, c included.

### Decisions

- Point 9 of the spec's implementation decisions. It is a view like the other filters: buffer-local, never persisted, and it changes no header figure.
- It combines with the other filters, and a hunk is shown only when all of them keep it.
- A file with no hunks, such as a binary file or a pure rename, counts as unchanged when the saved diff has it the same: a file there with the same path, old path and status, and no hunks either.
- c is bound in the canonical map, in evil's normal and motion states, and in the palette.
- The filter lives in `revu-since.el`, beside the comparison it reads, as hide-Ignored lives in `revu-ignore.el`: a buffer-local `revu-since-changed-only`, `revu-since-keep-p` that wraps the KEEP-P the render reads, and the command `revu-since-toggle`. Not in `revu.el`, which is past 1000 lines and has its own split ticket (dcr-01ma2k44kmgj). `revu.el` only threads `revu--since` into the composition, between hide-Ignored and the Reviewed filters. The loading cycle is broken with `defvar` and `declare-function`, as `revu-ignore.el` does.
- The render's KEEP-P is called with the Placements on a section, nil for none, instead of a flag saying whether any Annotation is on it. The c filter needs to tell a settled Annotation from an unsettled one, and the render already holds the Placements. The existing filters read the list as the flag they had, so annotated-only and hide-Ignored keep their behaviour.
- The comparison records the paths of files with no hunks that the saved diff does not have the same, once per comparison, so a render compares nothing. `revu-since-kept-p` keeps a hunk that is new or changed, and a file with such a hunk or in that set.
- A section stays when the comparison keeps it or an unsettled Annotation is on it. Settled is read from the Placement's Annotation, so a hunk whose only Annotation is settled is hidden.
- With the filter on and no comparison (the kept diff lost, then a reload), the filter keeps everything. c then turns it off.
- "Nothing changed" is what the header's Hand-off line calls "no hunk changed": no hunk changed, new or gone, and no file without hunks differs, leaving out hidden Ignored paths as the header does. The filter goes on all the same, because ADR-0010's amendment makes it a filter like the others and they always toggle.
- Messages: "Hunks unchanged since the Hand-off are hidden" and "... are shown", "There is no Hand-off to compare with", and "Nothing has changed since the Hand-off".
- In the palette, c sits in the Reviewed column beside the other three filters, as "only what changed since the Hand-off".
- The ADR-0010 amendment is the text quoted below, verbatim. The README gains a row in the keys table and a paragraph under "What is new since the Hand-off". The CHANGELOG gains an Added entry. The "five commands only the palette reaches" lists in the README, the keymap commentary and `revu-dispatch` stay as they are, because c has a key.
- Door sweep: it does not apply. The slice adds a view filter and refuses no work; the landing docs add no trigger.
- Third-party library: none is worked around.

Class sweep:

- Class: every place that decides which section of a Review buffer is rendered, and every place that lists the keys or filters a Review is driven by.
- Searches: `grep -n "keep-p" revu*.el` finds `revu-render-diff`, `revu-reviewed-keep-p`, `revu-ignore-keep-p` and `revu-render`. `grep -n "toggle-hide-reviewed\|toggle-annotated-only\|revu-ignore-toggle" revu*.el test/*.el README.md` finds the palette, the README palette sentence and the keymap tests. `grep -n '"W"\|(kbd "W")' revu-keymap.el` finds the canonical map and the evil block.
- Mechanism: wrap the render's KEEP-P, as hide-Ignored does. The class-wide mechanism would be one filter registry that composes every filter. That is not adopted: four wrappers do not need one.
- `revu-render-diff`: in. It passes the Placements instead of the flag.
- `revu-reviewed-keep-p` and `revu-ignore-keep-p`: in. Only the name of their second argument changes.
- `revu-render` in `revu.el`: in. It composes `revu-since-keep-p`.
- Canonical map, evil block, palette, README keys table, keymap commentary, evil docstring, and the keymap tests for the canonical map, evil and the palette: in.
- The palette-only lists (README, keymap commentary, `revu-dispatch` docstring, `revu-dispatch-is-the-only-way-to-five-commands`): out. c has a key, so it is not palette-only.
- Header figures: out. `revu--header` reads no KEEP-P, which the header test asserts.
- Export and the chat Export: out. They render the Review, not the buffer (ADR-0006).

Trial (scratch worktree detached at 75f82a1, removed after; eldev compile, then eldev test -B: 452/452 pass, eldev lint: "Linters have no complaints"). Each criterion has its test in `test/revu-since-test.el` or `test/revu-keymap-test.el`:

- c keeps only new and changed hunks and those holding an unsettled Annotation, a settled one keeps nothing, a reload keeps the filter on, c again restores every file and hunk, the Sidecar gains no field, and a reopened Review starts with the filter off: `revu-since-c-leaves-only-what-changed-and-c-again-restores`, pass.
- A file with nothing to show is hidden whole, and an unsettled file Annotation and an orphaned one keep their file until each is settled: `revu-since-c-hides-a-file-whole-but-keeps-unsettled-file-annotations`, pass.
- A pure rename the Hand-off had is hidden, and one made since stays: `revu-since-c-keeps-a-file-without-hunks-only-when-it-differs`, pass.
- The header text is the same with the filter on and off: `revu-since-c-changes-no-header-figure`, pass.
- It combines with annotated-only, hide-reviewed and hide-Ignored: `revu-since-c-combines-with-the-other-filters`, pass.
- Before the first Hand-off c says "There is no Hand-off to compare with" and the buffer text is unchanged: `revu-since-c-before-the-first-hand-off-changes-nothing`, pass.
- With nothing changed, c says "Nothing has changed since the Hand-off": `revu-since-c-says-when-nothing-changed`, pass.
- c in the canonical map, the evil map and the palette: the three keymap tests, extended, pass.
- Trial patch: `/tmp/refine-dcr-01ma28rm2745-trial.patch`, 11 files: CHANGELOG.md, README.md, docs/adr/0010-keymap-and-first-party-evil-bindings.md, revu-ignore.el, revu-keymap.el, revu-render.el, revu-reviewed.el, revu-since.el, revu.el, test/revu-keymap-test.el, test/revu-since-test.el. It applies to 75f82a1. The touched-Annotation slice (dcr-01ma28rm9er8) was being landed in the main checkout at the same time and edits CHANGELOG.md, README.md, revu-render.el and revu.el, so a lander after it merges those hunks by hand.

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

## Notes

**2026-12-17T18:40:10.919932156Z**

c shows only what changed since the Hand-off: hunks new or changed, hunks holding an unsettled Annotation, and files without hunks that differ; c again shows everything. A buffer-local view filter in revu-since.el, composed in revu-render, bound in the canonical map, evil and the palette; ADR-0010 amended, README and CHANGELOG updated.

**2026-12-17T18:41:22.824510729Z**

c shows only what changed since the Hand-off: hunks new or changed, hunks holding an unsettled Annotation, and files without hunks that differ; c again shows everything. A buffer-local view filter in revu-since.el, composed in revu-render, bound in the canonical map, evil and the palette; ADR-0010 amended, README and CHANGELOG updated.

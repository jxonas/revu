---
id: dcr-01ma28rjwcfb
title: Copy only new Annotations for a chat with W
status: open
type: feature
priority: 1
mode: afk
created: '2026-12-17T15:08:36.615454850Z'
updated: '2026-12-17T16:38:01.855570088Z'
parent: dcr-01ma28gnxmzg
acceptance:
- title: W copies unsent Annotations in the shape above, with Kind, number and quoted lines, and includes Annotations on the whole Review
  done: false
- title: A second W copies only what was added or edited since, and an edited Annotation keeps its number
  done: false
- title: A prefix argument copies every Annotation
  done: false
- title: With nothing to copy, W says so and leaves the kill ring and the Sidecar alone
  done: false
- title: Numbers show in the buffer, survive a reload, and are not reused after a deletion
  done: false
- title: Removed lines, long ranges, file Annotations, orphans and multi-line bodies are copied as decided
  done: false
- title: The header counts the Annotations not yet handed over
  done: false
- title: With the Sidecar changed on disk, W refuses and the kill ring is as it was
  done: false
- title: A Sidecar without the new fields opens as before, and unknown fields survive a Hand-off
  done: false
- title: The revdiff copy is on w in the palette, and E's output is unchanged
  done: false
- title: GLOSSARY gains Hand-off, ADR-0006 and ADR-0010 are amended, and README and CHANGELOG describe the new W
  done: false
- title: eldev test -B, eldev lint and eldev compile are clean
  done: false
deps:
- dcr-01ma28rj6ss2
---

## Description

W copies every Annotation each time, including those the agent has dealt with. It drops Annotations on the Review as a whole and does not tell a change from a note.

### What to build

W copies the Annotations not yet handed over, in a form made for an agent's chat. Each has a number the agent can answer by, and the buffer shows the same number. A prefix argument copies all of them. This moment is the Hand-off.

~~~markdown
Review of main..feature at ec4ec1f

1. [change] the whole Review
   Split this into two commits.

2. [question] a.txt:20
   > line 20 v1
   Why not a constant?
~~~

### Decisions

- Points 5, 6 and 7 of the spec's implementation decisions, except for saving the diff, which is a later ticket.
- It is a new exporter, not a variant of the revdiff one. The revdiff kill-ring command stays and moves to the palette only, on w. E does not change.
- Items run Review-wide first, then by path and line. Two Annotations on one line are two items.
- A removed line says so and gives its old line number. A file Annotation has no quote. A range longer than ten lines is shortened in the middle. An orphaned Annotation quotes the text it was made on and says it was not found. A multi-line body is indented under its item.
- The first line names other Source kinds in the header's terms.
- Numbers are given at the first copy, in copy order. The Review keeps the next number, so a deleted one is not reused. Editing a body clears the sent field, and the number stays.
- The new Sidecar fields are optional and checked for type. The schema stays at 1.
- The write guard comes first and the kill ring last, with the Sidecar write and the render between them.

Settled by the user in the revu /iris session (2026-12-17T16:09Z, "all as recommended"), approving the ADR amendment drafts and the answers on /home/jonasrodrigues/wikis/revu/mandates/2026-12-17-land-review-again-epic-report.md:

- Add this amendment to `docs/adr/0006-revdiff-export-renders-the-resolved-present.md`, as a new section at the end. The text is approved verbatim; the comment line names the target and is not part of the ADR:

    ~~~markdown
    <!-- docs/adr/0006-revdiff-export-renders-the-resolved-present.md, a new section at the end -->
    ## Amendment: `W` is a chat Export of its own, and copying it is the Hand-off

    The kill-ring sink copied every Annotation each time, dropped those on the
    Review as a whole, and could not tell a `change` from a `note`, because
    revdiff's format cannot. Those are the losses that matter to a reviewer
    pasting into an agent's chat. So `W` runs a new exporter over the same record,
    as this ADR already allows, and not a variant of the revdiff one. The pair
    above stands: `revu-export-kill` still puts the revdiff rendering on the kill
    ring, now from the palette only (ADR-0010's amendment), and `E`'s output does
    not change.

    The chat Export opens with the Source, named as the header names it, and the
    commit read. Each item has a number, its Kind and the lines it is about,
    quoted, so that the agent can answer by number and find a line after the
    numbers shift. Annotations on the Review as a whole are kept and come first,
    then the rest by path and line. Two Annotations on one line are two items.
    - A removed line says so and gives its old line number.
    - A file Annotation has no quote.
    - A range longer than ten lines is shortened in the middle.
    - An orphaned Annotation quotes the text it was made on and says that text was not found.
    - A multi-line body is indented under its item.

    Copying is the **Hand-off**, and unlike any Export before it, it writes the
    Sidecar. Each Annotation copied gets a number at its first copy, in copy
    order, and is marked as sent. The Review keeps when the last Hand-off was and
    the next number to give, so a deleted number is never reused. `W` copies only
    what has not been handed over. Editing a body clears its sent mark, so the
    correction is copied again under the number it kept. A prefix argument copies
    every Annotation. With nothing to copy there is no Hand-off: `W` says so and
    leaves the kill ring and the Sidecar alone. Because it writes, the write guard
    (ADR-0007) is checked first; the Sidecar is written and the buffer rendered
    next, and the kill ring is set last, so a refusal leaves the reviewer's last
    kill in place.

    Every new field is optional and checked for type like any other. The schema
    stays at 1.
    ~~~

- Add this amendment to `docs/adr/0010-keymap-and-first-party-evil-bindings.md`, as a new section at the end. The text is approved verbatim; the comment line names the target and is not part of the ADR:

    ~~~markdown
    <!-- docs/adr/0010-keymap-and-first-party-evil-bindings.md, a new section at the end -->
    ## Amendment: `W` is the chat Export, and the revdiff copy moves to `w` in the palette

    `W` now copies for an agent's chat (ADR-0006's amendment). It is the key a
    reviewer presses on every pass, while the revdiff copy is wanted only by
    revdiff's own tools. So `W` runs the chat Export in both maps and the palette,
    and `revu-export-kill` keeps a place in the palette alone, on `w`. The
    exception the `W` amendment above names still holds, for the same reason:
    `E` and `W` are the Export keys, and both keep their letters over evil's
    WORD motions.
    ~~~

- Rename the older lowercase "hand-off"/"handoff" uses, which mean handing an agent the path plus its contract, to "the path and its contract": ADR-0006 line 45, ADR-0007 line 32, revu-export.el:73, 257-269 and 312, README.md:283 and CHANGELOG.md:62. "Hand-off" then means only the copy W makes.
- JSON key names: the ADRs describe fields in prose only, and this slice picks the keys for the number, the sent mark, the time of the last Hand-off and the next number.

Settled by the user in the revu /iris session (2026-12-17T16:37Z, "Aprove all five"), approving the glossary entries G1-G5 under "Glossary entries" on /home/jonasrodrigues/wikis/revu/mandates/2026-12-17-land-review-again-epic-report.md:

- Add this entry (G1) to `GLOSSARY.md`'s `## Language` list, after the **Export** entry, which is the last one: a Hand-off is the one Export that writes the Sidecar, so it reads best beside Export. The text is approved verbatim, without the indent:

    ~~~markdown
    **Hand-off**:
    The moment the reviewer copies Annotations for an agent's chat with `W`.
    Each Annotation copied is marked as sent and keeps the number it was given.
    _Avoid_: Send, submit, handoff (the path and its contract)
    ~~~

The whole spec is the parent epic, dcr-01ma28gnxmzg.

---
id: dcr-01ma28rjwcfb
title: Copy only new Annotations for a chat with W
status: open
type: feature
priority: 1
mode: afk
created: '2026-12-17T15:08:36.615454850Z'
updated: '2026-12-17T15:08:36.615454850Z'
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

The whole spec is the parent epic, dcr-01ma28gnxmzg.

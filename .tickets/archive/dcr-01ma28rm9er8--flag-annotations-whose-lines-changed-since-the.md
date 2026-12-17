---
id: dcr-01ma28rm9er8
title: Flag Annotations whose lines changed since the Hand-off
status: closed
type: feature
priority: 1
mode: afk
created: '2026-12-17T15:08:38.036060951Z'
updated: '2026-12-17T18:24:42.724207722Z'
closed: '2026-12-17T18:24:42.724207722Z'
parent: dcr-01ma28gnxmzg
acceptance:
- title: A handed-over Annotation whose line the agent edited is flagged as touched, and one whose line is the same is not, even when it moved
  done: true
- title: An edit in the middle of a range flags its Annotation
  done: true
- title: Unsent and settled Annotations are never flagged, nor are those on a file or the whole Review
  done: true
- title: The header counts touched Annotations
  done: true
- title: 'One test covers the whole exchange: annotate, copy, commit on the branch, move the tip, see what is new and touched, settle, add an Annotation, and copy only that one'
  done: true
- title: GLOSSARY gains Touched, and README describes the second pass from start to finish
  done: true
- title: eldev test -B, eldev lint and eldev compile are clean
  done: true
deps:
- dcr-01ma28rjej76
- dcr-01ma28rk9zxk
- dcr-01ma28rkvdbs
tags:
- settled
---

## Description

After the agent has worked, the reviewer wants to check first the Annotations it seems to have acted on. Today a Review after a Hand-off marks the lines new since it and draws each Annotation's Anchor state (`fresh`, `moved`, `orphaned`), but nothing says which handed-over Annotation the agent's change reached.

### What to build

An Annotation that was handed over, is not settled, and whose lines have changed since is flagged as touched: its heading says `touched` beside its Anchor state, and the header's Annotations line counts them (`, N touched`). Its lines have changed when its Anchor was orphaned, when the text it was anchored on is no longer at the line it was located on, or when a line in its range is new since the Hand-off. An Annotation whose line is the same is not touched, even when it moved. Annotations on a file or on the whole Review, Annotations not handed over and settled ones are never touched. The reviewer still decides whether it is done: touched does not settle. README describes the second pass from start to finish, and the one test of the whole exchange completes the spec.

Out:
- The c filter (dcr-01ma28rm2745): its own slice; touched does not change what c keeps.
- W and C-u W do not say touched in the chat copy, and the revdiff Export, the resume echo, the annotated-only filter and the Ignored figure do not mention it: the approved chat shape (epic point 5) has no such word, and a touched Annotation is sent, so W leaves it out unless a prefix argument asks for it.
- Touched compares with the text the Anchor recorded when the Annotation was made, as the approved rule says. A line that changed between annotating and the Hand-off makes the Annotation touched from that Hand-off on.
- An Annotation an agent appended with no Anchor has no recorded text, so only a new line in its range or orphaning touches it.
- An Annotation on a removed line is read from the base blob, which never moves, so its text stays at its line; it is touched only when orphaned or when a removed line of its range is new since the Hand-off.
- In a worktree Review, a line the agent committed out of the diff keeps its text, so its Annotation is not touched: its line did not change.
- The header's touched figure counts every Annotation of the Review, hidden Ignored paths included, as the orphaned figure beside it does.

### Decisions

- Point 10 of the spec's implementation decisions.
- An Annotation is touched when the text it was anchored on is no longer at its Placement, or when a line in its range is new since the Hand-off. An orphaned one that was handed over is touched.
- It is derived and never persisted. It is shown beside the Anchor state, which keeps its meaning: an Annotation can be fresh by its context and still touched.
- Annotations on a file or on the whole Review are never touched.
- This ticket completes the spec, so it carries the test of the whole exchange.

Settled by the user in the revu /iris session (2026-12-17T16:37Z, "Aprove all five"), approving the glossary entries G1-G5 under "Glossary entries" on /home/jonasrodrigues/wikis/revu/mandates/2026-12-17-land-review-again-epic-report.md:

- Add this entry (G4) to `GLOSSARY.md`'s `## Language` list, directly after the **New since the Hand-off** entry, since a Touched Annotation is one whose lines are new since the Hand-off. The text is approved verbatim, without the indent:

    ~~~markdown
    **Touched**:
    A handed-over, unsettled Annotation whose lines have changed since the
    Hand-off. Derived, never persisted.
    _Avoid_: Stale, outdated, moved (an Anchor state)
    ~~~

Assumed (carried by the approvals above; the code's conventions decide):

- Handed over is the `sent` field: an Annotation edited after its Hand-off has `sent` cleared and is not touched until the next W sends it again. Not settled is the `settled` field absent.
- `revu-annotate.el` derives it, beside the Anchor state, in `revu-annotate-placements`, which gains an optional last argument SINCE (the buffer's `revu--since`). Each `revu-render-placement` gains a `touched` slot. `revu-render` in `revu.el` passes `revu--since`; the other callers (`revu-chat.el`, `revu-export.el`, `revu-keymap.el`) pass none and never read the slot. Depth: one more derived fact in the one function that derives where and how an Annotation stands; the render only draws it and the header only counts it, as with Anchor state.
- `revu-anchor-text-at-p` in `revu-anchor.el`, a pure function of content: the Anchor's recorded line is at LINE, and for a range its first line at LINE and its last at END, compared to the character. A whitespace-only edit is an edit, so it touches (the ladder's third rung finds such a line but its text is not the recorded text). The content is the one the ladder already read, from the same cache, so nothing is read twice.
- A line of the range is new when `revu-since-line-new-p` says so for the path the Annotation belongs to now, with Origin `removed` for a removed-line Target and `added` for any other (a context line cannot be new; an added line is numbered as a context line is). A single line is a range of one.
- With no comparison (a patch, a plain file, before the first Hand-off's diff, or a missing or unreadable kept diff) only the text half applies. A plain-file Annotation whose line was edited after W is touched.
- Drawing: the heading reads `<kind>[ #N] touched [<state>]`; the word sits where `settled` would, and the two never meet. It is in `revu-new-since`, the Hand-off face, whose docstring now names it; the word carries the flag without colour.
- Header: `revu-header` gains a `touched` slot, filled by `revu--header` from the Placements; the Annotations line gains `, N touched` after `, N not handed over` and before `, N settled`, in `revu-new-since`, while N is above zero.
- Docs: the G4 entry appended verbatim after **New since the Hand-off**; README gains `### The second pass` under the chat section, after "What is new since the Hand-off", walking W, the agent's commit, u or g, reading what is new, checking touched first, S, and W again; CHANGELOG gains an Added entry.
- Cost: one more split of the already-read content per handed-over, unsettled line or range Annotation per render, and one hash lookup per line of its range. No bound is claimed; the render cost test passes unchanged.
- Tests: `test/revu-touched-test.el` through the entry commands, the last test the whole exchange over a range Review.

Class sweep:

- Class: every place that derives or shows how an Annotation stands now (its Anchor state), and every count of Annotations the header shows; plus the docs that list the derived states.
- Searches: `rg -n "revu-render-placement-state" revu*.el`, `rg -n "revu-annotate-placements" revu*.el`, `rg -n "derived|Anchor state" GLOSSARY.md docs/adr`.
- Mechanism: the change at each site. Class-wide mechanism, for information: none needed; every derivation already goes through `revu-annotate-placements`.
- `revu-render-annotation` heading (state badge): **in**, draws `touched`.
- `revu--header` (`:orphaned` from Placements): **in**, `:touched` beside it.
- `revu-render` in `revu.el` calling `revu-annotate-placements`: **in**, passes `revu--since`.
- `revu--resumed-message` (orphaned in the resume echo): **out**, see Out.
- `revu-chat.el` (orphaned quote, and its Placements): **out**, see Out.
- `revu-export.el` and `revu-keymap.el` (RET) Placements: **out**, they read the line and the state, not touched.
- GLOSSARY: **in**, G4. ADR-0003's and ADR-0004's Anchor-state paragraphs, ADR-0009's derived Reviewed states and ADR-0005's amendment on what is new: **out**, touched changes no Anchor state (the approved decision above) and no ADR names it.

Door sweep: does not apply; the slice adds no rule that refuses or allows anything, only a derived flag and a count.

Upstream check: no third-party library workaround; does not apply.

Trial (2026-12-17, scratch worktree detached at 893e7f9, removed after; the patch also applies to e1fe54b):

- A handed-over Annotation on `+alpha seven in the worktree`, after a line is added above it and its line is rewritten, reads `question #N touched [moved]`; one on ` alpha nine`, moved by the same line, reads `[moved]` with no `touched`; the header's Annotations line ends `, 1 touched`: pass (`revu-touched-flags-an-edited-line-and-not-a-moved-one`).
- A handed-over Annotation whose line is deleted reads `touched [orphaned]`: pass (`revu-touched-flags-an-orphaned-annotation-that-was-handed-over`).
- A range over ` alpha six` to ` alpha eight`, its middle line rewritten after W, reads `touched [fresh]`: pass (`revu-touched-flags-an-edit-in-the-middle-of-a-range`).
- An Annotation made after W, a settled one, one on alpha.txt and one on the Review, all with their lines edited, show no `touched` anywhere in the buffer: pass (`revu-touched-never-flags-unsent-settled-file-or-review-annotations`).
- A plain-file Review keeps no diff, and its edited line's Annotation reads `touched`: pass (`revu-touched-flags-an-edited-line-of-a-plain-file`).
- The whole exchange over main..feature with main checked out: annotate the Review, a line and a context line; W copies all three; a commit on feature adds `alpha zero` and rewrites line 3; the header says `feature is 1 commit ahead`; u moves the tip; `+alpha zero` and `+alpha three fixed` are marked, `Hand-off: 1 hunk: 1 changed`, the rewritten line's Annotation reads `touched [moved]` and the others do not, `, 1 touched`; S settles it and the header drops `touched`; a new Annotation on `+alpha zero` is the only one the next W copies: pass (`revu-touched-follows-the-whole-exchange-with-an-agent`).
- The same test file against 893e7f9 without the code: four of six fail; the never-flagged test passes there, as it should (the plain-file test was added after that run).
- `eldev compile`: no warnings. `eldev lint`: no complaints. `eldev test -B`: 451 tests, 451 as expected. The docstring-apostrophe grep finds only the existing plural possessive.
- No commit hook: the repository has no hooks and the trial changes none.
- Design skeptic: not run; the door-sweep trigger does not apply.
- Trial patch: `/tmp/refine-dcr-01ma28rm9er8-trial.patch`, against 893e7f9, 8 files: CHANGELOG.md, GLOSSARY.md, README.md, revu-anchor.el, revu-annotate.el, revu-render.el, revu.el and the new test/revu-touched-test.el. `git apply --check` passes on 893e7f9 and on e1fe54b.
- Carried forward from the old Decisions: every line and the G4 approval verbatim; none retired.

The whole spec is the parent epic, dcr-01ma28gnxmzg.

## Notes

**2026-12-17T18:24:42.724207722Z**

Touched Annotations ship: a handed-over, unsettled line or range Annotation whose text left its line, whose range holds a line new since the Hand-off, or that was orphaned says touched beside its Anchor state, and the header counts them. GLOSSARY gains Touched, README the second pass, and one test covers the whole exchange.

---
id: dcr-01ma28rjwcfb
title: Copy only new Annotations for a chat with W
status: closed
type: feature
priority: 1
mode: afk
created: '2026-12-17T15:08:36.615454850Z'
updated: '2026-12-17T18:09:41.688649129Z'
closed: '2026-12-17T17:27:57.534464214Z'
parent: dcr-01ma28gnxmzg
acceptance:
- title: W copies unsent Annotations in the shape above, with Kind, number and quoted lines, and includes Annotations on the whole Review
  done: true
- title: A second W copies only what was added or edited since, and an edited Annotation keeps its number
  done: true
- title: A prefix argument copies every Annotation
  done: true
- title: With nothing to copy, W says so and leaves the kill ring and the Sidecar alone
  done: true
- title: Numbers show in the buffer, survive a reload, and are not reused after a deletion
  done: true
- title: Removed lines, long ranges, file Annotations, orphans and multi-line bodies are copied as decided
  done: true
- title: The header counts the Annotations not yet handed over
  done: true
- title: With the Sidecar changed on disk, W refuses and the kill ring is as it was
  done: true
- title: A Sidecar without the new fields opens as before, and unknown fields survive a Hand-off
  done: true
- title: The revdiff copy is on w in the palette, and E's output is unchanged
  done: true
- title: GLOSSARY gains Hand-off, ADR-0006 and ADR-0010 are amended, and README and CHANGELOG describe the new W
  done: true
- title: eldev test -B, eldev lint and eldev compile are clean
  done: true
- title: A Sidecar whose number or next_number is not a positive integer, or whose sent or handed_off is not a string, is refused whole
  done: true
- title: The older hand-off, handoff and hand-over uses that mean the path and its contract are renamed as decided, in code, tests, ADR-0006, ADR-0007, README and CHANGELOG
  done: true
deps:
- dcr-01ma28rj6ss2
tags:
- settled
---

## Description


W copies every Annotation each time, including those the agent has dealt with. It drops Annotations on the Review as a whole and does not tell a change from a note. Today W runs `revu-export-kill`, the revdiff markdown on the kill ring.

### What to build

W copies the Annotations not yet handed over, in a form made for an agent's chat. Each has a number the agent can answer by, and the buffer shows the same number beside the Kind. A prefix argument copies all of them. This moment is the Hand-off, and it writes the Sidecar. The header counts the Annotations not yet handed over. The revdiff copy stays, on `w` in the palette only, and E does not change.

~~~markdown
Review of main..feature at ec4ec1f

1. [change] the whole Review
   Split this into two commits.

2. [question] a.txt:20
   > line 20 v1
   Why not a constant?
~~~

Out:
- Saving the diff at the Hand-off, and rename and discard taking it along: dcr-01ma28rk9zxk.
- Settled Annotations: dcr-01ma28rkvdbs. Until it lands, a prefix argument copies every Annotation.
- An Annotation an agent appended is not handed over until a W copies it, so the next W copies it back to the agent: the record names no author, and the approved text copies what has not been handed over.
- A body an agent rewrites in the Sidecar keeps its sent mark: revu learns of the edit only on reload and cannot tell it from its own write.
- A number an agent writes is kept as it is, even one revu already gave or one an Annotation copied as a template carries (with its `sent` mark, so that copy is never handed over): the counter only promises that revu never gives a number twice. An agent that writes a huge number or `next_number` makes every later number at least that large; the approved text checks the fields for type only, and an agent that can write the Sidecar can already write a body of any size.
- `"sent": ""` counts as sent: the check is for type, as the approved text says.
- A Review discarded and opened again under the same name starts again at 1: discarding throws the record away, counter included.
- A first line `main..feature at <head>` names the base as typed, and the base never moves (epic point 3), so after `main` moved the agent may diff against another base than the removed line numbers count in. The shape is the one the approved ADR text gives; the resume echo already says that a base has moved. A range typed as commit ids names them as typed too.
- A render that fails after the Sidecar write leaves the Annotations marked sent and the kill ring untouched; C-u W copies them again. The approved order puts the write before the render and the kill ring last.
- An orphan's quote reads the Anchor as recorded; an Anchor an agent wrote malformed is not validated today, here or in the render.
- Replies are not copied. An agent answering in a chat has its answers there; a Reply written through the Sidecar path (ADR-0007) stays in the Sidecar, so a fresh agent briefed with C-u W gets the Annotations without them. The approved shape has no place for a Reply.
- The first line names no Narrowing, and names a worktree or staged base by its abbreviated id without its subject.
- Extending the render cost test: the comparison with the Hand-off (dcr-01ma28rk9zxk) is what costs a render; this slice adds one count over the Annotations to the header, with no file read and no git call.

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

JSON key names, picked under that approval (assumed tier): an Annotation carries `"number"` (a positive integer) and `"sent"` (an ISO-8601 UTC timestamp); the Review carries `"handed_off"` (a timestamp) and `"next_number"` (a positive integer).

The rename, applied (assumed tier, under the approval above; the code moved the README and CHANGELOG lines):

- ADR-0006 line 45: "the two hand-offs — a path with a contract, and a body —" becomes "the two copies — the path and its contract, and a body —".
- ADR-0007 line 32: "so the kill-ring handoff (ADR-0006) carries the contract, not just the path" becomes "so what goes on the kill ring (ADR-0006) is the path and its contract, not just the path".
- `revu-export.el`: the docstring of `revu-export-agent-contract` (line 73), `revu-export--hand-off` (257-269, renamed `revu-export--copy-path` with its callers at 303 and 338) and the `revu-export-kill` docstring (312) say "the path and its contract".
- README.md line 292 (was 283) and CHANGELOG.md line 74 (was 62) say "the path and its contract".
- `test/revu-export-test.el` lines 5, 231-232, 399 and 422-428 say "the path and its contract", or name no hand-off.

Assumed (carried by the approval above; the code's conventions decide):

- A new module `revu-chat.el` owns the chat Export and the command `revu-hand-off`; `revu-export.el` stays the revdiff format. `revu.el` and `revu-keymap.el` require it. Depth: one command and one text function over the Placements the render already derives; no seam, no flag on the revdiff exporter.
- `revu-record.el` owns the fields: `revu-annotation-number`, `revu-annotation-sent`, `revu-review-handed-off`, `revu-review-next-number` and `revu-review-hand-off`, a pure function that numbers the given ids in order, marks them sent and records `handed_off` and `next_number`. The next number is the larger of the counter and one past every number an Annotation carries.
- `revu-annotation-set-body` drops `sent` when the body changes, and keeps it when the new body is the same text. `revu-annotate-edit` is the one caller.
- The quote is read from the content the Placement was located in, so the line number and the text beside it come from the same text: the base blob of the recorded path for a removed line, the path as it stands today for any other (the head blob for a range, the disk for a worktree or plain file, the index for staged). `revu-annotate.el` gains `revu-annotate-located-content` for it, with a cache shared across one Hand-off. A patch has no content and is immutable, so its quote is read from the parsed diff (`revu--files`): a removed line by its old number, any other by its new number. A file the content no longer holds falls back to the text the Anchor recorded. An orphan says "Not found any more; it was made on:" and quotes the Anchor; a range Anchor gives its two ends with "[... N lines ...]" between.
- A quote of more than ten lines keeps the first five and the last five, with "[... N lines ...]" between, all under "> ".
- An item is `N. [kind] <where>`: "the whole Review", the path for a file, `path:L` or `path:L-M` for a line or range, and `path, removed at old line L` (or `lines L-M`) for a removed line. Quote and body lines are indented to the width of `N. `; a blank body line stays blank; trailing newlines of the body are dropped. Items are separated by one blank line, and the text ends in one newline.
- The first line is `Review of <subject>`: a range typed by name is `base..head at <abbreviated head>` as typed; a range without a typed record is `<abbreviated base>..<abbreviated head>`; the rest is the header's `worktree vs <abbreviated base>`, `staged vs <abbreviated base>`, `file <path>` and `patch <digest prefix>`.
- Copy order: Review-wide first, then path as bytes, then line (a file Annotation before its lines, an orphan at its recorded line), then ULID.
- The header's Annotations line gains `, N not handed over` while N is above zero; `revu-header` gains an `unsent` slot, filled by `revu--header`. The Annotation heading in the buffer reads `<kind> #N` once numbered.
- Order of a Hand-off: the Placements, the numbering and the text are computed with no side effect; then `revu-sidecar-write`, whose guard refuses with `revu-sidecar-changed` and writes nothing; then `revu-render`; then `kill-new`; then the message. A render that fails after the write leaves the Sidecar written and the kill ring untouched, and the error reaches the reviewer like any command's. With nothing to copy, W checks no guard, writes nothing, says "Nothing to hand off" and returns nil.
- Keys: `W` runs `revu-hand-off` in `revu-mode-map`, in evil's normal and motion states and in the palette ("for an agent's chat"); `revu-export-kill` is on `w` in the palette ("revdiff onto the kill ring") and on no key in either map. The keymap commentary and the evil docstring say so.
- Tests: `test/revu-chat-test.el` through the entry commands; the header, keymap and palette tests gain the new count and bindings.

Class sweep:

- Class: every place that changes an Annotation's body; every place that puts Annotations on the kill ring or binds the key that does; every optional field the Sidecar validator checks; every use of "hand-off" or "handoff" meaning the path and its contract.
- Searches: `rg -n "set-body|(body \\. " revu*.el`, `rg -n "kill-new" revu*.el`, `rg -n '"W"|export-kill' revu*.el test`, `rg -n "revu--check" revu-record.el`, `rg -ni "hand-?off" --glob '*.el' --glob '*.md' .`.
- Mechanism: the change at each site. Class-wide mechanism, for information: none needed; every body change in revu goes through `revu-annotation-set-body`.
- `revu-annotate-edit` through `revu-annotation-set-body`: **in**, clears `sent`.
- `revu-annotation-create`: **out**, a new Annotation has no `sent`.
- A body an agent rewrites in the Sidecar: **out**, see Out.
- `revu-export--hand-off` `kill-new` (the path and its contract): **in** for the rename only; what it copies does not change.
- `revu-export-kill` `kill-new`: **in**, moves to `w` in the palette, output unchanged.
- `revu-mode-map`, `revu-keymap-bind-evil` and `revu-dispatch` `W`: **in**, all three run `revu-hand-off`.
- What says which commands only the palette reaches (`rg -n "only way\|nowhere else\|three commands\|four commands" README.md revu-keymap.el test`): README.md line 167, the `revu-keymap.el` commentary, the `revu-dispatch` docstring and the test `revu-dispatch-is-the-only-way-to-three-commands`: **in**, each gains `revu-export-kill`; the test asserts it is on no key in either map.
- "hand over" for the path and its contract (`rg -ni "hand(ed)? over|hand this" revu*.el test`): the palette label of `revu-sidecar-path` ("hand over its path"), its docstring, and `test/revu-export-test.el` lines 418 and 432: **in**, they say "copy" or "the path and its contract", so "handed over" means only the Hand-off, as the header now says.
- `revu-review-validate` and `revu--validate-annotation`: **in**, the four new fields are checked beside `reply`, `typed` and `reviewed`.
- The hand-off/handoff hits in `revu-export.el`, ADR-0006, ADR-0007, README.md, CHANGELOG.md and `test/revu-export-test.el`: **in**, renamed as listed above.
- The hits in `.tickets/archive/`: **out**, closed tickets are history and are never rewritten.
- CHANGELOG.md line 74 sits under the released `[0.1.0]` entry: **in** all the same, because the user's approval names it.

Door sweep (the new fields are an ingress rule on the Sidecar, and W is a new door to the write guard):

- Rules: a Sidecar whose Annotation carries a `number` that is not a positive integer or a `sent` that is not a string, or whose Review carries a `handed_off` that is not a string or a `next_number` that is not a positive integer, is refused whole. W does not write a Sidecar that changed on disk since revu read it.
- Doors: `revu-sidecar-load` (every entry command on resume, `revu-open`, the `revu--reviews` listing) and `revu-sidecar-reload` (`revu-reload`), both through `revu-review-decode`; and `revu-hand-off` through `revu-sidecar-write`.
- Class sweep: the class sweep above; the siblings are the optional fields already validated, `reply`, `typed`, `paths` and `reviewed`.
- Untrusted input the fix reads: the Sidecar JSON an agent may write.
- Cost: two type checks per Annotation and two per Review on each load. A Hand-off locates the Placements twice, once for the text and once in the render after the write, each pass costing what a render's does (one path resolution, one content read per annotated path, cached), and asks git for one or two abbreviated ids for the first line.
- What revu trusts: the types only. A number an agent wrote is kept as it is; the counter skips past it.
- Boundary: the Sidecar file on disk into the Review record, and the Review record back onto disk.
- Where the check lives: `revu-review-validate` and `revu--validate-annotation`, beside the `reply` check; the guard is `revu-sidecar-write`'s.
- Mechanism: the one decode path every door crosses, and the one write path; a check, because JSON gives no type to hold the shape.
- Refused-case tests: `revu-chat-sidecar-refuses-new-fields-of-the-wrong-type` (a string number, a zero number, a numeric sent mark, a numeric handed_off, a zero next_number) and `revu-chat-refuses-when-the-sidecar-changed-on-disk` (the kill ring and the Sidecar stand).

Upstream check: no third-party library workaround; does not apply.

Trial (2026-12-17, scratch worktree detached at e5f3fce, removed after; HEAD moved to a0ec17f, a ticket-only commit, during the run):

- W on a worktree Review with a Review-wide change and a line question copies the shape above, Review-wide first, numbered 1 and 2, with the quoted line: pass (`revu-chat-copies-the-review-wide-annotation-first-numbered-and-quoted`).
- A range typed `main`..`feature` opens `Review of main..feature at <feature>`: pass (`revu-chat-names-a-range-as-typed-and-the-commit-read`).
- A second W after an edit and a new Annotation copies only those two, the edited one under its old number 1 and the new one as 3: pass (`revu-chat-copies-only-what-is-new-or-edited-and-keeps-numbers`).
- C-u W copies everything again under the same numbers: pass (`revu-chat-copies-everything-under-a-prefix-argument`).
- W with nothing to copy, on an empty Review and after a Hand-off, returns nil and leaves the kill ring and the Sidecar bytes alone: pass (`revu-chat-with-nothing-to-copy-leaves-the-kill-ring-and-sidecar`).
- The buffer shows `note #1` and `note #2`, a reload keeps them, and after deleting #2 the next Annotation is #3 with `next_number` 4: pass (`revu-chat-numbers-show-survive-reload-and-are-never-reused`).
- A removed line (`beta.txt, removed at old line 2`), a file Annotation with no quote and a three-line body indented under its item: pass (`revu-chat-copies-removed-lines-files-and-multi-line-bodies`).
- A fifteen-line range quotes lines 1-5, `[... 5 lines ...]` and 11-15: pass (`revu-chat-shortens-a-long-range-in-the-middle`).
- An orphan on a plain file whose file was moved quotes `# Fixture` under "Not found any more; it was made on:": pass (`revu-chat-quotes-what-an-orphan-was-made-on`).
- After a line inserted on disk with no reload, the item names `alpha.txt:8` and quotes the text on line 8: pass (`revu-chat-quotes-the-text-at-the-line-it-names`); with the first draft's quote from the parsed diff it would have quoted `alpha eight`.
- A pasted diff quotes from the diff: pass (`revu-chat-quotes-a-pasted-diff-from-the-diff-itself`).
- The header says `1 not handed over` before W, nothing after, and again after an edit: pass (`revu-chat-header-counts-what-is-not-handed-over`); the six header tests that pin the Annotations line gain the count.
- With the Sidecar changed on disk W signals `revu-sidecar-changed`, and the kill ring and the Sidecar bytes are as they were: pass (`revu-chat-refuses-when-the-sidecar-changed-on-disk`).
- A Sidecar with no new fields reloads, and an unknown Review field and an unknown Annotation field survive a Hand-off: pass (`revu-chat-keeps-fields-it-does-not-know-through-a-hand-off`).
- A string number, a zero number, a numeric `sent`, a numeric `handed_off` and a zero `next_number` each refuse the Sidecar: pass (`revu-chat-sidecar-refuses-new-fields-of-the-wrong-type`).
- `revu-export-kill` copies the same markdown before and after a Hand-off, the export tests pass unchanged, `W` runs `revu-hand-off` in both maps and the palette, and `revu-export-kill` is on `w` in the palette and on no key in either map: pass (keymap and palette tests).
- ADR-0006 and ADR-0010 amendments and the G1 glossary entry appended verbatim; the rename applied as listed; README gains "Handing Annotations to an agent's chat", its key table and palette paragraph, and CHANGELOG gains Added and Changed entries.
- `eldev compile`: no warnings. `eldev test -B`: 399 tests, 399 as expected. `eldev lint`: no complaints. The docstring-apostrophe grep finds only the existing plural possessive.
- No commit hook: the repository has no hooks and the trial changes none.
- Design skeptic: 2026-12-17, 12 findings, each folded into the slice or the Out list (the quote read from the located content, the range quote's gaps, the cost claim, the "hand over" spellings, the palette-only siblings, and Out lines for agent-written numbers, a moved typed base, Replies, a render failure after the write, an empty sent mark, a reopened discarded Review and a malformed Anchor; the released CHANGELOG entry stays in under the approval).
- Trial patch: `/tmp/refine-dcr-01ma28rjwcfb-trial.patch`, against e5f3fce. dcr-01ma28rjej76, landing beside this run, touches `revu-keymap.el`, `revu-record.el`, `revu.el`, ADR-0010, README and CHANGELOG too, so the lander applies it with `git apply -3` or by hand.

The whole spec is the parent epic, dcr-01ma28gnxmzg.

## Notes

**2026-12-17T17:23:59.972030700Z**

proposed amendment: the Assumed line on quotes says a staged Review quotes from the index, but its own rule (quote from the content the Placement was located in) reads the disk, because every Source but a range is located on disk (revu-annotate-locate-on-disk). The code follows the rule; amend the parenthetical to 'the disk for a worktree, staged or plain file'.

**2026-12-17T17:27:57.534464214Z**

W runs the chat Export (revu-chat.el): it copies the Annotations not yet handed over, numbered and quoted, marks them sent in the Sidecar and counts the rest in the header; C-u W copies all. The revdiff copy moves to w in the palette; ADR-0006/0010 amended, Hand-off in the glossary, the older hand-off uses renamed to the path and its contract.

**2026-12-17T18:09:41.688649129Z**

By the user's decision (2026-12-17T18:08Z), a staged Review's chat quote reads from the disk, where its Annotations are located, not from the index. This ticket's index wording is superseded; see dcr-01ma2dwswkgz.

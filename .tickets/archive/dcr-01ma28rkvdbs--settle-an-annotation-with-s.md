---
id: dcr-01ma28rkvdbs
title: Settle an Annotation with S
status: closed
type: feature
priority: 1
mode: afk
created: '2026-12-17T15:08:37.608771878Z'
updated: '2026-12-17T17:52:06.205139624Z'
closed: '2026-12-17T17:52:06.205139624Z'
parent: dcr-01ma28gnxmzg
acceptance:
- title: S on an Annotation folds and dims it, S again restores it, and both survive a reload
  done: true
- title: Settled Annotations are in neither W, with or without a prefix argument, nor E, nor the revdiff copy
  done: true
- title: The header counts settled Annotations, and does not count them as waiting to be handed over
  done: true
- title: S away from an Annotation says so and changes nothing
  done: true
- title: A settled Annotation can be unfolded and read
  done: true
- title: With the Sidecar changed on disk, S refuses under the write guard
  done: true
- title: S is in both maps and the palette
  done: true
- title: GLOSSARY gains Settled, ADR-0006, ADR-0007 and ADR-0010 are amended, and README and CHANGELOG describe it
  done: true
- title: eldev test -B, eldev lint and eldev compile are clean
  done: true
- title: A Sidecar whose settled is not a string is refused whole
  done: true
- title: The contract an agent is handed says a settled Annotation needs nothing more, and not to set or clear settled
  done: true
deps:
- dcr-01ma28rjwcfb
tags:
- settled
---

## Description

The agent's answers stay in its chat, so a Review never learns that an Annotation is dealt with, and they pile up. Today nothing marks an Annotation as dealt with: W with a prefix argument, E and the revdiff copy carry every Annotation, and the header counts every one that is not handed over.

### What to build

S settles the Annotation at point, and S again undoes it. A settled Annotation is folded and dimmed, left out of every copy and Export, and counted in the header. Its heading says "settled", and TAB opens it to read it. A settled Annotation is not counted as not handed over. S writes the Sidecar, so the write guard holds. The contract an agent is handed tells it that a settled Annotation needs nothing more, and not to set or clear the field.

Out:
- Touched (epic point 10's second half): dcr-01ma28rm9er8.
- The c filter keeping a hunk with an Annotation not yet settled: dcr-01ma28rm2745.
- The annotated-only filter (o), the Ignored figure's "with Annotations" count and the resume echo still count a settled Annotation: settled is still an Annotation, and the approved text gives settling an effect only on drawing, copying, Export and the header.
- The header's Kind breakdown, answered and orphaned figures still count settled Annotations; only "not handed over" leaves them out, as the acceptance says.
- An agent that writes or clears `settled` in the Sidecar is believed on reload: the contract asks it not to, and the field is checked for type only, as the approved text says. In a buffer already open, the dimming follows at once and the fold only when the buffer is built anew, because magit-section's remembered fold outranks the default and only S forgets it.
- Any string counts as settled, `""` included: the check is for type, as the approved text says (the W slice leaves `"sent": ""` the same way).
- A settled Annotation the reviewer opened folds again when its hunk's position among its file's hunks changes: the remembered fold is keyed on that position (ADR-0012).
- A Reply on a settled Annotation is inside the fold, and the heading shows no answered mark; the header's answered figure still counts it. No settled Annotation carries a Reply in today's tree.
- `C-u E` on a Review that exports as nothing deletes the file at the destination the reviewer named: that is the empty-Export rule `revu-export` already has, and not a sibling of this slice's class.
- Two Annotations sharing an id: S, like `e` today, rewrites every Annotation with that id from the first one's record. The validator does not check ids for uniqueness; that is a gap of today's tree, not of this slice.
- ADR-0007's paraphrase of the contract (its last paragraph) is not reworded: the approved amendment is appended as written, and the paraphrase names no field it forbids.
- RET, a Reviewed mark and moving the tip treat a settled Annotation like any other; the field survives a move and a reload because every key of an Annotation does.

### Decisions

- Point 10 of the spec's implementation decisions, without touched, which is a later ticket.
- Settled is an optional field on the Annotation. The schema stays at 1.
- revu never settles anything itself. A Reply still means answered, and does not settle.
- W with a prefix argument copies every unsettled Annotation. E and the revdiff copy leave settled ones out too.
- An Annotation settled before it was ever copied is not copied. Unsettling it makes it unsent again only if it was never sent.
- This changes ADR-0007, which chose no resolved flag because a Reply was the answered signal. Amend it here.
- S is bound in the canonical map, in evil's normal and motion states, and in the palette.

Settled by the user in the revu /iris session (2026-12-17T16:09Z, "all as recommended"), approving the ADR amendment drafts and the answers on /home/jonasrodrigues/wikis/revu/mandates/2026-12-17-land-review-again-epic-report.md:

- Add this amendment to `docs/adr/0006-revdiff-export-renders-the-resolved-present.md`, as a new section at the end, after the W amendment. The text is approved verbatim; the comment line names the target and is not part of the ADR:

    ~~~markdown
    <!-- docs/adr/0006-revdiff-export-renders-the-resolved-present.md, a new section at the end, after the W amendment -->
    ## Amendment: settled Annotations are left out of every Export

    An agent handed a settled Annotation (ADR-0007's amendment) would act on it
    again. So every Export leaves settled Annotations out: the chat Export with or
    without a prefix argument, the revdiff file and the revdiff copy. A Review
    whose every Annotation is settled exports as nothing, which revdiff's plugins
    already read as a review that is complete.
    ~~~

- Add this amendment to `docs/adr/0007-round-trip-import-reload-reply-refuse.md`, as a new section at the end. The text is approved verbatim; the comment line names the target and is not part of the ADR:

    ~~~markdown
    <!-- docs/adr/0007-round-trip-import-reload-reply-refuse.md, a new section at the end -->
    ## Amendment: the reviewer settles an Annotation; a Reply does not

    A Reply was the answered signal because the answer came back through the
    Sidecar. An agent answering in a chat never writes one, so nothing told the
    Review that an Annotation was dealt with, and Annotations piled up. So an
    Annotation may now carry when it was **settled**: the reviewer's persisted
    assertion that it needs nothing more. `S` sets it, and `S` again clears it. A
    settled Annotation is drawn folded and dimmed, is counted in the header, and
    is left out of every Export (ADR-0006's amendment). An Annotation settled
    before it was ever copied is never copied, and unsettling it leaves its sent
    mark as it was.

    Settling belongs to the reviewer alone. revu never settles anything itself,
    and a Reply still means answered and does not settle: an answer is not a
    verdict on it. The field is optional, checked for type and written under the
    write guard like any other mutation, and the schema stays at 1. The "no
    `resolved` flag" above is reversed only that far: there is still no threading
    and no re-open workflow.
    ~~~

- Add this amendment to `docs/adr/0010-keymap-and-first-party-evil-bindings.md`, as a new section at the end. The text is approved verbatim; the comment line names the target and is not part of the ADR:

    ~~~markdown
    <!-- docs/adr/0010-keymap-and-first-party-evil-bindings.md, a new section at the end -->
    ## Amendment: `S` settles an Annotation

    Settling (ADR-0007's amendment) happens on every pass, once for each Annotation
    an agent dealt with, so it has a key: `S`, in the canonical map, in normal and
    motion states, and in the palette. In evil, `S` substitutes a line, which a
    read-only render has nothing for, and it is no motion.
    ~~~

- Settled Annotations are left out of every Export quietly, with no count.
- The agent contract in revu-export.el says not to set the settled field.
- JSON key names: the ADRs describe fields in prose only, and this slice picks the keys for the settled field.

Settled by the user in the revu /iris session (2026-12-17T16:37Z, "Aprove all five"), approving the glossary entries G1-G5 under "Glossary entries" on /home/jonasrodrigues/wikis/revu/mandates/2026-12-17-land-review-again-epic-report.md:

- Add this entry (G3) to `GLOSSARY.md`'s `## Language` list, directly after the **Reply** entry, since it says how settling differs from a Reply. The text is approved verbatim, without the indent:

    ~~~markdown
    **Settled**:
    The reviewer's persisted assertion that an Annotation needs nothing more. A
    Reply does not settle.
    _Avoid_: Resolved, done, closed
    ~~~

JSON key name, picked under the approval above (assumed tier): an Annotation carries `"settled"`, an ISO-8601 UTC timestamp of when it was settled, absent while it is not. A `settled` that is not a string refuses the Sidecar whole, beside the `sent` check.

Assumed (carried by the approvals above; the code's conventions decide):

- `revu-record.el` owns the field: `revu-annotation-settled` and `revu-annotation-set-settled`, a pure function that stamps `settled` or drops it and leaves `body`, `number`, `sent` and `updated` alone. Settling is no edit of the body, so it never clears `sent`, and unsettling never restores or clears it. `revu--validate-annotation` checks the type.
- The command is `revu-annotate-settle` in `revu-annotate.el`, beside `revu-annotate-edit` and `revu-annotate-delete`, and finds the Annotation the way they do: point anywhere in the Annotation's section. Away from one it raises the same `user-error` ("Point is not in an Annotation") and writes nothing. It writes through `revu-sidecar-write`, whose guard refuses with `revu-sidecar-changed` and writes nothing, then forgets magit-section's remembered fold for that section, then renders, then says "Settled" or "Unsettled". Depth: one command over the existing record and write path; no new seam.
- Editing a settled Annotation with `e` keeps it settled: the approved ADR-0007 text has only `S` clear it. The edit clears `sent` as any edit does, so once unsettled, W copies the correction under its number.
- W's "nothing to hand off" message has three wordings: no Annotations; "every Annotation is settled"; and, while some are settled, "every Annotation not settled has been handed over (a prefix argument copies those again)". With none settled it reads as before.
- Drawing: `revu-render-annotation` inserts a settled Annotation's section hidden, its heading reads `<kind>[ #N] settled[ [state]]`, and the heading, body and Reply are all in a new face `revu-settled`, inheriting `shadow` as `revu-reviewed` does. "settled" in the heading carries the state without colour. The hidden default holds only where magit-section remembers no fold for the section: every render remembers each section's visibility, and the memo outranks the default. S forgets that one Annotation's memo before it renders, so its own change decides; TAB opens a settled Annotation and the memo keeps it open across renders.
- Header: `revu-header` gains a `settled` slot, filled by `revu--header`; the Annotations line gains `, N settled` after `, N not handed over` while N is above zero. `unsent` counts only Annotations neither sent nor settled.
- W: `revu-hand-off` leaves settled Annotations out with and without a prefix argument. With nothing left to copy because every Annotation is settled it says "Nothing to hand off: every Annotation is settled" and leaves the kill ring and the Sidecar alone.
- E and the revdiff copy: `revu-export--rendering`, the one rendering both sinks use, drops settled Placements before the text and the dropped-on-the-Review count are computed, so a settled Annotation on the Review is not counted in "Dropped N". A Review with nothing but settled Annotations exports as nothing, and E deletes an earlier Export file, as it already does for an empty one.
- The contract (`revu-export-agent-contract`, quoted in README) gains "An Annotation with settled needs nothing more: leave it alone, and do not set or clear settled." before its last sentence. It goes with the Sidecar path (`p`) as with E's, and the Sidecar keeps settled Annotations, so the agent is told what the field means as well as not to touch it.
- Docstrings the change makes false are reworded: `revu-hand-off` (a prefix copies every Annotation not settled), `revu-annotation-reply` (no answered flag, and a Reply does not settle), `revu-render-forget-visibility-tree` (settling decides an Annotation's fold) and `revu-record.el`'s commentary listing the fields.
- Keys: `S` runs `revu-annotate-settle` in `revu-mode-map`, in evil's normal and motion states (over `evil-change-whole-line`), and in the palette's Annotate column as "settle or unsettle". The keymap commentary and the evil docstring say so. magit-section's map binds no `S`.
- Docs: the G3 entry and the three ADR amendments appended verbatim; README gains the `S` row in its key table, a settling paragraph under Annotations, the contract line, and a sentence each in the W and revdiff sections; CHANGELOG gains an Added entry.
- Tests: `test/revu-settle-test.el` through the entry commands; the keymap, evil and palette tests gain `S`.

Class sweep:

- Class: every place that hands Annotations to an agent (copies, Exports, the contract); every count of Annotations the header shows; every optional Annotation field the Sidecar validator checks; every key binding site.
- Searches: `rg -n "revu-annotate-placements|revu-review-annotations" revu*.el`, `rg -n "revu-annotation-set-body|revu-annotate--annotation-at-point" revu*.el`, `rg -n "every Annotation|no flag|reviewer's own" revu*.el`, `rg -n "kill-new|write-region" revu*.el`, `rg -n ":unsent|:answered|:orphaned|:kinds" revu.el`, `rg -n "revu--check" revu-record.el`, `rg -n '"W"|"k"|revu-annotate-delete' revu-keymap.el`, `rg -n "agent-contract|Delete nothing" revu*.el README.md docs`.
- Mechanism: the change at each site. Class-wide mechanism, for information: none needed; both revdiff sinks share `revu-export--rendering`, and W filters in one place.
- `revu-hand-off` (W, C-u W): **in**, leaves settled out.
- `revu-export--rendering` (E's file and `revu-export-kill`): **in**, leaves settled out, and out of the dropped count.
- `revu-export--copy-path` and `revu-sidecar-path`: **in** for the contract line only; the Sidecar itself carries every Annotation, settled or not, as ADR-0007 wants.
- `revu--header` `:unsent`: **in**, leaves settled out; `:settled`: **in**, new.
- `revu--header` `:kinds`, `:answered`, `:orphaned`; `revu-ignore-figure`; `revu--resumed-message`: **out**, see Out.
- `revu-render-annotation`: **in**, folds and dims.
- `revu-visit--placement` (RET), `revu-chat-text`'s number lookup, `revu-review-next-number`, `revu-review-hand-off`: **out**, they act on Annotations already chosen or on numbers, which a settled Annotation keeps.
- `revu-annotate-edit` through `revu-annotation-set-body`: **in**, keeps `settled` (Decision above); `revu-annotate-delete`: **out**, a deleted Annotation is gone, settled or not.
- `revu-render-forget-visibility-tree`, `revu-hand-off` and `revu-annotation-reply` docstrings: **in**, reworded.
- `revu--validate-annotation`: **in**, the `settled` type check beside `sent`.
- `revu-mode-map`, `revu-keymap-bind-evil`, `revu-dispatch`: **in**, all three bind `S`.
- README's contract quote: **in**. ADR-0007's paraphrase: **out**, see Out.

Door sweep (the new field is an ingress rule on the Sidecar, and S is a new door to the write guard):

- Rules: a Sidecar whose Annotation carries a `settled` that is not a string is refused whole. S does not write a Sidecar that changed on disk since revu read it.
- Doors: `revu-sidecar-load` (every entry command on resume, `revu-open`, the `revu--reviews` listing) and `revu-sidecar-reload` (`revu-reload`), both through `revu-review-decode`; and `revu-annotate-settle` through `revu-sidecar-write`.
- Class sweep: the class sweep above; the siblings are the optional fields already validated, `reply`, `number`, `sent`, `typed`, `paths`, `handed_off`, `next_number` and `reviewed`.
- Untrusted input the fix reads: the Sidecar JSON an agent may write.
- Cost: one type check per Annotation on each load; one count over the Annotations per header render, with no file read and no git call; one filter over the Placements per W, E and revdiff copy.
- What revu trusts: the type only. A `settled` an agent wrote is taken as the reviewer's (Out).
- Boundary: the Sidecar file on disk into the Review record, and the Review record back onto disk.
- Where the check lives: `revu--validate-annotation`, beside the `sent` check; the guard is `revu-sidecar-write`'s.
- Mechanism: the one decode path every door crosses, and the one write path; a check, because JSON gives no type to hold the shape.
- Refused-case tests: `revu-settle-sidecar-refuses-a-settled-mark-of-the-wrong-type` (a numeric `settled`) and `revu-settle-refuses-when-the-sidecar-changed-on-disk` (the Sidecar bytes stand and the buffer shows nothing settled). Both are red at 761f9b2: the first decodes, the second finds no command.

Upstream check: no third-party library workaround; does not apply. The fold relies on magit-section 4.7.1's public `magit-insert-section` HIDE argument and its visibility cache, which `revu-render-forget-visibility` already clears for Reviewed marks.

Trial (2026-12-17, scratch worktree detached at 761f9b2, removed after):

- S on a line Annotation writes `settled`; after a reload its section is hidden on screen and its heading is in `revu-settled`; S again drops the key, and after a reload it is open in `revu-annotation-heading`: pass (`revu-settle-folds-and-dims-and-s-again-restores`).
- TAB opens a settled Annotation and it stays open across a render, its body on screen: pass (`revu-settle-a-settled-annotation-unfolds-and-reads`).
- With a settled Review-wide note, a settled line change and an open line change, E writes only the open one and says no "Dropped", the revdiff copy is the same text, W and C-u W copy only the open one, and the two settled ones are never numbered: pass (`revu-settle-leaves-settled-annotations-out-of-every-copy-and-export`).
- Unsettled, an Annotation sent before stays sent and one never sent is copied by the next W as #2: pass (`revu-settle-unsettling-leaves-the-sent-mark-as-it-was`).
- An edit keeps it settled and W copies nothing; unsettled, W copies the edited body under #1: pass (`revu-settle-an-edit-keeps-it-settled-and-unsettling-copies-it`).
- The header reads `2 (2 notes), 2 not handed over`, then `2 (2 notes), 1 not handed over, 1 settled`: pass (`revu-settle-header-counts-settled-and-not-as-not-handed-over`).
- With every Annotation settled W says so and keeps the kill ring, and E writes nothing and deletes its earlier file; with the rest handed over W names "not settled": pass (`revu-settle-with-nothing-but-settled-annotations-copies-nothing`, `revu-settle-says-what-is-left-when-the-rest-is-settled`).
- S on a Source line is a `user-error` and the Sidecar bytes stand: pass (`revu-settle-away-from-an-annotation-says-so-and-changes-nothing`).
- With the Sidecar changed on disk S signals `revu-sidecar-changed`, the Sidecar bytes stand and nothing shows settled: pass (`revu-settle-refuses-when-the-sidecar-changed-on-disk`).
- A Reply written by an agent leaves the Annotation unsettled and counted as not handed over: pass (`revu-settle-a-reply-does-not-settle`).
- A numeric `settled` refuses the Sidecar: pass (`revu-settle-sidecar-refuses-a-settled-mark-of-the-wrong-type`); the contract carries the new sentence: pass (`revu-settle-tells-the-agent-to-leave-it-alone`).
- `S` runs `revu-annotate-settle` in `revu-mode-map`, in the evil map and in the palette: pass (keymap, evil and palette tests).
- The file's first eleven tests, run against 761f9b2, failed ten, both refused-case tests among them; the Reply test passed there, as it should.
- G3 and the ADR-0006, ADR-0007 and ADR-0010 amendments appended verbatim; README and CHANGELOG changed as listed.
- `eldev compile` after `eldev clean elc`: no warnings. `eldev test -B`: 429 tests, 429 as expected. `eldev lint`: no complaints. The docstring-apostrophe grep finds only the existing plural possessive.
- No commit hook: the repository has no hooks and the trial changes none.
- Design skeptic: 2026-12-17, 9 findings, each folded into the slice or the Out list (the contract's meaning of settled, `e` on a settled Annotation, the fold memo's reach, four stale docstrings, W's message in a mixed Review; Out lines for the empty settled string, a Reply inside the fold, `C-u E` deleting a named destination and duplicate ids).
- Trial patch: `/tmp/refine-dcr-01ma28rkvdbs-trial.patch`, against 761f9b2, 15 files: CHANGELOG.md, GLOSSARY.md, README.md, the three ADRs, revu-annotate.el, revu-chat.el, revu-export.el, revu-keymap.el, revu-record.el, revu-render.el, revu.el, test/revu-keymap-test.el and the new test/revu-settle-test.el. It applies cleanly to 761f9b2.

The whole spec is the parent epic, dcr-01ma28gnxmzg.

## Notes

**2026-12-17T17:52:06.205139624Z**

S settles the Annotation at point and S again unsettles it: folded and dimmed, left out of W, C-u W, E and the revdiff copy, counted in the header; settled type-checked on load; contract, GLOSSARY, ADR-0006/0007/0010, README and CHANGELOG updated.

---
id: dcr-01ma28rkvdbs
title: Settle an Annotation with S
status: open
type: feature
priority: 1
mode: afk
created: '2026-12-17T15:08:37.608771878Z'
updated: '2026-12-17T16:38:02.823146833Z'
parent: dcr-01ma28gnxmzg
acceptance:
- title: S on an Annotation folds and dims it, S again restores it, and both survive a reload
  done: false
- title: Settled Annotations are in neither W, with or without a prefix argument, nor E, nor the revdiff copy
  done: false
- title: The header counts settled Annotations, and does not count them as waiting to be handed over
  done: false
- title: S away from an Annotation says so and changes nothing
  done: false
- title: A settled Annotation can be unfolded and read
  done: false
- title: With the Sidecar changed on disk, S refuses under the write guard
  done: false
- title: S is in both maps and the palette
  done: false
- title: GLOSSARY gains Settled, ADR-0006, ADR-0007 and ADR-0010 are amended, and README and CHANGELOG describe it
  done: false
- title: eldev test -B, eldev lint and eldev compile are clean
  done: false
deps:
- dcr-01ma28rjwcfb
---

## Description

The agent's answers stay in its chat, so a Review never learns that an Annotation is dealt with, and they pile up.

### What to build

S settles the Annotation at point, and S again undoes it. A settled Annotation is folded and dimmed, left out of every copy and Export, and counted in the header.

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

The whole spec is the parent epic, dcr-01ma28gnxmzg.

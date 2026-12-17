---
id: dcr-01ma28rjej76
title: Move a range Review to a new tip with u
status: open
type: feature
priority: 1
mode: afk
created: '2026-12-17T15:08:36.169036788Z'
updated: '2026-12-17T16:10:55.433123070Z'
parent: dcr-01ma28gnxmzg
acceptance:
- title: After a commit on feature, u on a main..feature Review shows the new diff with its Annotations re-located and the marks on unchanged hunks still holding
  done: false
- title: u works the same after the tip was amended
  done: false
- title: u on a..b asks for the tip, offers HEAD, and renames the Review to a..c with its Sidecar, Export and buffer
  done: false
- title: A Review the reviewer named keeps its name, and so does one with no typed record
  done: false
- title: A prefix argument asks for a tip on a followed head too
  done: false
- title: u says so and changes nothing when the tip has not moved, when the Source is not a range, and when the new tip differs from the base by nothing
  done: false
- title: u refuses when another Review already has the new name, naming it, and leaves both as they were
  done: false
- title: With the Sidecar changed on disk, u refuses under the write guard
  done: false
- title: The header's notice is gone after the move
  done: false
- title: u is in both maps and the palette, ADR-0005 and ADR-0010 are amended, and README and CHANGELOG describe it
  done: false
- title: eldev test -B, eldev lint and eldev compile are clean
  done: false
deps:
- dcr-01ma28rj6ss2
- dcr-01ma28rjac5d
links:
- dcr-01ma2cap2epj
---

## Description

When the agent moves the tip, the reviewer has to start a new, empty Review to see the result.

### What to build

u moves a range Review to a new tip and keeps its Annotations and Reviewed marks. Annotations are re-located against the new tip, and marks hold on hunks whose content did not change.

- **Followed head that has moved:** u goes to where the name points now, without a prompt.
- **Fixed head, or a Sidecar with no typed record:** u asks for the tip and offers HEAD.
- **Prefix argument:** u asks for a tip on any range.

### Decisions

- Point 3 of the spec's implementation decisions. Only this command moves the tip, and the base never moves.
- The new diff is taken before anything is written, so a refusal leaves the Review, its files and its buffer as they were.
- A Review still called by the name derived from what was typed takes the name derived from its new ends, and its files and buffer follow. So main..feature keeps its name, and a..b becomes a..c. A name the reviewer chose is kept, as is the name of a Review with no typed record.
- The typed record is updated to the new tip as it was given.
- u is bound in the canonical map, in evil's normal and motion states, and in the palette.

Settled by the user in the revu /iris session (2026-12-17T16:09Z, "all as recommended"), approving the ADR amendment drafts and the answers on /home/jonasrodrigues/wikis/revu/mandates/2026-12-17-land-review-again-epic-report.md:

- Add this amendment to `docs/adr/0005-sidecar-schema-and-write-policy.md`, as a new section at the end, after the typed-record amendment. The text is approved verbatim; the comment line names the target and is not part of the ADR:

    ~~~markdown
    <!-- docs/adr/0005-sidecar-schema-and-write-policy.md, a new section at the end, after the typed-record amendment -->
    ## Amendment: `u` moves a range to a new tip, and nothing else does

    The record decides, and a Review does not move under its Annotations. That
    stands. What changes is that the reviewer can now change the record on
    purpose. A range Review lasts for the whole exchange with an agent, and the
    agent moves the tip. Starting a new Review for each pass left the Annotations
    and Reviewed marks behind in the old one. So one command, on `u`, moves a range
    Review to a new tip, and nothing else moves a tip: reload and reopening still
    read the record as it stands.

    A followed head that has moved goes where its name points now, with no prompt.
    A fixed head, or a Sidecar with no typed record, asks for the tip and offers
    `HEAD`. A prefix argument asks for the tip on any range, so work that changed
    branch can be followed. The base never moves. The typed record takes the new
    tip as it was given. Annotations re-locate against the new head, and a
    Reviewed mark holds wherever a hunk's content did not change, because the
    mark is a digest (ADR-0009).

    The new diff is taken before anything is written, so a refusal leaves the
    Review, its files and its buffer as they were. `u` refuses, and says why, for:
    a Source that is not a range, a tip that has not moved, a new tip that differs
    from the base by nothing, a new name another Review already has, and a
    Sidecar changed on disk (ADR-0007's write guard).

    The name follows the tip only when the reviewer never chose it. A Review still
    called by the name derived from what was typed takes the name derived from its
    new ends, and its files and buffer move as `revu-rename` moves them. So `a..b`
    becomes `a..c`, and `main..feature` keeps its name. A name the reviewer chose
    is kept, and so is the name of a Review with no typed record, since nothing
    says what was typed.
    ~~~

- Add this amendment to `docs/adr/0010-keymap-and-first-party-evil-bindings.md`, as a new section at the end. The text is approved verbatim; the comment line names the target and is not part of the ADR:

    ~~~markdown
    <!-- docs/adr/0010-keymap-and-first-party-evil-bindings.md, a new section at the end -->
    ## Amendment: `u` moves a range to its new tip

    Moving the tip (ADR-0005's amendment) is how every second pass starts, so it
    has a key and not only a place in the palette. `u` is bound in the canonical
    map, in normal and motion states, and in the palette. In evil, `u` is undo,
    which a read-only render has nothing for, and it is no motion, so the rule
    above lets the letter stand in both maps.
    ~~~

- When the reviewer accepts the offered HEAD at the u prompt, the tip is recorded as the commit it resolves to, abbreviated: a fixed head, so the Review is named a..<id>.
- Out of scope: after u, a file the branch added and the agent then renamed cannot be followed (`git diff -M --name-status <base> <head>` has no entry for a path the base lacks), so its Annotations orphan, as the worktree does today. It is a separate bug ticket linked to this one.

The whole spec is the parent epic, dcr-01ma28gnxmzg.


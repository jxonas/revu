---
id: dcr-01ma28rjac5d
title: Say in the header when a range's tip has moved
status: open
type: feature
priority: 1
mode: afk
created: '2026-12-17T15:08:36.044710422Z'
updated: '2026-12-17T16:10:45.586998481Z'
parent: dcr-01ma28gnxmzg
acceptance:
- title: After a commit on feature, reloading or reopening a main..feature Review shows in the header that feature has moved and by how many commits
  done: false
- title: After an amend of the tip, the header says it was rewritten
  done: false
- title: A name that no longer resolves gives no notice and no error
  done: false
- title: A range typed as commit ids, and a Sidecar with no typed record, show no notice and open as they do today
  done: false
- title: Opening a range whose Sidecar predates the typed record is not treated as a parted Source
  done: false
- title: A render that is not an open or a reload runs no git command for the notice
  done: false
- title: ADR-0005 is amended, and README and CHANGELOG describe the notice
  done: false
- title: eldev test -B, eldev lint and eldev compile are clean
  done: false
---

## Description

A Review of main..feature stays on the commit it recorded. Today only the echo area says that feature has moved on, and only when the Review is opened again.

### What to build

A range Review remembers its Revisions as the reviewer typed them, and its header says when the head's name now points at another commit: how many commits ahead it is, or that it was rewritten when the recorded head is not its ancestor.

### Decisions

- Points 2 and 4 of the spec's implementation decisions. The range Source gains an optional record of its base and head as typed. The schema stays at 1.
- The typed record identifies nothing. Comparing a recorded Source with a caller's ignores it, or every older Sidecar would look parted from its own Source.
- A head is followed when what was typed is a name, and fixed when it is a commit id, abbreviated or whole. A fixed head, and a Sidecar with no typed record, get no notice.
- The lookup happens on open and on reload and is remembered between renders.
- Reload and reopening still never move the Review.

Settled by the user in the revu /iris session (2026-12-17T16:09Z, "all as recommended"), approving the ADR amendment drafts and the answers on /home/jonasrodrigues/wikis/revu/mandates/2026-12-17-land-review-again-epic-report.md:

- Add this amendment to `docs/adr/0005-sidecar-schema-and-write-policy.md`, as a new section at the end. The text is approved verbatim; the comment line names the target and is not part of the ADR:

    ~~~markdown
    <!-- docs/adr/0005-sidecar-schema-and-write-policy.md, a new section at the end -->
    ## Amendment: a range records its Revisions as typed, and its header says when its head has moved

    The worktree-vs-Revision amendment leaves a range's parting to the resume echo.
    That is said once, only on reopening, and the next message wipes it. A
    reviewer whose agent commits on the branch learns nothing from `revu-reload`.

    So a range Source may carry its base and head as the reviewer typed them. A
    head is **followed** when what was typed is a name, and **fixed** when it is a
    commit id, abbreviated or whole. On open and on reload, the header resolves a
    followed head and says how many commits ahead of the recorded head it now is,
    or that the tip was rewritten when the recorded head is not its ancestor. A
    fixed head, a name that no longer resolves, and a Sidecar written before this
    amendment get no notice. The answer is remembered between renders, so a render
    that is neither an open nor a reload asks git nothing.

    The typed record identifies nothing. Whether a Sidecar is over the caller's
    Source is asked with the typed record left out, or every Sidecar older than
    this amendment would read as parted from its own Source. The rule above still
    holds: reload and reopening never move the Review. The header only says that
    it could move.

    No schema bump: the record is optional, and an older reader keeps it untouched.
    ~~~

- JSON key names: the ADRs describe fields in prose only, and this slice picks the keys for the typed record of the base and head.

The whole spec is the parent epic, dcr-01ma28gnxmzg.


---
id: dcr-01ma2p792vtd
title: Move the shared test helpers into test/revu-fixture.el
status: open
type: chore
priority: 3
mode: afk
created: '2026-12-17T19:03:49.587749769Z'
updated: '2026-12-17T19:03:49.587749769Z'
tags:
- needs-triage
links:
- dcr-01ma28gnxmzg
---

## Description

The same test helpers have been copied from file to file as the Review-again epic landed. Move one copy of each into test/revu-fixture.el and point the tests at it:

- Header-line reader: `revu-header-test--line` and `revu-ignore-test--header` are the same function; revu-since-test.el has its own `--line` and `--header` readers.
- Private-index commit: `revu-move-tip-test--commit`, `revu-since-test--commit-beta` and `revu-touched-test--commit-alpha` each build a commit on a branch through a temporary `GIT_INDEX_FILE`, so the fixture's worktree, index and checked-out branch stay as they are.
- Alpha text: `revu-since-test--alpha` and `revu-touched-test--alpha` are identical (the alpha baseline with replacements applied).
- Section walk: `revu-reviewed-test--section` and `revu-reload-test--annotation-sections` walk `magit-root-section` by hand, where `revu-fixture-sections` already does the walk; `revu-settle-test--annotation-section` climbs to the enclosing Annotation section.

Behaviour does not change; `eldev test -B` passes with the same count before and after.

Found while landing dcr-01ma28rm9er8 (Touched).

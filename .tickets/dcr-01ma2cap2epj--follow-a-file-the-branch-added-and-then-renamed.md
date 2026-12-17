---
id: dcr-01ma2cap2epj
title: Follow a file the branch added and then renamed, after u
status: open
type: bug
priority: 3
mode: afk
created: '2026-12-17T16:10:55.433123070Z'
updated: '2026-12-17T16:10:55.433123070Z'
tags:
- needs-triage
links:
- dcr-01ma28rjej76
---

## Description

After `u` moves a range Review to a new tip, a file the branch added and the agent then renamed cannot be followed. `git diff -M --name-status <base> <head>` has no entry for a path the base lacks, so the Annotations on that file orphan instead of following the rename. A worktree Review already behaves this way today.

Found while drafting the ADR amendments for dcr-01ma28rjej76 (report: /home/jonasrodrigues/wikis/revu/mandates/2026-12-17-land-review-again-epic-report.md). The user chose to file it outside the Review-again epic (2026-12-17T16:09Z, "all as recommended").

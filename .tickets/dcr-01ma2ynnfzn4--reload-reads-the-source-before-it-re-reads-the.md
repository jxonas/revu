---
id: dcr-01ma2ynnfzn4
title: Reload reads the Source before it re-reads the Sidecar, so a bad Revision locks the Review
status: open
type: bug
priority: 2
mode: afk
created: '2026-12-17T21:31:29.656535266Z'
updated: '2026-12-17T21:31:29.656535266Z'
links:
- dcr-01ma2k44v5k7
---

## Description

A Sidecar whose `base` or `head` is a string that names no commit, such as `"nosuch"`, passes load, since load checks only the type. Every reload then fails in git while reading the Source, before it re-reads the Sidecar. The write guard then blocks every edit, and a force-write writes the bad Review back over the file.

Checking every Revision at load costs a git call per Sidecar, and `revu--reviews` loads every Sidecar each time `revu-open` prompts, so the fix is probably in the reload order rather than in load.

Found in the refine of dcr-01ma2k44v5k7, whose Out list names it.

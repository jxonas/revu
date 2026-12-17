---
id: dcr-01ma2ynnv8yf
title: Keep a file Source path inside the repository
status: open
type: bug
priority: 3
mode: afk
created: '2026-12-17T21:31:30.017222075Z'
updated: '2026-12-17T21:31:30.017222075Z'
links:
- dcr-01ma2k44v5k7
---

## Description

A file Source records a `path`, and load checks only that it is a string. An absolute path, or one that climbs out with `..`, makes revu read a file outside the repository. It only reads, never writes.

Found in the refine of dcr-01ma2k44v5k7, whose Out list names it.

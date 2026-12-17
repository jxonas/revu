---
id: dcr-01ma2ynnac7z
title: Refuse a Revision in a Sidecar that git would read as an option
status: open
type: bug
priority: 1
mode: afk
created: '2026-12-17T21:31:29.477028881Z'
updated: '2026-12-17T21:31:29.477028881Z'
tags:
- security
links:
- dcr-01ma2k44v5k7
---

## Description

A Sidecar's Source `base` or `head` is passed to git as a Revision. One shaped like an option, such as `--output=/path`, reaches `git diff`, `git show` and `git diff -M` as an option, because revu passes no `--end-of-options` before it. git 2.47.3 was seen writing a file this way.

The fix covers every git call that takes a Revision from a Sidecar, not only the ones named here: a class sweep over every reader of a Sidecar's `base` and `head`. dcr-01ma2k44v5k7 checks only that these fields are strings.

Found in the refine of dcr-01ma2k44v5k7, whose Out list names it.

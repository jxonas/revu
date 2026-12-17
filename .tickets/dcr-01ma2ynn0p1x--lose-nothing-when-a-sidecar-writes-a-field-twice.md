---
id: dcr-01ma2ynn0p1x
title: Lose nothing when a Sidecar writes a field twice in one object
status: open
type: bug
priority: 3
mode: afk
created: '2026-12-17T21:31:29.167477275Z'
updated: '2026-12-17T21:31:29.167477275Z'
links:
- dcr-01ma2k452r1b
---

## Description

An agent can write the same field twice in one JSON object of a Sidecar, such as a second `reply` in one Annotation. Emacs 30's `json-parse-string` keeps both keys, revu reads the first, and `json-serialize` drops the second at the next write, so the agent's answer is lost without a word. Emacs 29's parser keeps the last one instead, so the same file reads differently on the two versions.

The parser decides this before any record exists, so the duplicate-id check in `revu-review-validate` cannot see it. A second top-level `annotations` is the same case. It needs its own design: refuse the Sidecar, or keep one of the copies on purpose.

Found in the refine of dcr-01ma2k452r1b, whose Out list names it.

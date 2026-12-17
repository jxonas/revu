---
id: dcr-01ma2ynn4fsw
title: Keep two Sidecars with the same inner name from touching each other's files
status: open
type: bug
priority: 3
mode: afk
created: '2026-12-17T21:31:29.288366068Z'
updated: '2026-12-17T21:31:29.288366068Z'
links:
- dcr-01ma2k452r1b
---

## Description

Two Sidecars can carry the same inner `name`, for example when an agent copies one. `revu-discard`, the saved Hand-off diff and the Export find a Review's other files by that name, so discarding, handing off or exporting one Review can delete or overwrite the other Review's files.

Found in the refine of dcr-01ma2k452r1b, whose Out list names it.

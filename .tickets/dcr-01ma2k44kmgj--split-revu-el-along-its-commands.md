---
id: dcr-01ma2k44kmgj
title: Split revu.el along its commands
status: open
type: chore
priority: 3
mode: afk
created: '2026-12-17T18:09:40.973042344Z'
updated: '2026-12-17T19:03:50.437022602Z'
tags:
- needs-triage
links:
- dcr-01ma28gnxmzg
---

## Description

revu.el is about 1260 lines, over the size limit. Split out naming and discarding a Review, moving a range, plain files, and the Review lifecycle into their own files.

Also share one Source description between the header and the chat Export: revu-chat.el duplicates the header's description of the Source, and the two copies already differ.

Found in the review of the epic dcr-01ma28gnxmzg.

## Notes

**2026-12-17T19:03:50.437022602Z**

Also covers revu-render.el, about 1086 lines and over the size limit: split out the header (revu-render.el:507-744, `revu-header-section` and the `revu-render--header-*` functions) and the point and visibility restore (revu-render.el:908-1085: forgetting visibility, point height, target and heading positions, `revu-render--restore-point`) into files of their own. Folded in here at the user's approval of 2026-12-17T19:02Z, from the landing of the Review-again epic dcr-01ma28gnxmzg.

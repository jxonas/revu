---
id: dcr-01ma2k44kmgj
title: Split revu.el along its commands
status: open
type: chore
priority: 3
mode: afk
created: '2026-12-17T18:09:40.973042344Z'
updated: '2026-12-17T18:09:40.973042344Z'
tags:
- needs-triage
links:
- dcr-01ma28gnxmzg
---

## Description

revu.el is about 1260 lines, over the size limit. Split out naming and discarding a Review, moving a range, plain files, and the Review lifecycle into their own files.

Also share one Source description between the header and the chat Export: revu-chat.el duplicates the header's description of the Source, and the two copies already differ.

Found in the review of the epic dcr-01ma28gnxmzg.

---
id: dcr-01ma2k452r1b
title: Refuse a Sidecar in which two Annotations share an id
status: open
type: bug
priority: 3
mode: afk
created: '2026-12-17T18:09:41.456938779Z'
updated: '2026-12-17T18:09:41.456938779Z'
tags:
- needs-triage
links:
- dcr-01ma28gnxmzg
---

## Description

W, e, S, and replace and remove by id act on every Annotation that shares an id. An agent that copies an Annotation and keeps its id loses the second body at the next W. A Sidecar in which two Annotations share an id should be refused on load.

Found in the review of the epic dcr-01ma28gnxmzg.

---
id: dcr-01ma2ynnnk66
title: Refuse a Sidecar whose Anchor is malformed
status: open
type: bug
priority: 2
mode: afk
created: '2026-12-17T21:31:29.836634146Z'
updated: '2026-12-17T21:31:29.836634146Z'
links:
- dcr-01ma2k44v5k7
---

## Description

Loading a Sidecar never checks an Annotation's Anchor: its line, its count and its shape for the Target's kind. A bad one signals on every render instead of being refused with a message, as ADR-0007 refuses a malformed Sidecar. On reload, the bad Review is already in the buffer's Sidecar handle when the render fails.

The check needs a shape per Target kind, which is a design of its own.

Found in the refine of dcr-01ma2k44v5k7, whose Out list names it.

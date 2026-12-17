---
id: dcr-01ma2k44v5k7
title: Refuse a Sidecar whose Source base or head is not a string
status: open
type: bug
priority: 3
mode: afk
created: '2026-12-17T18:09:41.215112985Z'
updated: '2026-12-17T18:09:41.215112985Z'
tags:
- needs-triage
links:
- dcr-01ma28gnxmzg
---

## Description

A Sidecar whose Source base or head is not a string makes reload signal an error instead of refusing the Sidecar with a message. It should be refused like any other malformed Sidecar.

The bug pre-dates the epic dcr-01ma28gnxmzg; it was found in its review.

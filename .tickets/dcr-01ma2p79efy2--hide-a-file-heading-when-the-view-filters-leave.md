---
id: dcr-01ma2p79efy2
title: Hide a file heading when the view filters leave none of its hunks
status: open
type: bug
priority: 3
mode: afk
created: '2026-12-17T19:03:49.960310455Z'
updated: '2026-12-17T19:03:49.960310455Z'
tags:
- needs-triage
links:
- dcr-01ma28gnxmzg
---

## Description

With `c` (only what changed since the Hand-off) on together with hide-reviewed or annotated-only, a file heading can render with none of its hunks under it.

`revu-render-diff` (revu-render.el:789) decides a file and its hunks separately: the file is kept when KEEP-P passes on its path, and each hunk when KEEP-P passes on the hunk. The filters compose with `and` (revu.el:386-390), and each one judges a file by a different hunk: `revu-since-kept-p` keeps a file when any hunk changed since the Hand-off, hide-reviewed keeps it when not every hunk is Reviewed, annotated-only when any Annotation is on it. So a file whose changed hunks are all Reviewed, and which still has an unreviewed unchanged hunk, passes both at file level while every hunk is dropped. The same happens with annotated-only when the changed hunks carry no Annotation and the annotated ones are unchanged and settled. annotated-only together with hide-reviewed already shows an empty heading the same way. The Ignored filter hides whole paths and cannot cause it.

`revu-since-toggle` promises that "a file with nothing left to show is hidden whole", which holds for `c` alone but not combined.

Fix: render a file only when a hunk of it survives the filters, it has no hunks (a plain, binary or mode-only file), or a file Annotation renders under its heading. Tests for each combination with `c`, and for annotated-only with hide-reviewed.

Found while landing the `c` filter (dcr-01ma28rm2745).

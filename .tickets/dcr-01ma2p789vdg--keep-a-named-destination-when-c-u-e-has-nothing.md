---
id: dcr-01ma2p789vdg
title: Keep a named destination when C-u E has nothing to export
status: open
type: bug
priority: 3
mode: afk
created: '2026-12-17T19:03:48.789133095Z'
updated: '2026-12-17T19:03:48.789133095Z'
tags:
- needs-triage
links:
- dcr-01ma28gnxmzg
---

## Description

`C-u E` asks for a destination file. When the Review says nothing revdiff can carry (every Annotation settled, or none left), `revu-export` deletes whatever file sits at that destination before saying "nothing was written" (revu-export.el:297-308).

The deletion is right for the default destination, `.revu/exports/<review>.md`: an Export left there from an earlier pass would hand an agent withdrawn feedback, and no file is the truthful empty Export. A destination the reviewer named is a different case. It may be a file revu never wrote, or one the reviewer keeps for another purpose, and an empty Review is no reason to remove it.

Fix: delete only at the default destination. With a named destination and nothing to export, leave the file alone, write nothing, and say so. Add a test beside the existing "A destination other than the one beside the Sidecar is written instead" test in test/revu-export-test.el.

Found while refining dcr-01ma28rkvdbs (settled Annotations leave every Export).

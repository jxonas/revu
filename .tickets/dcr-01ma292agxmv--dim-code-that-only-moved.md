---
id: dcr-01ma292agxmv
title: Dim code that only moved
status: open
type: feature
priority: 2
mode: afk
created: '2026-12-17T15:13:55.736209222Z'
updated: '2026-12-17T15:13:55.736209222Z'
acceptance:
- title: A block moved within a file, and one moved to another file, are dimmed where they left and where they arrived
  done: false
- title: A line edited within a moved block is not dimmed
  done: false
- title: A block moved with only its indentation changed is drawn as moved, and told from one moved exactly
  done: false
- title: Short runs such as a lone brace or blank lines are never called moved
  done: false
- title: It works in a patch Review
  done: false
- title: Annotating, visiting, Reviewed marks, Exports and header figures are the same with it on and off
  done: false
- title: Annotating and marking do not repeat the work, and the render cost test covers a large diff with it on
  done: false
- title: The variable turns it off, GLOSSARY gains the term, and README and CHANGELOG describe it
  done: false
- title: eldev test -B, eldev lint and eldev compile are clean
  done: false
deps:
- dcr-01ma28rk9zxk
---

## Description

A block moved within a file or to another file is drawn as removed lines in one place and added lines in another. The reviewer reads it twice as if it were new, and cannot tell whether it was changed on the way.

### What to build

Lines that only moved are drawn dimmed on both sides, so that what stands out is what was really added, removed or edited. A line edited within a moved block is not dimmed.

### Decisions

- A moved block is a run of consecutive removed lines that appears as a run of consecutive added lines anywhere in the Source, in the same file or another.
- A block counts only when it holds at least 20 letters and digits, the threshold git's own moved-line detection uses, so that braces and blank lines are not called moved.
- Lines whose indentation alone changed count as moved. In Python and the like indentation carries meaning, so the drawing tells them from lines moved exactly.
- It is worked out from the parsed diff and not from git's coloured output, so it works for a patch too and the parser keeps reading plain text.
- It is worked out over the whole Source, Ignored paths included, and kept between renders.
- Moved is derived, never persisted, and is drawing only. It takes no Reviewed mark, hides nothing and changes no header figure.
- The marking does not rest on colour alone, and stays apart from the marker for lines new since the Hand-off, which is why this waits for that ticket.
- A customization variable turns it off. It is on by default.

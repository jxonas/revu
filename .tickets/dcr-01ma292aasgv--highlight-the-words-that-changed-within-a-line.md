---
id: dcr-01ma292aasgv
title: Highlight the words that changed within a line
status: open
type: feature
priority: 2
mode: afk
created: '2026-12-17T15:13:55.537171828Z'
updated: '2026-12-17T15:13:55.537171828Z'
acceptance:
- title: A line with one word changed has only that word highlighted, on the removed and on the added side
  done: false
- title: Lines only added or only removed, and runs with little in common, are drawn as before
  done: false
- title: Annotating, visiting, Reviewed marks and Exports are the same with it on and off
  done: false
- title: It shows together with the marker for lines new since the Hand-off
  done: false
- title: Annotating and marking do not repeat the comparison, and the render cost test covers a large diff with it on
  done: false
- title: The variable turns it off, and README and CHANGELOG describe it
  done: false
- title: eldev test -B, eldev lint and eldev compile are clean
  done: false
deps:
- dcr-01ma28rk9zxk
---

## Description

A changed line is drawn whole in the colour of its Origin. When one word of a long line changed, the reviewer has to compare the removed and the added line by eye.

### What to build

Where removed lines are followed by the added lines that replace them, the words that differ are highlighted within the lines, as diff-mode's refinement does.

### Decisions

- Only a run of removed lines directly followed by a run of added lines is compared. Lines only added or only removed are drawn as today.
- When the two runs have little in common nothing is highlighted: colouring nearly every word says nothing.
- The faces inherit from diff-mode's refinement faces, so themes apply.
- It is drawing only. The line's text, its Target, the digests of Reviewed marks and every Export stay as they are.
- It stays readable together with the marker for lines new since the Hand-off, which is why this waits for that ticket.
- revu draws the whole buffer again on every change (ADR-0008), so the comparison is kept between renders and made again only when the Source is.
- A customization variable turns it off. It is on by default.
- It applies to every diff Source, a patch included. A plain file has no changed lines.

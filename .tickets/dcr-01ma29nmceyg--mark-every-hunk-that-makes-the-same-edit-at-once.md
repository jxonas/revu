---
id: dcr-01ma29nmceyg
title: Mark every hunk that makes the same edit at once
status: open
type: feature
priority: 2
mode: afk
created: '2026-12-17T15:24:28.425140193Z'
updated: '2026-12-17T15:24:28.425140193Z'
acceptance:
- title: Hunks making the same edit in several files each say how many others there are, and a hunk with no twin says nothing
  done: false
- title: A rename on lines that otherwise differ is one group, and a hunk that also changes something else is not in it
  done: false
- title: m marks the whole group, says how many hunks in how many files, and leaves every other hunk unread
  done: false
- title: The Sidecar holds one ordinary mark per hunk, and editing one hunk afterwards makes only that one stale
  done: false
- title: A prefix argument unmarks the group
  done: false
- title: m on a hunk with no twin, or off a hunk, says so and changes nothing
  done: false
- title: Hunks on hidden Ignored paths are neither counted nor marked
  done: false
- title: With the Sidecar changed on disk, m refuses under the write guard
  done: false
- title: It works in a patch Review
  done: false
- title: Annotating and marking do not repeat the grouping, and the render cost test covers a large diff with many twins
  done: false
- title: m is in both maps and the palette, GLOSSARY gains the term, ADR-0009 and ADR-0010 are amended, and README and CHANGELOG describe it
  done: false
- title: eldev test -B, eldev lint and eldev compile are clean
  done: false
deps:
- dcr-01ma292aasgv
---

## Description

A rename or an API migration puts the same edit in dozens of hunks. The reviewer reads the first and presses r on the rest while skimming, which is how the one hunk that differs gets missed.

### What to build

The heading of a hunk that shares its edit with others says how many: "same edit in 39 other hunks". m on such a hunk marks every hunk of the group Reviewed at once. A hunk whose edit differs in any way is not in the group, so it stays unread and stands out.

### Decisions

- Two hunks make the same edit when their changed lines give the same sequence of edits. Context lines, line numbers, paths and indentation take no part.
- Where removed lines are replaced by added ones, the edit is the words that differ, as the word-level comparison finds them. So getUser(id) to fetchUser(id) and getUser(x) to fetchUser(x) are one edit, and a hunk that also adds an argument is another. This is why the ticket waits for that comparison.
- Lines only added or only removed, and runs with too little in common for the word-level comparison, are compared by their whole text.
- The comparison is exact. Nothing is grouped for being similar.
- m writes one ordinary Reviewed mark per hunk, as marking a run does (ADR-0009). Nothing about the group is persisted, and each mark goes stale on its own.
- m marks only hunks the Review would show: one on a hidden Ignored path is neither marked nor counted. Folded hunks and those hidden by the reviewed filter do count.
- It says how many hunks it marked and in how many files, then moves on as r does. A prefix argument unmarks the group, as it does for r.
- The groups are worked out from the parsed diff and kept between renders.
- m is bound in the canonical map, in evil's normal and motion states, and in the palette. A plain file has no groups.

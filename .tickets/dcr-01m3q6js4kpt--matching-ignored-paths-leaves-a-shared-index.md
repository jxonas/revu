---
id: dcr-01m3q6js4kpt
title: Matching Ignored paths leaves a shared index behind under core.splitIndex
status: open
type: bug
priority: 3
mode: afk
created: '2026-09-29T18:24:39.571457790Z'
updated: '2026-09-29T18:24:39.571457790Z'
acceptance:
- title: With core.splitIndex=true, matching Ignored paths leaves .git/ as it found it
  done: false
- title: A test in test/revu-ignore-test.el covers it
  done: false
---

## Description

`revu-diff-ignored-paths` builds a throwaway index through `GIT_INDEX_FILE`, and deletes that file and its `.lock` when it is done. With `core.splitIndex=true`, the scratch `git update-index` also writes a `.git/sharedindex.<sha>` file, and nothing deletes it. Every time a Review works out its Ignored paths, one more such file lands in the repository's `.git/`.

The scratch calls can turn the split index off for themselves, for example with `-c core.splitIndex=false` or `update-index --no-split-index`, so that the throwaway index is the only file git writes.

The code review of the envrc fix, where a buffer-local `process-environment` sent the scratch index to the real `.git/index`, found this.

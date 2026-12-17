---
status: accepted
---

# Re-anchoring follows git renames; path resolution is derived, never persisted

Extends ADR-0003. When a Review loads and a Target's `path` no longer exists,
revu follows renames for git Sources: one `git diff -M --name-status
<base>..worktree` call per load (git's default 50% similarity — a false
positive just orphans the lines when content search fails). Plain-file Sources
never follow: a missing file orphans its Annotations, even inside a git repo,
so behavior does not depend on whether a directory happens to be a repository.
A content-digest fallback for plain files is additive later if this stings.

The rename yields a **path resolution** — `present`, `renamed` (with the new
path), or `deleted` — derived per path at load, beside the per-Annotation
anchor states and under the same rule: never persisted. Anchor states stay
line-scoped: a pure rename with an intact line derives `fresh`; `moved` keeps
its single meaning of "the line was re-found elsewhere than recorded". Deletion
adds no fourth anchor state — the file's Annotations derive `orphaned`, and the
`deleted` path resolution says why, so the UI badges the file header instead of
every line.

The Target `path` is immutable: it records the path at annotation time and is
never rewritten, on load or on save. Removed-line re-location depends on this —
the base blob lives at `git show <base>:<old-path>`, not the new path. After a
rename, new Annotations record the new path, so one file may legitimately
appear under two paths in a sidecar; whoever groups by file resolves them
together.

## Consequences

- An agent reading the sidecar sees paths as they were at annotation time.
  Rendering resolved current paths is the exporter's job: path resolution facts
  are derived and available at export time (Export & sidecar commands ticket).
- Rename following costs one extra git call on load, only when a path is
  missing from the worktree.

## Amendment: a range resolves its paths between its base and its head

The decision above asks about `<base>..worktree` for every git Source, and for
a range it did so on purpose: the question was what became of a path by now.
But a range's head is the content the reviewer read and annotated, and the
disk may hold another branch, where a file the head holds can be missing.

So a range resolves a path by comparing its base with its head. A path is
missing when the head does not hold it, and `git diff -M --name-status <base>
<head>` says whether it was renamed or deleted. A file the head holds and the
disk does not keeps its Annotations. The worktree, staged and plain-file
Sources still ask the disk, and a patch still asks nothing.

## Amendment: a staged Review resolves its paths between its base and the index

A staged Review read the index, not the disk, so asking the disk what became of
a path resolved a file deleted or moved on disk but still staged as `deleted`,
and orphaned its Annotations. So a staged Review resolves a path by comparing
its base with the index, as a range compares its base with its head. A path is
missing when `git ls-files --cached` does not list it, and `git diff -M
--name-status --cached <base>` says whether it was renamed or deleted. A file
the index holds and the disk does not keeps its Annotations, and a file the
disk holds and the index does not, after `git rm --cached`, is `deleted`.

This narrows the range amendment's last sentence: the worktree and plain-file
Sources still ask the disk, and a patch still asks nothing. It also narrows the
Consequences' "one extra git call on load, only when a path is missing from the
worktree": that holds for the worktree Source. A range and a staged Source pay
one git call on every load that has an annotated path, `git ls-tree` for a range
and `git ls-files` for a staged Source, to learn what is missing, and the rename
call only when something is.

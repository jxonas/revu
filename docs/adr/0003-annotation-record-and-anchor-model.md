---
status: accepted
---

# The canonical Annotation record, and Anchors that re-locate against file content

An Annotation is `{id, kind, target, anchor, body, created, updated}`. `id` is a
ULID and is the record's identity, so two Annotations may share a Target (a
`question` and a `change` on the same line); revdiff cannot express that, and
resolving the resulting export collision belongs to the Export ticket. `target`
is a tagged object — `review`, `file`, `line`, or `range` — rather than
revdiff's `Line == 0` sentinel; the exporter flattens to sentinels on the way
out. A hunk annotation is a `range`, not a fifth type.

A diff-line Target carries `origin` (`added | removed | context`) alongside its
single file line number, following revdiff's rule that removals are numbered in
the old file and everything else in the new. `origin` determines the side, so
revdiff's `(File, Line, Type)` export key derives mechanically from the record.
A plain-file Target is the same shape with `origin` absent — the Source kind
lives once on the Review, not on every Annotation.

The Anchor stores the annotated line verbatim (no trailing newline), three lines
of leading and trailing context, and a digest of the anchored file's content;
a `range` anchors both endpoints independently plus the line count. Re-location
searches **file content, never the diff**: diff line offsets are an artifact of
the hunk algorithm and are regenerated on every `git diff`, while path plus side
plus content survives a rebase. Search order is digest match (line number
trusted), then exact line-text match nearest the recorded number, then the same
with leading and trailing whitespace stripped, then the context window; ties
inside the window orphan the Annotation rather than guess. Anchor state —
`fresh`, `moved`, `orphaned` — is derived on load and never persisted, because a
stored state is a lie as soon as the file is edited outside Emacs.

## Consequences

- Because removed lines are absent from the working tree, a Review records the
  Revisions its Source came from (`base`, and `head` for a ref range) and
  re-locates them inside `git show <base>:<path>`. An uncommitted working-tree
  Source has no base blob, so its removed-line Anchors are `fresh` while the
  worktree is unchanged and `orphaned` otherwise.
- Context size is fixed at three lines and baked into the record, so an agent
  reading the sidecar needs no Emacs configuration to interpret it. The search
  radius is a defcustom (default 500 lines) and only governs the degraded path.
- This ADR fixes only the Review fields anchoring requires (Source kind, `base`,
  `head`). Sidecar naming, schema version, ordering, and review-level note
  handling are the Export & sidecar commands ticket's to settle.
- No `author` field in v0. It is additive when a multi-reviewer story exists.

## Amendment: a patch Annotation carries no Anchor

An Anchor re-locates a Target against file content after the Source changes. A
patch Source (ADR-0005's worktree-vs-Revision amendment) has neither half of that. There is no file
content to search — the diff may have been taken on another machine, and
`git show` has nothing to give for a path this repository has never held — and
there is nothing to drift, because the record is the diff text the reviewer
read and a patch is immutable.

So a `line` or `range` Annotation on a patch is written with `anchor` absent,
and re-locates at the line it was recorded on: permanently `fresh`. That is the
same path an Annotation an agent appended without an Anchor already takes, and
it is exact here rather than a fallback. A patch also records no `base`: it was
not necessarily taken here, so there is no blob for a removed line to be read
from, and it needs none, because the diff text is what holds the line.

## Amendment: every git Source records a base, and a removed line re-locates in its blob

The Consequences above say an uncommitted working-tree Source has no base blob,
so its removed-line Anchors are `fresh` while the worktree is unchanged and
`orphaned` otherwise. That assumed the worktree Source was a diff against the
index. It is not: it is `git diff <revision>` against `HEAD` or any other
Revision (ADR-0005's worktree-vs-Revision amendment), and it records the
commit that Revision resolved to as `base`, exactly as the staged and the
range Source do.

So every git diff Source records a commit as its base, and a line the diff shows
as removed was removed from that commit. It re-locates inside
`git show <base>:<path>`, as the first sentence of that consequence already
describes, and a reload after a commit or a rebase keeps finding it. A removed
line always belongs to a path the base carries, so an all-added file never needs
a base blob, and neither does the plain-file Source, which has no removed lines
at all. The patch Source stands apart as the amendment above records it: it
names no Revision this repository need have, records no `base`, and its
Annotations carry no Anchor to re-locate.

The one case left with no blob to search is a recorded base the repository no
longer holds, a commit rewritten and pruned or absent from a shallow clone.
There, and only there, the fresh-while-unchanged, orphaned-otherwise rule
applies: the line is nowhere to search for, and searching the current file for
its text would report a line the reviewer never annotated.

## Amendment: a range is located in its head

A range's Anchor is taken in its head, `git show <head>:<path>`, but it was
located in the file on disk, as every git Source's was. The two are the same
file only while the head is checked out. With another branch on disk, an
Annotation made on line 40 was drawn as `moved` and exported as line 43.

So for a range Source the current content of a path is its blob at the
recorded head, and the disk takes no part. A removed line still re-locates in
the base blob. Every other Source is located as before. Every consumer of a
Placement gets this without asking for it: the render, the header's figures
and the Export.

Visiting is the one consumer that wants the disk, because it opens the file
there. `RET` takes the line as the head has it and re-locates it in the file
on disk with the same Anchor search, following a rename. When the search finds
nothing it says so and stays put, rather than land on the head's line number
in a file that does not hold that line.

## Amendment: a staged Review is located in the index

A staged Review's Anchor is taken in the index, `git show :<path>`, but it was
located in the file on disk. The two are the same file only while the worktree
holds what was staged. With two lines put in above the Target and left
unstaged, an Annotation made on line 2 was drawn under its file's heading as
`moved` and exported as line 4, and one on a file deleted or moved on disk but
still staged was orphaned.

So a staged Source is located as a range is, with the index in place of the
head: the current content of a path is its blob in the index, and the disk
takes no part. A removed line still re-locates in the base blob. This narrows
the range amendment's "Every other Source is located as before": a range and a
staged Source are located in their own content, the worktree and plain-file
Sources on disk, and a patch anchors in nothing.

Visiting still opens the file on disk. `RET` takes the line as the index has it
and re-locates it in the file on disk with the same Anchor search. To find the
file it compares the index with the disk: a path the disk lacks is followed to
the name `git diff -M --name-status`, the index against the worktree, gives it.
git sees a rename there only when the new name is in the index too, as after
`git add -N`; a file moved with a plain `mv` reads as deleted, and `RET` says the
file is gone. When the search finds nothing it says so and stays put.

# Diff Reviewer (revu)

An Emacs package for reviewing diffs and files with inline annotations, persisted as structured data that AI agents and scripts can read.

## Language

**Review**:
A named collection of Annotations over one Source, stored as one sidecar file.
_Avoid_: Session, annotation set

**Annotation**:
One note written by the reviewer and attached to a Target. Carries a Kind.
_Avoid_: Comment, remark, note (as a noun for the record)

**Kind**:
What the reviewer means by an Annotation: a `question` to be answered, a `change` to be made, or a `note` with no action expected.
_Avoid_: Severity, type, category

**Target**:
What an Annotation is attached to: a line, a line range, a whole file, or the Review as a whole.
_Avoid_: Location, position, scope

**Anchor**:
The data stored with a Target that re-locates it against file content after the
Source changes. An Anchor is `fresh` when it still matches, `moved` when it was
re-found elsewhere, and `orphaned` when it was not found at all.
_Avoid_: Position, offset

**Placement**:
An Annotation resolved against the current Source at load time: the
Annotation itself with its Anchor state, its Path resolution and whether it
is Touched. Derived on load, never persisted; what a renderer consumes and
what the core hands back.
_Avoid_: Resolved annotation, located annotation, hit

**Origin**:
Which side of a diff a line belongs to: `added`, `removed`, or `context`.
Removed lines are numbered in the old file, the rest in the new.
_Avoid_: Side, change type

**Path resolution**:
Where a Target's `path` stands at load time: `present`, `renamed` (with the new
path), or `deleted`. Derived per path on load, like Anchor state; never
persisted. _Avoid_: File status, rename state

**Reply**:
An agent's answer attached to an Annotation. Its presence marks the
Annotation as answered.
_Avoid_: Response, resolution, comment

**Settled**:
The reviewer's persisted assertion that an Annotation needs nothing more. A
Reply does not settle.
_Avoid_: Resolved, done, closed

**Reviewed mark**:
The persisted assertion that the reviewer has read a region, recorded as a
content digest taken when marking, with the base-file lines the region
covered. The digest is the mark's identity; the lines are only its locality,
and say which region an assertion that has stopped holding was about.
_Avoid_: Seen, viewed, checked-off

**Reviewed state**:
Where a region stands against the Reviewed marks at load time: `reviewed`
when a mark's digest matches its content, `stale` when a mark was taken over
it but no longer matches, and `unreviewed` when none was ever taken. Derived
on load, like Anchor state and Path resolution; never persisted. Rendered as
a glyph on the region's heading, so it does not depend on a fold.
_Avoid_: Read status, seen state, staleness flag

**Coverage mark**:
The repository-wide claim, held by legu rather than by a Review, that a
human has read a region of a file as it stands on disk. Taking one over a
hunk also takes that hunk's Reviewed mark; taking a Reviewed mark never
takes a Coverage mark.
_Avoid_: legu mark, review record

**Ignored path**:
A path the repository's ignore list, `.review/ignore`, says is not worth
reading. A Review hides it by default but its Source still holds it: hiding
it is not a Narrowing.
_Avoid_: excluded file, hidden file

**Revision**:
The immutable commit a diff Source was generated from.
_Avoid_: Ref, version, base (bare)

**Sidecar**:
The JSON file under `<project-root>/.revu/reviews/` that persists one Review. It is
the review state itself, not a flush of it, and the canonical record agents
read.
_Avoid_: Database, save file, dump

**Scratch bucket**:
The Review under the name derived from its Source, which every entry command
opens and re-opens without asking. A Review given a name of its own with
`revu-rename` stops being one.
_Avoid_: Unnamed review, temporary review, draft

**Source**:
The thing under review: a diff or a plain file. A diff Source may carry a
Narrowing. A **patch** is the diff Source recorded as its own text — a
unified diff pasted from a mail, a review page or another machine, which
names no Revision this repository need have. A **range** is the diff Source
between a base Revision and a head Revision, its **tip**; its present is its
head, whatever is checked out, so the disk takes no part in where its
Annotations stand. A **staged** Source is the diff Source between a base Revision and the
index; its present is the index, whatever the worktree holds since, so the disk takes no
part there either. Only moving the tip changes a range's head, and the Review
moves with it; its base never moves.
_Avoid_: Input, document, subject

**Narrowing**:
The pathspecs a diff Source is limited to. A narrowed Source is a different
Source, with its own Review, from the full one over the same Revisions; no
Narrowing means every path.
_Avoid_: Filter, file selection, scope

**View filter**:
A switch in one review buffer that leaves sections out of the render: hide
what is Reviewed, only what is annotated, hide the Ignored paths, and only
what changed since the Hand-off. Never persisted. The Source stays whole, so
unlike a Narrowing a View filter makes no other Review.
_Avoid_: Narrowing, scope, toggle

**Bridge**:
An opt-in door from another tool's own commands into a Review, mapping what
that tool was about to show onto a Source. The magit Bridge is the only one.
_Avoid_: Integration, plugin, extension

**Export**:
A rendering of a Review in a consumer-facing format: revdiff markdown, or
the chat Export a **Hand-off** copies for an agent's chat.
_Avoid_: Output, dump, report

**Hand-off**:
The moment the reviewer copies Annotations for an agent's chat with `W`.
Each Annotation copied is marked as sent and keeps the number it was given.
The Review keeps the diff as it was then.
_Avoid_: Send, submit, handoff (the path and its contract)

**New since the Hand-off**:
Said of a line that the diff at the Hand-off did not have. A hunk is `new`
when all its changed lines are, `changed` when some are or when it has lost
lines it had then, and `gone` when nothing of it is left. Derived, never
persisted.
_Avoid_: fresh (an Anchor state)

**Touched**:
A handed-over, unsettled Annotation whose lines have changed since the
Hand-off. Derived, never persisted.
_Avoid_: Stale, outdated, moved (an Anchor state)

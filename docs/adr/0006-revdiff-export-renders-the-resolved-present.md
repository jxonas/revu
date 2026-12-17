---
status: accepted
---

# The revdiff Export renders the resolved present, and drops what revdiff cannot say

revdiff compatibility is table stakes, not the model (ADR-0001): the Export
exists so revdiff's agent plugins work unchanged, and anything richer reads
the sidecar. Additional export formats are additive later — new exporters
over the same record, no migration. Three lossy mappings follow.

**Collisions concatenate.** revdiff identity is `(File, Line, Type)` with a
last-write-wins importer, while two Annotations may share a Target
(ADR-0003). The exporter merges colliding records into one, bodies separated
by a blank line, Kind still visible per body via the `??` convention on
`question`s. Emitting both would silently drop one on any round-trip.

**Review-level Annotations are dropped, loudly.** revdiff has no
review-level record and its parser errors on content before the first `## `
header, so a prose preamble would break importability, and a pseudo-path
file-level header would poison agents with a file that does not exist. The
export command echoes a warning with the dropped count.

**Paths and line numbers are today's, not annotation-time's.** The sidecar
keeps annotation-time paths (ADR-0004) and recorded numbers; the consumer of
an Export acts on today's files. So the exporter emits resolved current
paths — merging a file that appears under old and new path into one group —
and the re-found line number for `moved` Anchors. `orphaned` Annotations are
included at their recorded numbers rather than silently lost: the body still
tells the agent what was meant, and revdiff never validates line existence
on import.

The Export writes to `.revu/<review>.md` beside the sidecar, overwritten on
each export; a prefix argument prompts for an alternate destination. The
export command and `revu-sidecar-path` both push the absolute path to the
kill ring and echo it — that path is what the reviewer hands the agent.

## Amendment: the Export has a second sink, the kill ring; files move to `exports/`

The file Export hands an agent a path plus the agent contract on the kill
ring; nothing put the rendered text itself where a reviewer could paste it
into a pull request, a chat, or a prompt. `revu-export-kill` renders the same
revdiff markdown and puts the body on the kill ring, writing nothing to disk.
It is a separate command rather than a prefix-argument mode of `revu-export`
so that the two copies — the path and its contract, and a body — are never
confused, and the file Export keeps its contract intact. The rendering is
shared unchanged: one rendering, two sinks, so what is pasted and what is on
disk never drift. A human-facing rendering that keeps review-level
Annotations is a separate exporter, additive later as this ADR already
allows, not a variant of this one.

Per the amendment to ADR-0005, the file Export now writes to
`.revu/exports/<review>.md` rather than beside the Sidecar.

## Amendment: for a range, today is its head

"Paths and line numbers are today's" meant the files on disk, for every
Source. For a range, today is now its head (ADR-0003's amendment): the head is
what the reviewer read, and with another branch checked out, the disk's line
number sent the agent to the wrong line. Every other Source exports as before.

## Amendment: `W` is a chat Export of its own, and copying it is the Hand-off

The kill-ring sink copied every Annotation each time, dropped those on the
Review as a whole, and could not tell a `change` from a `note`, because
revdiff's format cannot. Those are the losses that matter to a reviewer
pasting into an agent's chat. So `W` runs a new exporter over the same record,
as this ADR already allows, and not a variant of the revdiff one. The pair
above stands: `revu-export-kill` still puts the revdiff rendering on the kill
ring, now from the palette only (ADR-0010's amendment), and `E`'s output does
not change.

The chat Export opens with the Source, named as the header names it, and the
commit read. Each item has a number, its Kind and the lines it is about,
quoted, so that the agent can answer by number and find a line after the
numbers shift. Annotations on the Review as a whole are kept and come first,
then the rest by path and line. Two Annotations on one line are two items.
- A removed line says so and gives its old line number.
- A file Annotation has no quote.
- A range longer than ten lines is shortened in the middle.
- An orphaned Annotation quotes the text it was made on and says that text was not found.
- A multi-line body is indented under its item.

Copying is the **Hand-off**, and unlike any Export before it, it writes the
Sidecar. Each Annotation copied gets a number at its first copy, in copy
order, and is marked as sent. The Review keeps when the last Hand-off was and
the next number to give, so a deleted number is never reused. `W` copies only
what has not been handed over. Editing a body clears its sent mark, so the
correction is copied again under the number it kept. A prefix argument copies
every Annotation. With nothing to copy there is no Hand-off: `W` says so and
leaves the kill ring and the Sidecar alone. Because it writes, the write guard
(ADR-0007) is checked first; the Sidecar is written and the buffer rendered
next, and the kill ring is set last, so a refusal leaves the reviewer's last
kill in place.

Every new field is optional and checked for type like any other. The schema
stays at 1.

## Amendment: settled Annotations are left out of every Export

An agent handed a settled Annotation (ADR-0007's amendment) would act on it
again. So every Export leaves settled Annotations out: the chat Export with or
without a prefix argument, the revdiff file and the revdiff copy. A Review
whose every Annotation is settled exports as nothing, which revdiff's plugins
already read as a review that is complete.

## Amendment: for a staged Review, today is the index

"The consumer of an Export acts on today's files" sent the line numbers of the
files on disk. For a staged Review that sentence no longer decides the number:
the Export gives the line as the index has it (ADR-0003's staged amendment).
A staged diff numbers its added and context lines in the new file, which is
the index, under the numbering rule ADR-0003 takes from revdiff. So the index's
number is the one the diff on screen shows beside the Annotation, and the one
revdiff's own `--staged` review gives the same line.

The cost is known and accepted. With unstaged lines put in above a Target, the
file on disk holds the line that many lines further down, and the revdiff
Export, `E` and the revdiff copy, carries only a path and a number and quotes
nothing, so it sends an agent working in the worktree to the wrong line. The
chat Export, `W`, quotes each line, so an agent handed that one can find the
line by its text.

This narrows the range amendment's "Every other Source exports as before": a
range exports its head's numbers and a staged Review the index's, the worktree
and plain-file Sources export the disk's, and a patch exports the lines its
Annotations were recorded on.

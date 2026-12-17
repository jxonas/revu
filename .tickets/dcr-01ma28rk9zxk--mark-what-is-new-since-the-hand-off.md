---
id: dcr-01ma28rk9zxk
title: Mark what is new since the Hand-off
status: open
type: feature
priority: 1
mode: afk
created: '2026-12-17T15:08:37.050311660Z'
updated: '2026-12-17T16:38:02.301375548Z'
parent: dcr-01ma28gnxmzg
acceptance:
- title: A line edited inside a hunk after W is marked new and its hunk says changed, while the other lines of that hunk are unmarked
  done: false
- title: A hunk that only shifted in the file is unchanged, and one that lost lines is changed
  done: false
- title: The header counts changed, new and gone hunks, and says nothing of this before the first Hand-off
  done: false
- title: Two hunks merged into one, repeated identical lines, a renamed file and an untracked file are compared as decided
  done: false
- title: It works in worktree, staged and range Reviews, and survives several reloads and closing and reopening the Review
  done: false
- title: A missing or unreadable saved diff is said once and the Review opens without a comparison
  done: false
- title: Rename moves the saved diff and discard deletes it
  done: false
- title: With the Sidecar changed on disk, W refuses and the saved diff is as it was
  done: false
- title: Annotating, visiting and copying on a marked line work as on any other
  done: false
- title: The render cost test covers a Review with a Hand-off through the real render
  done: false
- title: GLOSSARY gains New since the Hand-off, ADR-0005 is amended, and README and CHANGELOG describe it
  done: false
- title: eldev test -B, eldev lint and eldev compile are clean
  done: false
deps:
- dcr-01ma28rjwcfb
---

## Description

When an agent's work comes in, every updated hunk is shown whole. The reviewer has to find by eye which lines changed since the pass they already did.

### What to build

W also saves the diff the reviewer was looking at. From then on the Review marks each line that diff did not have, says on each hunk's heading whether it is new or changed, and counts changed, new and gone hunks in the header. It works in worktree, staged and range Reviews, and needs no Reviewed marks.

### Decisions

- Points 6 to 9 of the spec's implementation decisions.
- The unified diff text is saved as it was shown, one file per Review, in a directory of its own under .revu and not in the Sidecar. Each Hand-off overwrites it. It is written after the guard and before the Sidecar. Rename and discard take it along. Patch and plain-file Reviews save none.
- The saved text goes through the existing parser. Files are paired by path, following a rename through the old path. Within a file, the added and removed lines of the two diffs are aligned in order by Origin and text. Context lines and line numbers take no part.
- A line with no partner is new. A hunk is new when none of its changed lines has a partner. It is changed when some do and some do not, or when an old hunk it shares a partner with has lost lines. Otherwise it is unchanged. An old hunk with no partners is gone: counted, not drawn.
- The comparison is made when the Source or the saved diff changes and kept between renders. Files whose diff is the same skip the alignment.
- The marker does not rest on colour alone and changes neither the line's text nor its Target. The state on the heading is independent of the Reviewed glyph.
- Only a Hand-off resets the comparison. Reload and a change of tip do not.

Settled by the user in the revu /iris session (2026-12-17T16:09Z, "all as recommended"), approving the ADR amendment drafts and the answers on /home/jonasrodrigues/wikis/revu/mandates/2026-12-17-land-review-again-epic-report.md:

- Add this amendment to `docs/adr/0005-sidecar-schema-and-write-policy.md`, as a new section at the end. The text is approved verbatim; the comment line names the target and is not part of the ADR:

    ~~~markdown
    <!-- docs/adr/0005-sidecar-schema-and-write-policy.md, a new section at the end -->
    ## Amendment: a Hand-off keeps the diff it was made on, beside the Sidecar

    To show what is new since the Hand-off (ADR-0006's amendment), a Review needs
    the diff as the reviewer saw it at that moment. The Sidecar is the wrong place
    for it: agents read the Sidecar, and a diff can be large. So each Hand-off
    writes the unified diff text, as it was shown, to one file per Review. The
    file sits in a directory of its own under `.revu/`, named for the glossary
    noun as `reviews/` and `exports/` are. Each Hand-off overwrites it, and no
    history is kept. It is written after the write guard and before the Sidecar.
    Every command that moves or deletes a Review's Sidecar moves or deletes this
    file too. A patch or plain-file Review saves none. The `/.revu/` exclusion of
    the untracked-files amendment already keeps it out of a worktree Review.

    What is new is derived, never persisted, as Anchor state is. The saved text
    goes through the same parser as the Source. Files are paired by path, following
    a rename, and their added and removed lines are aligned in order by Origin and
    text. Only a Hand-off replaces the saved diff. Reload and a move of the tip
    compare with the diff already saved, so any number of passes keep comparing
    with what was handed over. A missing or unreadable saved diff means there is
    nothing to compare with, and revu says so once.
    ~~~

- The saved-diff directory is `.revu/hand-offs/`.

Settled by the user in the revu /iris session (2026-12-17T16:37Z, "Aprove all five"), approving the glossary entries G1-G5 under "Glossary entries" on /home/jonasrodrigues/wikis/revu/mandates/2026-12-17-land-review-again-epic-report.md:

- Append this sentence (G2) to the **Hand-off** entry in `GLOSSARY.md`, as its own line after "Each Annotation copied is marked as sent and keeps the number it was given." and before the `_Avoid_` line. The text is approved verbatim:

    ~~~markdown
    The Review keeps the diff as it was then.
    ~~~

- Add this entry (G2) to `GLOSSARY.md`'s `## Language` list, directly after the **Hand-off** entry, since it is defined by it. The text is approved verbatim, without the indent:

    ~~~markdown
    **New since the Hand-off**:
    Said of a line, or of the hunk holding it, that the diff at the Hand-off did
    not have. Derived, never persisted.
    _Avoid_: Changed, fresh (an Anchor state)
    ~~~

The whole spec is the parent epic, dcr-01ma28gnxmzg.

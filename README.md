# revu

Review diffs and files in Emacs, with annotations agents can read.

revu opens a diff, or a single file, in a read-only buffer built on
`magit-section`. You annotate lines, ranges, hunks, files or the review as
a whole, and mark what you have read. Every annotation is written at once
to a JSON file under `.revu/` in the project, the **Sidecar**, so a coding
agent or a script can read the review while you are still writing it. An
agent answers a question by writing into that file; you reload and see the
reply inline. For tools that already speak [revdiff](https://github.com/umputun/revdiff)
markdown, revu exports the same review in that format.

![A worktree Review with a question, a change, a note and one hunk marked reviewed](docs/images/review.png)

## Status

Version 0.1.0. The author uses it daily, and the buffer, the commands and
the export are stable enough to build on. The Sidecar JSON schema may
still change before 1.0; the file carries a `schema` number, and a change
to it will be a documented one.

## Requirements

- Emacs 29.1 or later
- [magit-section](https://github.com/magit/magit) 4.3.6 or later
- [transient](https://github.com/magit/transient) 0.3.0 or later (Emacs 29
  and 30 bundle a newer one)
- git, on `PATH`

Evil and magit are optional. With evil loaded, revu binds its own keys for
evil's normal and motion states. With magit installed, the experimental
[magit bridge](#reviewing-from-magit) can route magit's diff commands into
a review.

## Installation

revu is not on ELPA or MELPA. Install it from this repository with any of
the following.

### use-package with `:vc` (Emacs 30)

```elisp
(use-package revu
  :vc (:url "https://github.com/jxonas/revu" :rev :newest)
  :commands (revu-diff-worktree revu-diff-since revu-diff-staged
             revu-diff-range revu-diff-commit revu-diff-buffer revu-file
             revu-open))
```

On Emacs 29, install once with `M-x package-vc-install RET
https://github.com/jxonas/revu RET` and drop the `:vc` line.

### straight.el

```elisp
(use-package revu
  :straight (revu :type git :host github :repo "jxonas/revu")
  :commands (revu-diff-worktree revu-diff-since revu-diff-staged
             revu-diff-range revu-diff-commit revu-diff-buffer revu-file
             revu-open))
```

### Elpaca

```elisp
(use-package revu
  :ensure (:host github :repo "jxonas/revu")
  :commands (revu-diff-worktree revu-diff-since revu-diff-staged
             revu-diff-range revu-diff-commit revu-diff-buffer revu-file
             revu-open))
```

### Doom Emacs

In `packages.el`:

```elisp
(package! revu :recipe (:host github :repo "jxonas/revu"))
```

In `config.el`:

```elisp
(use-package! revu
  :commands (revu-diff-worktree revu-diff-since revu-diff-staged
             revu-diff-range revu-diff-commit revu-diff-buffer revu-file
             revu-open))
```

Then `doom sync`. Doom's evil is picked up automatically; see
[Keys](#keys) for the evil column.

### Spacemacs

In `dotspacemacs-additional-packages`:

```elisp
(revu :location (recipe :fetcher github :repo "jxonas/revu"))
```

And in `dotspacemacs/user-config`:

```elisp
(use-package revu
  :commands (revu-diff-worktree revu-diff-since revu-diff-staged
             revu-diff-range revu-diff-commit revu-diff-buffer revu-file
             revu-open))
```

### Manual

Install `magit-section` and `transient` from NonGNU ELPA or MELPA, clone
this repository, and add it to `load-path`:

```elisp
(add-to-list 'load-path "/path/to/revu")
(require 'revu)
```

## Reviewing

Every command below opens a Review buffer named `*revu: <name>*`. The name
is derived from what is being reviewed, so running the same command again
resumes the same Review with its annotations and marks. A prefix argument
asks for a name instead. `revu-rename` gives a name to a Review that
turned out to be worth keeping.

| Command | Reviews |
| --- | --- |
| `revu-diff-worktree` | Everything the worktree carries that HEAD does not: staged, unstaged and untracked files. |
| `revu-diff-since` | The same, against a revision you name. "Everything since the tag." |
| `revu-diff-staged` | What is staged in the index. |
| `revu-diff-range` | What two revisions differ by. The first prompt also takes the range itself, `main..feature` or `main...feature`, and then skips the head prompt. |
| `revu-diff-commit` | One commit, against its first parent. |
| `revu-diff-buffer` | A unified diff already in a buffer: a patch from mail, a review page, another machine. |
| `revu-file` | One plain file, flat, with no diff about it. |
| `revu-open` | Any Review on disk, reopened over the Source it was taken over. |

`revu-diff-worktree`, `revu-diff-staged`, `revu-diff-range` and
`revu-diff-commit` also take a list of git pathspecs when called from
Lisp, to narrow a Review to part of the tree.

### Keys

The buffer inherits everything `magit-section` gives a tree buffer: `TAB`
folds, `n` and `p` walk sections, `M-n` and `M-p` walk siblings, `^` goes
up, `1` to `4` show levels, `q` buries the buffer. revu adds:

| Key | Evil | Command |
| --- | --- | --- |
| `a` | `a` | Annotate what point is on: a selection, a line, a file heading, or the header for the whole Review |
| `e` | `e` | Edit the Annotation at point |
| `k` | `x` | Delete the Annotation at point |
| `S` | `S` | Settle the Annotation at point, or unsettle it |
| `r` | `r` | Toggle the Reviewed mark on the hunk or file at point |
| `E` | `E` | Export the Review as revdiff markdown and hand the file to an agent |
| `W` | `W` | Copy the Annotations not yet handed over, numbered and quoted, for an agent's chat (the Hand-off) |
| `c` | `c` | Show only what changed since the Hand-off, or everything again |
| `g` | `gr` | Reload the Sidecar and the Source, re-anchoring every Annotation |
| `u` | `u` | Move a range Review to its new tip, keeping its Annotations and Reviewed marks |
| `RET` | `RET` | Visit the line the Annotation or Source line at point refers to |
| `?` | `?` | The palette: every command, including the ones with no key |

Under evil, `j`/`k` and the arrows move by visual line, `gj`/`gk` and
`C-j`/`C-k` walk sections, `gh` goes up, `[` and `]` walk siblings, and
`za`/`zo`/`zc`/`zr` fold. These are bound by revu itself, so the buffer
behaves the same on bare evil, evil-collection and Doom.

The palette, `?`, is the only way to reach five commands: `revu-force-write`,
which writes over whatever an agent left in the Sidecar, `revu-export-kill`,
the revdiff copy only revdiff's own tools want, and the three render
filters: hide what is reviewed, show only what is annotated, and hide what
is ignored. It also
lists `revu-annotate-line`, `-range`, `-hunk`, `-file` and `-review` for
targeting something other than what point is on, and starts a new Review
of any kind.

### Annotations

An Annotation has a **Kind**: a `question` to be answered, a `change` to
be made, or a `note` with no action expected. It is attached to a line, a
range of lines, a whole file, or the Review as a whole. Each line
Annotation records an **Anchor**, the line's text and three lines of
context on either side, and every render re-locates it against the file
as it is now. An Annotation is shown as `fresh` when its line is where it
was, `moved` when it was found elsewhere, and `orphaned` when it was not
found at all.

`S` settles the Annotation at point once it needs nothing more, such as
when the agent has dealt with it. A settled Annotation is drawn folded
and dimmed; `TAB` opens it to read it. It is left out of every copy and
Export, and the header counts it. `S` again unsettles it. Only you
settle: revu never does it for you, and an agent's Reply does not.

### The header

The top of a review buffer names the Review and its Source, and says how
big the change is and how far along you are:

```
Review:    worktree-vs-main
Source:    worktree vs 264c352 Scope the rule
Files:     15 changed (12 modified · 2 added · 1 renamed)
Lines:     +1204 −312
Annotations: 0
Reviewed:  24/310 hunks, 7 stale
Ignored:   23 paths hidden (+9120 −40)
```

`Files` and `Lines` are counted from the diff itself, so a pasted patch
has them too, and a binary file or a pure rename is a changed file with
no lines. A plain-file Review has neither. Hiding reviewed hunks or
showing only annotated ones changes none of these figures.

A range Review stays on the commits it recorded, through `revu-reload`
and through reopening. When you typed its head as a name, such as
`main..feature`, the header adds a `Head` line under `Source` once
that name points somewhere else: `feature is 2 commits ahead`, or
`feature was rewritten` after an amend or a rebase. It is looked up when
the Review is opened and when it is reloaded. A head typed as a commit
id, a branch that no longer exists, and a Review saved by an older revu
get no `Head` line.

`u` moves the Review to the new tip, and nothing else does. A head typed
as a name goes where the name points now. A head typed as a commit id,
and a Review saved by an older revu, ask for the tip and offer `HEAD`,
which is recorded as the commit it names. A prefix argument asks on any
range. The base never moves. Annotations are re-located against the new
tip, and Reviewed marks hold on every hunk that did not change. A Review
still called by the name derived from what was typed is renamed after
its new ends, so `a..b` becomes `a..c` and `main..feature` stays as it
is; a name you chose is kept, and so is the name of a Review saved by an
older revu. `u` changes nothing, and says why, on a Review that is not a
range, when the tip has not moved, when the new tip differs from the
base by nothing, when another Review or buffer already has the new name,
and when an agent changed the Sidecar since revu read it.

### Reviewed marks

`r` marks the hunk at point as read, collapses it and moves on to the
next. On a file heading it marks every hunk of the file. A mark is tied
to a digest of the content it was taken over, so a hunk that changes
after you marked it comes back unmarked. Marks are for you and are never
exported.

### Ignored paths

A repository can list the paths not worth reading in `.review/ignore`, in
gitignore syntax. It is the ignore list legu keeps. A Review of a diff
hides the files it matches: lockfiles, generated code, vendored trees. The
header says how many paths are hidden, how many lines they add and remove,
and how many of them carry Annotations. `i` in the palette shows them
again.

While Ignored paths are hidden, the header's size and progress figures
leave them out: `Files`, `Lines` and `Reviewed` count only the paths
worth reading. Shown again, they count like any other path.

Hiding is a view, not a Narrowing. The Sidecar and the Review name are
unchanged, and an Export still carries the Annotations on a hidden path.
git does the matching against the worktree's `.review/ignore`, in a range
Review too. A renamed or added file is matched by its new path, a deleted
one by its old path, and an untracked file is matched as well. A plain-file
Review is never hidden. Set `revu-hide-ignored` to nil to open every Review
showing its Ignored paths.

## The Sidecar and agents

Each Review is one JSON file, `.revu/reviews/<name>.json`, at the root of
the project. Every add, edit or delete writes the whole file atomically.
It is the review state itself, not a cache of it, and it is what an agent
reads:

```json
{"schema":1,"name":"worktree",
 "source":{"kind":"worktree","base":"0ab0931293208e85b2f40b9b75982a3c1c3526f5"},
 "annotations":[
  {"id":"01M25WB0WT8BGPTEPY5BX6QQ0R","kind":"question",
   "target":{"kind":"line","path":"alpha.txt","line":3,"origin":"added"},
   "anchor":{"line":"alpha two and a half",
             "before":["alpha one","alpha two"],
             "after":["alpha three","alpha four","alpha five"],
             "digest":"f14e06a4…"},
   "body":"Is this line meant to be here, or is it a leftover from the rebase?",
   "created":"2026-09-10T14:42:52Z","updated":"2026-09-10T14:42:52Z"},
  {"id":"01M25WB0X6QP6PJEF0ZA261N8G","kind":"note",
   "target":{"kind":"file","path":"src/parser.py"},
   "body":"New module. Nothing imports it yet.",
   "created":"2026-09-10T14:42:52Z","updated":"2026-09-10T14:42:52Z"}],
 "reviewed":[{"path":"beta.txt","digest":"81bf7045…","span":[1,4],
              "created":"2026-09-10T14:42:52Z"}]}
```

`revu-sidecar-path` (`p` in the palette) puts the file's path on the kill
ring together with the contract an agent writes under:

> Answer a question by setting that Annotation's reply string. Append your
> own Annotations with fresh ULIDs. Delete nothing and reorder nothing.
> An Annotation with settled needs nothing more: leave it alone, and do
> not set or clear settled.
> Keep the JSON valid, and preserve every field you do not understand.

When the agent is done, `g` reloads. Replies appear under their questions
and the agent's own Annotations are re-anchored like yours. revu remembers
what the file looked like when it last read it and refuses to write over a
file that changed underneath it, so nothing an agent wrote is lost to a
keystroke; reload first, or use `revu-force-write` from the palette when
what it wrote is garbage.

Add `.revu/` to the project's `.gitignore`. It is personal working state,
and revu never edits `.gitignore` for you.

## Handing Annotations to an agent's chat

`W` copies the Annotations you have not handed over yet, in a form made
for pasting into an agent's chat. That copy is the Hand-off:

```markdown
Review of main..feature at ec4ec1f

1. [change] the whole Review
   Split this into two commits.

2. [question] a.txt:20
   > line 20 v1
   Why not a constant?
```

The first line names the Source and the commit you read. Each item has a
number, its Kind and the lines it is about, quoted, so the agent can
answer "2: done" and find the line after the numbers shift. Annotations
on the Review as a whole come first. A removed line gives its old line
number, a file Annotation has no quote, a range longer than ten lines is
shortened in the middle, and an orphaned Annotation quotes the text it
was made on and says it was not found.

Each Annotation keeps its number for good: the buffer shows it beside the
Kind, and a deleted number is never given again. The next `W` copies only
what you added since, and an Annotation whose body you edited, under the
number it already has. `C-u W` copies every Annotation not settled: a
settled Annotation is never copied, with or without the prefix. With
nothing to copy, `W` says so and leaves the kill ring and the Sidecar
alone. The header counts the Annotations not yet handed over.

`W` writes the Sidecar, so the write guard holds: when an agent changed
the file since revu read it, `W` refuses, and your last kill stays where it
was.

### What is new since the Hand-off

`W` also keeps the diff you were looking at, in
`.revu/hand-offs/<name>.diff`, beside the Sidecar and never in it. From
then on the Review compares the diff on screen with that one, in worktree,
staged and range Reviews alike, whether or not you took Reviewed marks:

- A line the diff at the Hand-off did not have is marked with a bar in
  front of it. The bar is not part of the line: annotating, visiting and
  copying it work as on any other line.
- A hunk heading says `new` when none of its lines were there, and
  `changed` when some were and some were not, or when lines it had are
  gone. A hunk that only moved in the file says nothing.
- The header gains a `Hand-off` line counting the changed, new and gone
  hunks, such as `3 hunks: 1 changed · 1 new · 1 gone`, or `no hunk
  changed`. Gone hunks are counted and not drawn.

Lines are compared by their text and whether they were added or removed,
not by their numbers, and a renamed file is compared with the file it was
before. `revu-reload` and `u` keep comparing with the same Hand-off, so
you can refresh as often as you like; only the next `W` starts the
comparison again. Before the first Hand-off none of this is shown. A
pasted diff and a plain file keep no diff and are not compared. When the
kept diff is missing or cannot be read, revu says so once and opens the
Review without the comparison. `revu-rename` moves the kept diff with
the Review, and `revu-discard` deletes it.

`c` hides every hunk that is unchanged since the Hand-off, and `c` again
shows them. A hunk that holds an Annotation not yet settled stays, and so
do the Annotations on a file and the orphaned ones that are not settled.
A file with nothing left to show is hidden whole; a file with no hunks,
such as a binary file or a pure rename, stays when the diff at the
Hand-off did not have it the same. Like the other filters, `c` belongs to
the buffer, is never saved, changes no figure in the header and combines
with them: a hunk shows only when every filter keeps it. Before the first
Hand-off `c` says there is nothing to compare with, and when nothing
changed since the Hand-off, `c` says so.

### The second pass

A Review lasts for the whole exchange with an agent, not for one pass:

1. Annotate the diff, then press `W` and paste the copy into the agent's
   chat. That is the Hand-off.
2. The agent answers in its chat and changes the code. When it commits on
   the branch of a range Review whose head you typed as a name, `g`
   reloads the Review and the header's `Head` line says the branch moved;
   press `u` to move the Review to the new tip. In a worktree or staged
   Review, `g` reloads what changed.
3. Read what is new: the marked lines, the `new` and `changed` hunks, and
   the `Hand-off` line of the header.
4. Check the Annotations the agent touched first. An Annotation you
   handed over and have not settled is **touched** when its lines have
   changed since the Hand-off: its text is no longer on its line, a line
   in its range is new, or it can no longer be found. Its heading says
   `touched`, beside its `fresh`, `moved` or `orphaned` state, and the
   header counts it. An Annotation whose line is the same is not touched,
   even when the line moved. Annotations on a file or on the whole Review,
   ones you have not handed over, and settled ones are never touched.
5. Settle with `S` each Annotation the agent dealt with. Touched does not
   mean settled: revu never settles anything itself.
6. Annotate what is still wrong and press `W` again. It copies only what
   you added or edited since the last Hand-off, and keeps the new diff to
   compare the next pass with.

## Exporting as revdiff markdown

`E` writes `.revu/exports/<name>.md` in the format
[revdiff](https://github.com/umputun/revdiff) writes and its agent plugins
read, and puts the path and its contract on the kill ring. `w` in the
palette puts the markdown itself on the kill ring, for revdiff's own
tools. The Review above exports as:

```markdown
## alpha.txt:3 (+)
?? Is this line meant to be here, or is it a leftover from the rebase?

## alpha.txt:8 (+)
Drop the suffix. The file name already says which tree this is.

## src/parser.py (file-level)
New module. Nothing imports it yet.
```

The format is poorer than the Sidecar: paths and lines are written as they
are today, an Annotation on the Review as a whole has no place in it and is
left out with a message saying so, and Reviewed marks never appear. A
settled Annotation is left out too, without a message: you settled it
because it needs nothing more.

## Reviewing from magit

`revu-magit-mode` is experimental and off by default. Turning it on loads
magit, adds a "Review in revu" switch to the `magit-diff` transient, and
advises the functions magit's diff commands go through. With the switch
on, `d d`, `d r`, `d s`, `d u`, `d w` and `d c` open a Review over what
magit was about to show. Turning the mode off takes everything back out.
It needs magit 4.4 or later.

```elisp
(revu-magit-mode 1)
```

## Customization

| Variable | Default | Meaning |
| --- | --- | --- |
| `revu-line-numbers` | `nil` | Draw each source line's number in front of it. |
| `revu-anchor-search-radius` | `500` | How many lines from its recorded position revu looks for an Annotation whose file changed. |

revu inherits your `magit-section` settings. Put any override you want
only in Reviews on `revu-mode-hook`; for example, to turn off the
current-section highlight there:

```elisp
(add-hook 'revu-mode-hook
          (lambda () (setq-local magit-section-highlight-current nil)))
```

## Design

The decisions behind the package are written down as architecture
decision records in [`docs/adr/`](docs/adr/), and the vocabulary used in
the code and in this README is in [`GLOSSARY.md`](GLOSSARY.md). Start with
[ADR-0002](docs/adr/0002-sidecar-file-is-the-review-state.md), the Sidecar
as the review state, and
[ADR-0003](docs/adr/0003-annotation-record-and-anchor-model.md), the
Annotation and Anchor model.

## Development

The project builds with [Eldev](https://github.com/emacs-eldev/eldev).
Three checks must be clean before a change lands:

```
eldev test -B
eldev lint
eldev compile
```

See [`CONTRIBUTING.md`](CONTRIBUTING.md). Bugs and requests go to
[GitHub Issues](https://github.com/jxonas/revu/issues).

## License

GPL-3.0-or-later. See [`COPYING`](COPYING).

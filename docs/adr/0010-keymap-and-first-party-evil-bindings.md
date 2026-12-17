---
status: accepted
---

# One canonical keymap plus first-party evil bindings, transient as the palette

`revu-mode` derives from `magit-section-mode`, and modern evil setups (vanilla evil, Doom, evil-collection) put such buffers in **normal state** — a new mode is on no exception list, so every useful single letter (`SPC f F n j k g v m r e x a`) is shadowed by evil motions. Waiting on an evil-collection PR would leave evil users with a dead keymap we don't control. Emacs ergonomics win over revdiff key parity: revdiff compatibility is the export format (ADR-0006), not the keystrokes.

Decisions:

- **One canonical `revu-mode-map`** designed for the special buffer, on top of magit-section's native bindings (`TAB`/`S-TAB` folds, `n`/`p` sections, `M-n`/`M-p` siblings, `^` up, `1`–`4` levels) and special-mode's `q`/`SPC`-scroll: `a` add Annotation (region → range Target), `e` edit, `k` delete, `r` toggle Reviewed mark, `E` Export, `g` reload from Sidecar, `RET` visit Target, `?` dispatch.
- **First-party evil bindings, pr-review's pattern**: a `(when (fboundp 'evil-define-key*) …)` block binding `'(normal motion)` — no evil dependency, no `evil-set-initial-state` (buffers stay in normal state). Same mnemonics where the letter isn't a load-bearing motion: `a`/`e`/`r`/`E`/`RET`/`?`/`q` as canonical; motions stay motions, so `x` deletes (not `k`), `gr` reloads (not `g`), `C-j`/`C-k` + `gj`/`gk` move by section, `gh` up, `[`/`]` siblings, `za`/`zo`/`zc`/`zr` fold — all matching evil-collection-magit-section conventions but bound by us, so behavior is identical on vanilla evil, Doom, and bare evil-collection. Cost accepted: ~30 lines kept in sync with the canonical map.
- **`revu-dispatch` transient on `?`** is the complete command palette (discoverability, magit-style) and the *only* home of force-write (ADR-0007's escape hatch — deliberately friction-ful) and the annotated-only / hide-reviewed render-filter toggles (ADR-0009's auto-advance reduces the need for direct keys; promote later only if it chafes). Transient is an accepted dependency.
- **`RET` visits the Target** — resolved current path at the Anchor's re-located line — in v0 scope, minimally: removed-line and orphaned Targets message and stay put. For a range or a staged Review, the line is re-located in the file on disk (ADR-0003's amendments "a range is located in its head" and "a staged Review is located in the index").
- **All revu interaction happens in the dedicated read-only revu buffer**; plain-file review never installs a minor mode on the user's editable file buffer. This keeps single-key bindings safe everywhere and constrains the Plain-file review UX ticket.

## Considered options

- Emacs-state special buffer, evil via a future evil-collection module (classic magit posture): least code, but degrades badly — evil users get a shadowed, mostly dead keymap until an upstream PR we don't control lands. The maintainer is a Doom evil user; this fails dogfooding.
- Evil-tolerant single keymap (avoid contested letters): no such keymap exists — the survey showed every useful letter is contested in normal/motion state; the result contorts the vanilla experience and still breaks under evil.

## Amendment: `W` is the second Export sink, and force-write moves to `!`

The kill-ring Export (ADR-0006's amendment) needs a key, and `W` beside `E`
is the pair a reviewer reads as one thing with two sinks. `W` is evil's
WORD motion, which the rule above would keep: `E` is already the same
exception, taken for the same reason — a read-only render nobody edits is
not walked a WORD at a time, and the Export keys are worth more there than
the motions they cover. So the exception is named rather than left to be
inferred from `E`: the two Export sinks keep `E` and `W` in both maps.

That takes `W` off force-write, which moves to `!` in the palette. Which
letter it sits on was never the decision — the decision was that force-write
lives in the palette and nowhere else, and it still does.

## Amendment: a render drops the selection over the buffer it destroys

Binding revu's commands for evil is not the whole of living with evil. A
visual selection is a region *plus* the two hooks evil hangs on the command
loop: `evil-visual-pre-command` widens the region to the selection, and
`evil-visual-post-command` narrows it back once the command is over — and,
narrowing it back, it puts point where the markers it kept the selection in
say the reviewer was.

Those markers do not survive a render. `revu-render-diff` erases the buffer
and builds it anew, `erase-buffer` does not detach a marker (the same fact
the render binds `magit-section-inhibit-markers` over, for cost), and so
every marker evil left behind collapses to position one. A reviewer who
marked a run of sections reviewed from a `V` selection was put back on the
header at the top of the buffer, after the command's own advance had
already left them on the section after the run. `revu-annotate` renders
the same way and had the same fault.

So: **a render drops the selection before it erases the buffer**
(`revu-render--drop-selection`). The rule is true without evil in it — the
text a selection was over is gone, so the selection says nothing about what
replaces it — and it is stated once, in the render, rather than in each
command that renders. `deactivate-mark` covers vanilla Emacs;
`evil-exit-visual-state` is called behind an `fboundp` guard, which keeps
the posture above: revu depends on evil in no way. It runs before the
render reads where the reviewer is, so the position that comes back is
their own and not the end evil expanded the region to.

evil becomes a **test dependency** for this, alongside magit's build-only
one: the fault is the interaction itself, and no test with evil absent can
reach it. It is required by `revu-evil-test.el` and by nothing else, so the
package still loads with evil absent and `revu-mode-map` is still built the
way a vanilla Emacs builds it.

## Amendment: hiding Ignored paths is a third palette-only filter

Hiding the Ignored paths `.review/ignore` names is a render filter like
the other two, and it is asked for about as seldom: it is on by default,
and turned off to look at a lockfile, not to review with. So it lives in
the palette on `i` and has no key in either map, for the reason the other
two have none.

## Amendment: `u` moves a range to its new tip

Moving the tip (ADR-0005's amendment) is how every second pass starts, so it
has a key and not only a place in the palette. `u` is bound in the canonical
map, in normal and motion states, and in the palette. In evil, `u` is undo,
which a read-only render has nothing for, and it is no motion, so the rule
above lets the letter stand in both maps.

## Amendment: `W` is the chat Export, and the revdiff copy moves to `w` in the palette

`W` now copies for an agent's chat (ADR-0006's amendment). It is the key a
reviewer presses on every pass, while the revdiff copy is wanted only by
revdiff's own tools. So `W` runs the chat Export in both maps and the palette,
and `revu-export-kill` keeps a place in the palette alone, on `w`. The
exception the `W` amendment above names still holds, for the same reason:
`E` and `W` are the Export keys, and both keep their letters over evil's
WORD motions.

## Amendment: `S` settles an Annotation

Settling (ADR-0007's amendment) happens on every pass, once for each Annotation
an agent dealt with, so it has a key: `S`, in the canonical map, in normal and
motion states, and in the palette. In evil, `S` substitutes a line, which a
read-only render has nothing for, and it is no motion.

## Amendment: `c` filters to what changed since the Hand-off, and has a key

The three filters above live in the palette alone because they are seldom
wanted. Showing only what changed since the Hand-off is wanted on every second
pass, which is the pass it exists for, so it is the first filter with a key:
`c`, in the canonical map, in normal and motion states, and in the palette.
Otherwise it is a filter like the others: buffer-local, never persisted, and
it changes no figure in the header. It combines with them, so a hunk shows
only when every filter keeps it, and it keeps a hunk that holds an unsettled
Annotation. In evil, `c` is the change operator, which a read-only render has
no use for, and it is no motion.

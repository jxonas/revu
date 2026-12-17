---
id: dcr-01ma28gnxmzg
title: Review again after the agent moves the tip
status: closed
type: epic
priority: 1
mode: afk
created: '2026-12-17T15:04:17.588277757Z'
updated: '2026-12-17T19:03:49.960310455Z'
closed: '2026-12-17T18:43:09.437106872Z'
links:
- dcr-01ma2dwswkgz
- dcr-01ma2k44kmgj
- dcr-01ma2k44v5k7
- dcr-01ma2k452r1b
- dcr-01ma2p789vdg
- dcr-01ma2p78q75m
- dcr-01ma2p792vtd
- dcr-01ma2p79efy2
---

## Description

### Problem Statement

I review a range after a coding agent has finished with it. I write Annotations, copy them, paste them into the agent's chat and read its answers there. The agent then moves the tip of the range, and I review again. revu serves the first pass well and the second pass badly:

- **The Review does not follow the tip.** A Review of main..feature stays on the commit it recorded, through reload and through reopening. Reopening says so only in the echo area. Opening a new pair of commits starts a second, empty Review without my Annotations or Reviewed marks.
- **I cannot see what is new.** When new content does come in, as it does in a worktree Review against a base, every updated hunk is shown whole. I have to find by eye the lines that changed since the pass I already did.
- **Copying repeats itself.** Every copy carries every Annotation, including those the agent has dealt with. It drops Annotations on the Review as a whole, and does not tell a change from a note.
- **Nothing is ever finished.** The answers are in the chat, so the Review never learns that an Annotation is dealt with, and they pile up.
- **A range I have not checked out is wrong.** Annotations in a range Review are located in the files on disk, not in the range's head. With another branch checked out, an Annotation on line 40 was drawn under the file heading as moved and exported as line 43. RET goes to the wrong line for the same reason.

### Solution

A Review lasts for the whole exchange with the agent, not for one pass.

- A range Review reads its content from its own head, so it is right whatever is checked out.
- The header says when the tip has moved. One key, u, moves the Review to the new tip and keeps its Annotations and Reviewed marks.
- W copies the Annotations not yet handed over, numbered and quoted for a chat, and remembers the diff I was looking at. That moment is the **Hand-off**.
- After it, lines that were not there at the Hand-off are marked, the header counts what changed, and c hides every hunk that did not change.
- S settles an Annotation, which folds it and keeps it out of every later copy.

### User Stories

**A range is read from its head**

1. As a reviewer, I want Annotations in a range Review located in the range's head, so that they stay on their lines whatever branch is checked out.
2. As a reviewer, I want the line numbers I copy to be those of the range's head, so that the agent is sent to the right line.
3. As a reviewer, I want a file that exists in the range's head but not on disk to keep its Annotations, so that they are not orphaned by a checkout.
4. As a reviewer, I want RET on a range line to take me to that line in the file on disk, re-located if it has moved, so that I can edit it.
5. As a reviewer, I want RET to say so when the line is not in the file on disk, so that I am never put on a wrong line.

**Moving the tip**

6. As a reviewer, I want the header to say that feature has moved and by how many commits, so that I know there is something new to read.
7. As a reviewer, I want the header to say when the tip was rewritten, not advanced, so that an amend or a rebase is no surprise.
8. As a reviewer, I want one key to move the Review to the new tip, so that I do not start a new Review for each pass.
9. As a reviewer, I want my Annotations re-located against the new tip, so that I can check each against what the agent did.
10. As a reviewer, I want Reviewed marks to hold on hunks that did not change, so that I do not read them again.
11. As a reviewer, I want reload and reopen never to move the tip, so that the ground does not shift while I read.
12. As a reviewer of a range given as two fixed commits, I want the same key to ask for the new tip, offering HEAD, so that fixed ranges are not a dead end.
13. As a reviewer, I want to give another tip even when the recorded name has moved, so that I can follow work that changed branch.
14. As a reviewer, I want a fixed range's Review renamed to its new ends when I move it, so that its name does not lie.
15. As a reviewer, I want a name I chose to survive a move, so that I can find the Review again.
16. As a reviewer, I want a move refused when another Review already has the new name, so that neither is overwritten.
17. As a reviewer, I want to be told when the tip has not moved, so that I know the key did nothing.
18. As a reviewer, I want a move refused when the new tip differs from the base by nothing, so that I am not left in an empty Review.
19. As a reviewer whose Review was saved by an older revu, I want to move it too, so that I need not discard it.

**Copying for a chat**

20. As a reviewer, I want W to copy only what I have not handed over, so that the agent is not asked twice.
21. As a reviewer, I want an Annotation I edited after copying it to be copied again, so that the correction reaches the agent.
22. As a reviewer, I want a prefix argument to copy every unsettled Annotation, so that I can brief a fresh agent.
23. As a reviewer, I want each Annotation to carry a number, so that the agent can answer "2: done".
24. As a reviewer, I want that number shown in the buffer and never changed or reused, so that I can match an answer from an old chat.
25. As a reviewer, I want each item to say its Kind, so that the agent knows a change from a question and from a note.
26. As a reviewer, I want each item to quote the lines it is about, so that it can be found once line numbers shift.
27. As a reviewer, I want Annotations on the whole Review included, so that my general remarks are not lost.
28. As a reviewer, I want the copy to open with the range and the commit I read, so that the agent knows what the numbers refer to.
29. As a reviewer, I want an orphaned Annotation copied with the text it was made on, and said to be no longer found, so that the agent still knows what I meant.
30. As a reviewer, I want to be told when there is nothing new to copy, and my kill ring left alone, so that I do not paste something stale.
31. As a reviewer, I want the header to count what I have not handed over, so that I do not forget to copy.
32. As a user of revdiff's plugins, I want E and its format to stay as they are, so that those tools keep working.

**What is new since the Hand-off**

33. As a reviewer, I want lines that were not in the diff at the Hand-off marked, so that I can see the agent's edit inside a hunk I had read.
34. As a reviewer, I want each hunk's heading to say whether it is new or changed, so that I can see it while the hunk is folded.
35. As a reviewer, I want the header to count changed, new and gone hunks, so that I know the size of the second pass.
36. As a reviewer, I want a key that hides every unchanged hunk, so that I read only the second pass.
37. As a reviewer, I want this in worktree, staged and range Reviews alike, so that it works whether I gave one end or two.
38. As a reviewer, I want it whether or not I took Reviewed marks, so that it costs me nothing to keep.
39. As a reviewer, I want refreshing or moving the tip several times to keep comparing with the Hand-off, so that I do not lose the comparison by pressing a key.
40. As a reviewer, I want a hunk that only shifted in the file to count as unchanged, so that line numbers are not noise.
41. As a reviewer, I want to see nothing of this before the first Hand-off, so that a first pass looks as it does today.
42. As a reviewer, I want the comparison to survive an Emacs restart, so that the agent can take its time.

**Settling**

43. As a reviewer, I want one key to settle an Annotation and the same key to unsettle it, so that I can close what the agent dealt with and undo a slip.
44. As a reviewer, I want a settled Annotation folded and dimmed, so that what is left stands out.
45. As a reviewer, I want settled Annotations left out of every copy and Export, so that no agent acts on them again.
46. As a reviewer, I want handed-over Annotations whose lines have since changed flagged as touched, so that I know which to check first.
47. As a reviewer, I want revu never to settle anything itself, so that a touched line is not taken for a correct one.
48. As a reviewer, I want the header to count settled Annotations, so that I can see how much is left.

**Files and agents**

49. As a reviewer, I want rename and discard to take the Hand-off's file with them, so that nothing is left behind.
50. As an agent reading the Sidecar, I want the new fields to be optional and the schema number unchanged, so that nothing I rely on breaks.

### Implementation Decisions

**New terms, to be added to the glossary**

- **Hand-off**: the moment the reviewer copies Annotations for an agent. The Review keeps the diff as it was then.
- **New since the Hand-off**: said of a line, or of the hunk holding it, that the diff at the Hand-off did not have. Derived, never persisted.
- **Settled**: the reviewer's persisted assertion that an Annotation needs nothing more.
- **Touched**: a handed-over, unsettled Annotation whose lines have changed since the Hand-off. Derived, never persisted.

**1. A range is located in its head.** For a range Source, the current content of a path is its blob at the recorded head, and Path resolution compares base with head. Worktree and plain-file Sources still use the disk, and staged and patch Sources are unchanged. Every consumer of a Placement gets this without knowing about it. Visiting is the exception, because it opens the file on disk: it re-locates the line from the head blob into that file with the existing Anchor search, following a rename, and stays put with a message when it finds nothing.

**2. The Source records what was typed.** A range Source gains an optional record of its base and head as the reviewer wrote them. It identifies nothing: comparing a recorded Source with a caller's must ignore it, or every older Sidecar would look parted. A head is **followed** when what was typed is a name, and **fixed** when it is a commit id, abbreviated or whole.

**3. Moving the tip is a command, and only that command moves it.** It applies to range Sources and refuses any other kind with a message.

- A followed head that has moved goes to where its name points now, without a prompt. A prefix argument asks for another tip.
- A fixed head, or an older Sidecar with no typed record, asks for the tip and offers HEAD.
- The base never moves.
- The new diff is taken before anything is written, so a refusal leaves the Review as it was.
- If the Review is still called by the name derived from what was typed, it takes the name derived from the new ends. A followed head therefore keeps its name. Any other name is kept, as is the name of a Review with no typed record.
- Moving the tip is not a Hand-off.

**4. The header's notice** resolves the typed head and says how many commits ahead it is, or that it was rewritten when the recorded head is not its ancestor. It is looked up on open, on reload and on a move, and remembered between renders.

**5. W becomes a chat Export of its own.** It is a new exporter, not a variant of the revdiff one. The revdiff kill-ring command stays and moves to the palette only, on w. The shape is:

~~~markdown
Review of main..feature at ec4ec1f

1. [change] the whole Review
   Split this into two commits.

2. [question] a.txt:20
   > line 20 v1
   Why not a constant?
~~~

- Items run Review-wide first, then by path and line. Two Annotations on one line stay two items.
- A removed line says so and gives its old line number. A file Annotation has no quote. A range quotes its lines, shortened in the middle when it is longer than ten.
- A multi-line body is indented under its item, so that it cannot be read as the next one.
- The first line names the Source in the header's terms for other Source kinds.

**6. The Hand-off persists in two places.**

- In the Sidecar, each Annotation may carry its number, when it was sent and when it was settled. The Review may carry when the last Hand-off was and the next number to give. Numbers are given at the first copy, in copy order, and the counter never goes back, so a deleted number is not reused. Editing a body clears the sent field.
- Beside the Sidecar, in a directory of its own under .revu, one file per Review holds the unified diff text as it was shown. Each Hand-off overwrites it. It stays out of the Sidecar because agents read that file and a diff can be large.

Every new field is optional, so the schema stays at 1. A field of the wrong type is refused like any other.

**7. Order of a Hand-off.** The write guard is checked first. Then the diff file is written, then the Sidecar, then the buffer is rendered, and the kill ring last. A refusal at any step leaves the kill ring alone. With nothing to copy there is no Hand-off and the saved diff stands. A patch or plain-file Review copies the same way but saves no diff.

**8. What is new is derived by comparing two parsed diffs.** The saved text goes through the existing parser.

- Files are paired by path, following a rename through the old path.
- Within a file, the added and removed lines of the two diffs are aligned in order by Origin and text. Context lines and line numbers take no part.
- A line with no partner is new.
- A hunk is **new** when none of its changed lines has a partner. It is **changed** when some do and some do not, or when an old hunk it shares a partner with has lost lines. Otherwise it is **unchanged**.
- An old hunk none of whose lines has a partner is **gone**. Gone hunks are counted in the header and not drawn.

The comparison is made when the Source or the saved diff changes and kept between renders. A file whose diff is the same on both sides skips the alignment. A missing or unreadable saved diff means no Hand-off to compare with, and is said once.

**9. Drawing.** A new line is marked in a way that does not rest on colour alone and does not change the line's text or its Target. The heading carries the hunk's state beside the Reviewed glyph. The two are independent: one compares with the Hand-off, the other with a Reviewed mark. The c filter is a view like the other filters. It changes no header figure and keeps a hunk that holds an Annotation not yet settled.

**10. Settling and touched.** S toggles the settled field on the Annotation at point. A settled Annotation is drawn folded and dimmed. An Annotation is touched when it is sent, unsettled, and either the text it was anchored on is no longer at its Placement or a line in its range is new since the Hand-off. The revdiff Export leaves settled Annotations out too.

**11. Keys.** u moves the tip, c filters to what changed, S settles and W copies, the same in the canonical map, in evil's normal and motion states, and in the palette.

**12. ADRs this changes.** Each needs an amendment in the slice that changes it.

- ADR-0003 and ADR-0004 locate an Annotation in the worktree for every git Source, and ADR-0004 does so deliberately for ranges. This reverses that for ranges: a range can now follow its tip, so its head is the present being asked about, and the disk may belong to another branch.
- ADR-0005 says the record decides and a Review does not move under its Annotations. That stands. An explicit command now changes the record.
- ADR-0006 gives one rendering two sinks. W leaves that pair for an exporter of its own, which the ADR already allows for. Its "today" for a range becomes the head.
- ADR-0007 chose no resolved flag, because a Reply was the answered signal. Replies given in a chat never reach the Sidecar, so the reviewer needs a signal of their own. A Reply still means answered, and does not settle.
- ADR-0010 fixes the keymap, and gains u, c and S.

**13. Suggested order of slices:** the range located in its head, the tip move, the chat Export with numbers and the sent field, what is new since the Hand-off, then settling and touched.

### Testing Decisions

A good test here does what the reviewer does. It builds a repository, opens a Review through an entry command, runs commands, and looks at what the reviewer or the agent would see: the buffer text and its properties, the kill ring, the Sidecar's JSON and the files under .revu. It does not call private helpers or assert how a result was reached.

- **One seam:** the fixture repository and the public commands over it. It exists and every reload, header and Export test already uses it. No new seam is needed.
- **The whole exchange gets one test:** annotate, copy, commit on the branch, move the tip, see what is new, settle, copy again and find only the new Annotation.
- **Ranges** are tested with another branch checked out, with a file absent from disk, and with lines shifted above the Target, for drawing, copying and visiting.
- **Moving the tip** is tested for a followed head, a fixed head, an amend, a tip that has not moved, an empty result, a taken name and a Sidecar with no typed record.
- **The comparison** is tested through the buffer: a line edited inside a read hunk, a hunk that only shifted, a new one, a gone one, two hunks merged into one, repeated identical lines, a renamed file and an untracked file in a worktree Review.
- **The write guard** is tested on each new command: with the Sidecar changed on disk, the command refuses and the Sidecar, the saved diff and the kill ring are as they were.
- **Compatibility** is tested with a Sidecar that has none of the new fields, and with unknown fields surviving a Hand-off.
- **Cost** is tested by extending the existing render cost test to a Review with a Hand-off, through the real render.
- **Prior art:** the reload, header, Export, keymap, evil and render cost test files. The keymap and palette tests list every binding and must be extended.

eldev test -B, eldev lint and eldev compile must be clean for every slice. README and CHANGELOG change with the slice that changes behaviour.

### Out of Scope

- Sending to an agent directly, watching the Sidecar for changes, or an agent opening a Review. Copy and paste stays.
- Reading the agent's chat answers back into the Review.
- Moving the base, including re-taking a merge-base after a rebase onto a newer main.
- A history of Hand-offs. Only the last is kept.
- Drawing gone hunks.
- Comparison with the Hand-off for patch and plain-file Reviews.
- Carrying Reviewed marks from one Review to another.
- Syntax highlighting, word-level changes and more context lines.
- The legu tickets.

### Further Notes

- The stale tip, the misplaced Annotation and the RET fault were reproduced in a scratch repository on 2026-12-17, at 010c9f5.
- A rebase onto a newer main leaves the recorded base an ancestor of the new tip, so the diff then shows main's own changes as well. The notice that the tip was rewritten is the only warning in this spec. If it happens often, moving the base deserves a ticket.
- This epic is the spec. It is to be cut into child tickets before anyone starts on it.

## Notes

**2026-12-17T18:43:09.437106872Z**

All eight slices landed: a range is located in its head (9921d60), the header says when its tip moved (595cff1), u moves the tip (4991aa2), W copies only new Annotations for a chat (761f9b2), what is new since the Hand-off is marked (893e7f9), S settles (11cb560), touched Annotations are flagged (a3f8c9f) and c filters to what changed (c57d243). eldev test -B 459/459, lint and compile clean at c57d243.

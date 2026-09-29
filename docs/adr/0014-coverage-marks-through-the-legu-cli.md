# Coverage marks go through the legu CLI, gated on content, and imply a Reviewed mark

A reviewer who keeps legu's review coverage in the repository wants to say
"I have read this" from the Review they are reading in. revu already has a
Reviewed mark, so the obvious design is to make `r` write to legu as well,
or to replace revu's marks with legu's where a store exists. We keep them
apart. A Reviewed mark says "I read this hunk of this diff", belongs to one
Review and costs nothing to take while skimming. A Coverage mark says "I read
these lines of this file as they stand", belongs to the repository, is
committed and may be signed. Mirroring every `r` into legu would put that
heavier claim in the store as a side effect. Replacing revu's marks would
lose every Review whose new side is not on disk, which legu cannot express.
So a Coverage mark is its own command, and taking one over a hunk also takes
that hunk's Reviewed mark; a Reviewed mark never takes a Coverage mark.

revu writes Coverage marks only by running the `legu` executable, never by
writing `.review/` and never through legu.el: legu's own ADR-0010 makes the
CLI the single owner of the store, and going through the executable keeps
legu.el out of revu's dependencies. A hunk becomes one legu region, its whole
new side with the context lines, since the reviewer read those too.

Whether a hunk may be marked is decided by its content, not by its Source
kind. legu marks lines as they stand in the working tree, so the rule
"working-tree Sources only" would be the simple one. It would also refuse
the range Review of a branch that is checked out clean, which is where most
reading happens, and it would accept a hunk whose file was edited after the
Review loaded. Instead a hunk may be marked when its new-side lines equal the
file on disk at those line numbers, whatever the Source. A mark over several
hunks checks all of them first and writes nothing if any fails, so the
Reviewed marks it takes never disagree with what reached legu.

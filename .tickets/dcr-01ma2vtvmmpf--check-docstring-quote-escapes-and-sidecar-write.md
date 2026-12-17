---
id: dcr-01ma2vtvmmpf
title: Check docstring quote escapes and Sidecar-write renders at commit time
status: open
type: chore
priority: 2
mode: afk
created: '2026-12-17T20:41:54.068700927Z'
updated: '2026-12-17T20:41:54.068700927Z'
tags:
- needs-triage
acceptance:
- title: A docstring closing a quote with \\=' makes the script exit non-zero; the allowed plural possessive does not
  done: false
- title: A revu-sidecar-write caller that does not render makes the script exit non-zero
  done: false
- title: CI runs the script, and a pre-commit hook the user can install runs it
  done: false
- title: checks.md and standards.md name the script instead of the raw greps
  done: false
- title: eldev test -B, eldev lint and eldev compile are clean
  done: false
---

## Description

Two rules in docs/agents/standards.md are checked only by a grep a reviewer runs by hand: a docstring closing a quote with \\=' instead of a plain apostrophe, and every caller of revu-sidecar-write rendering before it returns. CI runs eldev test, lint and compile, and no local pre-commit hook exists, so an agent in the sandbox (which cannot see CI) commits these faults unnoticed. Five subagents broke docstring escapes in the Review-again epic (dcr-01ma28gnxmzg); lint's re linter caught only the single-backslash case.

### What to build

A script under scripts/ that runs both greps and exits non-zero on a hit (the plural possessive the standard allows stays allowed), a CI step in .github/workflows/ci.yml that runs it, and a pre-commit hook the repo ships for the user to install. docs/agents/checks.md and standards.md point at the script instead of the raw greps.

### Decisions

- Source: the user in the revu /iris retro, 2026-12-17T20:41Z, "as recommended" to filing this.

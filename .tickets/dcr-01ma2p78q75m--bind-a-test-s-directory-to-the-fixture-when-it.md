---
id: dcr-01ma2p78q75m
title: Bind a test's directory to the fixture when it reopens a Review after kill-buffer
status: open
type: bug
priority: 3
mode: afk
created: '2026-12-17T19:03:49.217601460Z'
updated: '2026-12-17T19:03:49.217601460Z'
tags:
- needs-triage
links:
- dcr-01ma28gnxmzg
---

## Description

Several tests kill a Review buffer and then reopen the Review (test/revu-since-test.el:283, 311, 322, 328 and others). `revu-fixture-in-repo` binds `default-directory` to the fixture root with `let`, which binds it in whatever buffer is current when the test starts. When a test kills the buffer that is current, Emacs makes another buffer current, and that buffer keeps its own `default-directory`, outside the fixture. The next entry command (`revu-diff-worktree`, `revu-open`, ...) then runs there and can write `.revu/` into that directory, such as the checkout that runs the tests.

revu-since-test.el works around it in places by wrapping the reopen in `(let ((default-directory root)) ...)`. Nothing enforces that, so the next test that forgets it leaks.

Fix in test/revu-fixture.el so that every test gets it: for example run BODY of `revu-fixture-in-repo` in a temporary buffer of its own whose `default-directory` is the root, or give the fixture an open helper that binds the root. Then drop the per-test workarounds.

Found while refining dcr-01ma28rk9zxk (Mark what is new since the Hand-off).

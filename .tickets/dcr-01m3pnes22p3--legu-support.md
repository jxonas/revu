---
id: dcr-01m3pnes22p3
title: legu support
status: open
type: epic
priority: 2
mode: hitl
created: '2026-09-29T13:25:22.626091703Z'
updated: '2026-09-29T13:25:22.626091703Z'
---

## Description

revu is often used alongside legu (https://github.com/UniSoma/legu), which keeps review coverage for a repository in a committed store under `.review/`. This epic adds legu support to revu.

Vocabulary: **Coverage mark** and **Ignored path** in GLOSSARY.md. The decision on how Coverage marks relate to Reviewed marks is ADR-0014.

First cut: hide Ignored paths, and take Coverage marks from a Review. Follow-ups, still to be triaged: a coverage overlay, and a Review over legu's queue.

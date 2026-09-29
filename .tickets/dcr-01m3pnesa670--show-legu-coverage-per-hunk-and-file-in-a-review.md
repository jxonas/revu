---
id: dcr-01m3pnesa670
title: Show legu coverage per hunk and file in a Review
status: open
type: feature
priority: 2
mode: hitl
created: '2026-09-29T13:25:22.886484365Z'
updated: '2026-09-29T13:25:26.871288386Z'
parent: dcr-01m3pnes22p3
tags:
- needs-triage
---

## Description

Follow-up to the Coverage mark work. Show, on each hunk and file heading of a Review, what legu says about the hunk's new-side lines on disk: reviewed, stale or unreviewed. That way a reviewer can see which parts of a diff are already covered.

Open questions for triage:
- `legu regions --json` per file, or `status`/`stale` once per Review?
- How it sits beside the Reviewed-state glyph without reusing its words. legu's "stale" is not revu's.
- What it may say for Sources whose new side is not on disk. legu's ADR-0011 forbids an editor from pronouncing stale on its own.

# DOCS-PAGES-A2 plan

## Problem

24 user-facing pages of the public tracker (docs/, audit/ and reproducers/) read badly on GitHub. They have long leads, bold-label lists, em dashes, internal names, tables wider than the page, and some stale upstream states. The user asked for better prose and a clearer rendered page ("goal is better prose and visual design for clarity of the rendered markdown", 14 Dec).

## Options

1. Rewrite every page from scratch. This gives the best prose, but retyping about 460 KB of source risks changing facts and verbatim traces, and it would not finish in one lane.
2. Targeted rewrite. Write a new lead and structure where a page needs one, fix every style-check FAIL, narrow every table that scrolls on desktop, move secondary detail into folds, and correct stale states from docs/submissions.md. Verbatim blocks are copied from the base page by script, byte for byte.
3. Mechanical fixes only: the FAILs and the footers. This is fast, but it leaves walls of text and wide tables in place.

## Choice

Option 2. The earlier docs lanes on this tracker (DOCS-FRONT, DOCS-ADV-02-1) restructured the visible prose the same way, kept traces and links, and judged the rendered page. The tracker rules (workspace AGENTS.md, section 4) ask for plain English with the most important point first. The Qubes maintainers' steer asks for concise, low-noise text.

Per page:

- Small reproducer pages (trace42 to trace50, m401-live, the live-chain README): full rewrite from a template, with every fenced block inserted from the base by `assemble.py`.
- The reproducer index, the pc-control page and the docs pages: a new lead where needed, targeted line fixes, and tables regenerated from their own cells with fewer columns.
- Stale facts: corrected only where the page states a current state, citing docs/submissions.md, the advisories and the traces. Dated records (manifest, not-sent, uncovered) keep their dates and point to docs/submissions.md for the current state.

## Checks

`preserve.py` (blocks, links, code spans, numbers, anchors), style-check `--kind issue` on every page, `render_md.py --check`, `measure.py` at 390 and 1280 px, and a look at the screenshots (desktop and phone, light and dark).

## Council

The prose council runs its pages one after another, with a 900 s limit per critic call, so 24 pages in one item would take hours and risk timeouts. The pages are split into eight items of similar size, DOCS-PAGES-A2-1 to DOCS-PAGES-A2-8, run in parallel, with one fact sheet (council-input/CONTEXT.md) and a before and after screenshot of each item's largest page as context.

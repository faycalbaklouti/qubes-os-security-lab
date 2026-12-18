# Plan: rewrite 26 proof pages of the audit tracker (DOCS-PROOFS-02-A2)

Repository `faycalbaklouti/qubes-os-security-lab` (our own tracker), base commit `ad086bfd19df84e7bfc2449f6f7f26a26f632b25` (tracker main, 18 Dec 2026 00:13 UTC). Writer: Claude Opus 5.5 (the writer gate chose it; Fable 5.2 access is constrained). Nothing goes to another project; the result is one `docs.patch` that the tracker's publisher applies. This lane replaces DOCS-PROOFS-02, whose plan passed a council round on 14 Dec; this plan keeps its decisions except where noted.

## Problem

Upstream issues, PRs and mails link these pages, often at a fixed commit, and a reader arrives to check one claim. On the base, every page fails `style-check --kind issue`, every page has a table that scrolls sideways at phone width (two also on desktop), file names are mostly not links, and many statements are out of date: since 12 Dec most of these PRs were revised, merged, closed or superseded, and their descriptions now link newer records.

## Options

A. Light edit: fix sentences, links and overflowing tables, keep each page's structure.
B. One reading order for all pages, as on the 26 pages that DOCS-PROOFS-07 published on 15 Dec (commit 7f9fa27d): a title that states what was shown; a lead with the observation, where it ran and the raw log; one status paragraph (dated upstream state, and a link to the newer record when the PR moved on); Result as short two-column tables per case; How it was run, Environment, Not covered, Files; then `Models used:` and `Written with AI assistance.` last.
C. B plus log excerpts and screenshots on every page.

## Trade-offs

- A keeps the fewest risks of changing a fact, but the wide multi-column result tables cannot fit 324 px without restructuring, and the stale statements are the main reader problem.
- B has a large diff. Guards: every fenced block byte-identical (only a missing `text` language tag added); every code span, number and link of the base page on the new page or in a per-page exception list with its reason; pipeline "Models used for each step" sections byte-identical; every result read against its log.
- C repeats logs that are one click away and can drift from them.

## Decisions

1. Option B, the reading order already published on 26 sibling pages.
2. Status as a dated event from named sources: `docs/submissions.md` (17 Dec 22:01 UTC), the GitHub snapshot (17 Dec 23:22 UTC), upstream git in the lab's clones, the judge-queue done/held notes, and the newer proof folders. A page whose PR moved on says which head it tested and links the record the PR now cites. Unsent fixes say "It stays in this tracker, because we send only security fixes upstream for now", the wording other tracker pages use.
3. Test-qube names (`e2e-<run>-*`, which carry internal run names) become roles in prose and tables; fenced blocks keep them byte for byte (the brief forbids editing a block's inside, and DOCS-PROOFS-07 did the same). This replaces the predecessor's decision to rename inside blocks. Existing file names that contain `e2e-` stay, because files are not renamed.
4. Inline quotes of recorded output keep only exact substrings (no placeholders inside quoted output); commands may use `<role>` placeholders.
5. Pages behind a `sec` item give the attacker, what they control, the boundary, the precondition and what was shown near the top.
6. KSM state as the page or its logs record it, in a sentence that also says whether timing or memory is measured; "not recorded" where the logs don't say.
7. `Models used:` names the test model from the audit's attribution record or lane records, "a model that the test record doesn't name" otherwise, the text model and the reviewer. Pages with pipeline sections keep them in place; the two trailer lines come after them.

## Which option the owner would prefer

B. The owner asked for "better prose and visual design for clarity of the rendered markdown" and for pages that lead "with what was shown and where the raw logs are"; the brief asks for tables "narrow enough for a phone". The sibling lane's 26 pages in this shape were accepted and published (DOCS-PROOFS-07, PUBLISHED.md: commit 7f9fa27d). Qubes reviewers ask for the same order: "The user facing material should be at the head" (https://github.com/QubesOS/qubes-posts/pull/146).

# Context for prose round 4 of DOCS-PROOFS-07

The artifact is one patch over 26 proof pages of the public audit tracker github.com/faycalbaklouti/qubes-os-security-lab, at base commit dc221b980162c92b1720940f0d8a458684624e33. The 26 pages are byte-identical in the earlier bases 57913c40 and d0a473e9, so the patch is the same text that round 3 reviewed, plus the round-3 revisions. Upstream issues, PRs and mails link these pages, often at a fixed commit, so a reader arrives to check one claim.

Fixed by the brief (please don't ask to change these):
- Every fenced block of a base page stays byte for byte; a block may be moved or folded, never edited. An excerpt block that the rewrite added must match its log in order, with `[...]` for skipped lines.
- No file is renamed, moved or deleted. Three existing file names (e2e-fw-partA.log, e2e-unlocked-stacking.log, scripts/e2e-10465-unlocked-stacking.sh) and one base code block on page 10936 contain test qube names; the checker flags them and the brief exempts them.
- Every number, version, hash, date and link of a base page stays, or is listed in a per-page exception list with its reason. A script checks this for every page.

Decisions recorded in PLAN.md (round 1, option B) still hold: each page leads with what was shown, where it ran and where the raw logs are, then Result, How it was run, Environment, Files and Not covered where the page has that material; no table scrolls sideways at 390 px; a merge or a closure is a dated event, an open item is linked without a state, and "no pull request had been opened when checked on 15 December 2026" where that applies.

Round 3 was blocking (10 points: GPT 6.3 Astra 6, Gemini 4 Neon 4; Gemini 4 Carbon had none and said "ready after the non-blocking changes"; the Fable 5.2 slot failed without an answer). Its RESPONSES.md, in context, answers every point with the evidence used; this patch is the revision. One point was rejected on purpose: the three pages that say "on an Amazon EC2 host" keep it, because their base pages state it and the other nested pages' bases don't name their outer host.

Facts checked again for this round, all on 15 December 2026: `docs/submissions.md` (list as of 12:52 UTC) shows every linked item of ours open except QubesOS/qubes-core-admin#1005, which was merged on 12 December; the anonymous GitHub API (about 13:40 UTC) shows the ten linked items of other people open; QubesOS/qubes-issues#11352 got two comments and no linked pull request; the diff of QubesOS/qubes-core-admin-linux#253 in the GitHub snapshot (13:08 UTC) names the file `00-qubes-xen-gntalloc.conf`.

Model record: 19 pages were first written by Claude Fable 5.2 (14 December), page 11356 was drafted by Claude Fable 5.1, and pages 11354, 11369, 11371-11372, 11373, 11374 and 11375-11376, the revisions of rounds 2 and 3 and this round's text are by Claude Opus 5.5, the writer the lane's gate chose while Fable 5.2 access is constrained. The trailers now name GPT 6.3 Astra, Gemini 4 Neon and Gemini 4 Carbon as reviewers, because those three gave valid critiques of the text.

Checks run on the final patch: the preservation script (0 problems on all 26 pages), `render_md.py --check` (0 errors, 0 warnings), `style-check --kind issue` (no WARN; FAIL only in the exempt cases above), the 390 and 1280 px table measurement (no overflow), and a visual review of every changed region at desktop and phone width in light mode, plus dark-mode samples. No page has a `<details>` fold.

Context screenshots: page 191 at the base and after (desktop, light); page 11369 after (phone, light, first tile); page window-dump-grant-cap after (desktop, light), whose container section was reordered in this round.

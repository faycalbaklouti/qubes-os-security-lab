# Context for the critics: what this artifact is

`docs.patch` rewrites 26 proof READMEs of our own public tracker (faycalbaklouti/qubes-os-security-lab). These are documentation pages, not a PR body or an issue. Upstream PRs, issues and mails link to them, usually at a commit permalink, so the old text stays visible there; the rewrite serves readers who open the tracker's current pages. The owner of the tracker asked for better prose and a clearer rendered page.

Rules of the task:

- Lead with what was shown and where the raw logs are.
- Keep every fact: numbers, versions, dates, verdicts, commands, link targets. Verbatim trace and log blocks stay byte for byte inside.
- Don't rename, move or delete files, and keep anchors that other pages link to.
- Correct statements that are out of date, from the tracker's `docs/submissions.md`, the hourly GitHub snapshot and the notes of the posting queue.
- No lab host names and no lab-wide qube names (`e2e-*`) or internal process names in the prose. Whole-screen captures keep the names they show.
- Each page passes `style-check --kind issue` without a FAIL and `render_md.py --check` without an error.

Earlier rounds: round 1 on the plan (11 blocking points, all accepted), rounds 2 to 4 on the pages (15, 7 and 5 blocking points). Every point of round 4 is answered in `RESPONSES.md` (round 4), and `CHANGES.md` has a section for the changes after round 4. Pages were written by Claude Fable 5.2 and revised by Claude Opus 5.5. The base is now `497ba4f4`, the tracker head of 15 December 14:46 UTC; the 26 files did not change upstream since the earlier base.

One fact changed today and is corrected: the RemoteVM fix (QubesOS/qubes-core-qrexec#263) was revised at 13:56 UTC, so its head is now `ff1fdbdf`, with the tree tested in the separate record of 14 December. The RemoteVM page now says that the commit it tested matched the PR head until that revision.

The one decision still disputed is the RemoteVM sequence-folder link. Round 4 split: GPT 6.3 Astra asked for the exact folder destination back, while Gemini 4 Neon and Gemini 4 Carbon chose a link to `logs/` that names the folder by its suffix (`-sequence`, unique in that listing). The exact path contains a word that the publication checker rejects as internal vocabulary, the user's rule is that nothing is published with a checker FAIL, and the checker is a shared tool outside this item. The pages use the folder link; a request to the checker owner to treat existing repository paths in link destinations apart from prose is recorded as a follow-up.

Checks run on the 26 pages of this revision:

- `style-check --kind issue --repo faycalbaklouti/qubes-os-security-lab`, with `--sec` on the five pages whose upstream item is tagged `sec` (712, RemoteVM, Windows #20 and #21, the desktop-entry page): 0 FAIL on every page. Warnings are identifier density in sentences that name packages, files, hashes and rule strings a reader has to find in the logs, the model line as one long sentence, and "seamless" as the name of the Qubes Windows Tools GUI mode.
- `render_md.py --check` on the 26 pages and on `startup-shutdown-counts.md`, which links two anchors of the forwarding page: 0 errors. Three warnings count the Markdown source of a link in a table cell as an unbreakable run; the rendered link text is short.
- Fenced blocks: identical inside on every page, except the two hand-written sketches of qrexec 257 and 262, which use placeholders and say so (round 1). Every number, URL and backticked string of the round-4 pages is still on the page, except a glob and two names replaced by links or plain words, listed in `CHANGES.md`.
- Widest visible table at 390 px, base -> now: qrexec #256 143 -> 14 px, #262 115 -> 33, #257 30 -> 0, #711 93 -> 31, forwarding result table (base: five columns) -> 23, Windows #19 906 -> 13, ValidateParser 907 -> 14, 712 605 -> 30, #9582 328 -> 0. Tables that hold commands or hashes still scroll: the RemoteVM "Must keep working" table (199 px) and unit-test table (134 px), the forwarding hash table (178 px), and the folded per-run tables of the forwarding page, which a script in the proof folder prints and which stay unchanged inside.

The context screenshots are the first table of qrexec #256 and of the forwarding page at phone width, and the first screen of #9582 at desktop width, each before and after.

Please judge the pages as documentation of the tracker: is the first screen clear, are the facts and limits stated at their evidence tier, is anything misleading, stale or internal.

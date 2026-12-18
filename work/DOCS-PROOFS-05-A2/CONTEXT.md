# Context for the critic: what this artifact is

`docs.patch` rewrites 26 proof READMEs of our own public audit tracker (faycalbaklouti/qubes-os-security-lab), against tracker `main` at `4d23b1e6`. These are documentation pages, not a PR body or an issue. Upstream PRs, issues and mails link to them, usually at a commit permalink, so the old text stays visible there. The rewrite serves readers who open the current pages. The owner of the tracker asked for better prose and a clearer rendered page.

Rules of the task:

- Lead with what was shown and where the raw logs are.
- Keep every fact: numbers, versions, dates, verdicts, commands, link targets. Verbatim trace and log blocks stay byte for byte inside.
- Don't rename, move or delete files, and keep anchors that other pages link to (only `#what-is-tested` and `#versions` of the forwarding page are linked, by its sibling `startup-shutdown-counts.md`).
- Correct statements that are out of date, from the tracker's `docs/submissions.md`, the hourly GitHub snapshot and the notes of the posting queue.
- No lab host names and no lab-wide qube names (`e2e-*`) or internal process names in the prose. Whole-screen captures keep the names they show.
- The sections between `<!-- models: ... -->` and `<!-- /models: ... -->` are written by a pipeline from queue records and must stay byte for byte. They contain model names and internal record names; the checker's FAILs inside them are exempt.

How the patch was made: 21 pages start from an earlier lane's rewrite (Claude Fable 5.2 and Claude Opus 5.5), which went through seven critique rounds. The last round, by GPT 6.3 Astra, had no blocking point, and its non-blocking suggestions are applied here. That lane's runner was lost before it finished. This lane (Claude Opus 5.5) moved that text onto today's `main`, checked every page again against the current state, and rewrote the five pages that changed on `main` since: the desktop-entry page, Windows #20 and #21, the file-sender page and qrexec #256.

Facts that changed since the earlier lane, now corrected on the pages:

1. 16 of the PRs were revised on 16 December 2026, most with their tests in a separate commit, and their descriptions now link newer proof records (`-v3`, `-rev`, `-rev2`, `-dns-conntrack`, `-arch-keyring`, `-mount-dirs-v3`). Each page now says near the top whether it is the record the PR links or the record of an earlier head, and links the newer record. Where the newer record says the shipped file or the tree is unchanged (707, 709, 714, 263), the page says so, attributed to that record. Sources: GitHub snapshot of 18 Dec 02:33 UTC (heads, bodies), the posting queue's done notes (push times, new heads and trees), the newer records.
2. qrexec#261 was closed without merging on 16 December. Its newer record shows that the 12 December run used `qvm-run`, which sends the command on standard input, so this page's claim that long dom0 command lines already work on stock doesn't hold. The page keeps the observation and carries a visible correction.
3. qrexec#256: the page named `a4bc35d6` as the pushed head. The pushed head is the signed `d5d078f1` with the same tree; the logs name `a4bc35d6`. The page also states the KSM state from its run log.
4. agent-windows#20: "Administrator account" is replaced by what the capture shows, a window title starting with `Administrator:`, as the PR description now says. The PR still has the head the maintainer approved; a rewritten commit was tested but not pushed.
5. agent-windows#21: the PR author's reply of 16 December to the maintainer's design proposal is added, and that it has no answer yet.
6. agent-linux#714 is now tagged `[sec:low]`. Both IPv6 pages carry its security grounds in their first paragraph.
7. Test models: where the earlier pages said "a model not named in the run records", the attribution file of 16 December names the model of each test lane (Claude Opus 5.5 for the lanes that ran 705-711, 707, qrexec 256-262, qubesdb 88 and Windows 19-21). For 712 it names two models, and the page says so.

Checks run on the 26 pages:

- A guard script compares each page with its version on `main`: every fenced block, models section, number, hash, code span and URL of the old page must still be on the new one, and every relative link must resolve. The only fences that differ are the two hand-written command sketches of qrexec 257 and 262, whose lab names became `<ALL_CAPS>` placeholders (decided in the earlier lane's round 1). Code spans that are gone are lab qube names, `*` globs written out as the real file names, or strings now said in words; each is listed in SUMMARY.md.
- `render_md.py --check`: 0 errors on all 26. Two warnings: a 531-character row inside the protected models section of #256, and link markup in a table cell of the RemoteVM page that renders as short text.
- `style-check --kind issue`, with `--sec` on the seven pages whose upstream item is `sec`: 0 FAIL outside the protected sections. The warnings are mostly identifier density in sentences that name the exact packages, files, hashes and commands a reader has to find in the logs.
- Tables at 390 px: every visible table fits (the six per-run tables of the forwarding page, printed by a script in the folder, stay unchanged inside their folds). Examples, sideways scroll on main -> now: Windows #19 903 -> 0 px, ValidateParser 890 -> 0, #712 601 -> 0, #9582 324 -> 0, #256 401 -> 0, RemoteVM 235 -> 0.

Choices a critic may want to challenge:

- Pages that record an earlier head say so in the title ("earlier head `64d6fd7d`"), as the pages applied today by another lane do.
- Three pages that already ended with the sentence form of the disclosure keep it; the other 23 end with the bare `Written with AI assistance.` after the model line.
- Lab names: the logs keep the lab's own qube names. Pages name roles and say how to match them, except the RemoteVM page, whose `a20-*` names are explained in a legend because the screenshots and every log use them.

Round 1 (GPT 6.3 Astra, cut and reader) was clean. Its cuts were applied by hand, and `RESPONSES.md` (round 1) gives the outcome of each: 23 applied, 4 applied with a change, 7 rejected with the reason (the KSM clause the publication checker requires, the attribution of a caveat to the PR author, three list lead-ins, and one sentence that explains why "not started" is the expected result). The reader's three questions led to new wording on #709 (which file the revision keeps), #262 (the order of the build and the shebang rewrite) and the forwarding page (why the fix was not sent). Round 2 (GPT 6.3 Astra) was clean as well, and its 36 cuts were applied (one taken back, see its RESPONSES.md). The reader's questions led to new wording on #262 (the PR text of the earlier head) and on the RemoteVM page (the final tree of the two-commit split is the tree tested on 14 December). Two sentences were also rewritten to drop a second parenthesis (forwarding, #256). Round 3, the last round, is on that patch.

Please judge the pages as documentation of the tracker: is the first screen clear, are the facts and limits stated at their evidence tier, is anything misleading, stale or internal.

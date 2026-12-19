# DOCS-REFRESH-20261219-1525: notes

skills loaded: clear-human-communication qubes-description-quality qubes-code-quality qubes-submission-council 2026-12-19T15:27Z. No context compaction so far.

Model of this session: Claude Opus 5.5 (PI_PROVIDER=anthropic, PI_MODEL=claude-opus-5-5; family.note 15:25:14Z: the writer gate moved the lane from Fable 5.2 to Opus 5.5).

Host check: aws2 hostname qubes-lab-aws2, boot_id e8ad5338-df7d-4ce8-b79d-67546ebeb636; lab host boot_id 01ef7bf1-d7c3-428f-b267-d98f2b13ad88.

Base: `ec3f994fa6ecf7add94ab5822d46cb02a6f64660` (14:49:25 UTC, "work: mirror lab working data (1 paths changed)"), the lab checkout's HEAD and its `origin/main`. Its local `main` branch (`bbe1f1c0d`) is stale and was not used.

Window: since 2026-12-19T09:20Z. The previous refresh (DOCS-REFRESH-20261219-0920, published as `0083142f8` at 09:51 UTC) carried facts up to about 09:45 UTC; its GitHub snapshot was taken 09:13:33Z.

## Sources of every new fact (checked 19 December, 15:27 to 15:50 UTC)

| Fact | Source, check time (UTC) |
|---|---|
| hughsie on fwupd/fwupd#11617, 2026-12-19T15:23:37Z (author association MEMBER): "I am getting a bit frustrated by the amount of code the qubes support requires. Now that jcat is handled inside fwupd, we shouldn't really be requiring to use `jcat-tool verify`". The original has no final period. The pull request is open, not a draft, not merged, head `8291e6e67260`, no labels. Its only other comment and review are by coderabbitai[bot] (17 Dec 22:50Z and 22:58Z) | anonymous API `pulls/11617`, `issues/11617/comments`, `pulls/11617/reviews`, `pulls/11617/comments`, `issues/11617/events`, about 15:30 |
| fwupd's `MAINTAINERS` lists "Richard Hughes <email>" and "Mario Limonciello <email>"; hughsie has 10,885 commits, the most of any contributor | anonymous API `contents/MAINTAINERS`, `contributors`, about 15:40 |
| ben-grande on the draft qubes-core-admin#1047 (perf:low), 13:44:11Z, answers our question "Should this PR still close #9902?" with questions: whether times change with fewer HVMs and more PVHs, which method measured the 3.2 s `qvm-ls` ("The second method is preferred to benchmark the slow down"), and "You may also consider your other open PRs related to performance and see if they help here." No user-facing page links #1047 | anonymous API `issues/1047/comments?since=`, about 15:30; grep of README.md, advisories/, docs/ |
| ben-grande on his own draft qubes-core-admin#921, 15:12:10Z: an `openQArun` request. No page links it | anonymous API, about 15:30; grep |
| Everything on GitHub that involves the account and changed after 08:03 UTC: only the three items above | GitHub search `involves:faycalbaklouti updated:>=2026-12-19T08:03:00Z`, 15:29 |
| GITHUB-SNAPSHOT taken 13:27:35Z: 232 open items, the same set as the Open table of docs/submissions.md (232); newest `updatedAt` 08:02:15Z; no comment, review, timeline event or commit after 09:13 | snapscan.py on the lab host, 15:28 |
| docs/submissions.md was last generated at 09:19 UTC; no commit since | `git log` on the lab tracker, 15:27 |
| The category precedents: DemiMarie's comment of 14 December 16:46:39Z is on our open qubes-gui-daemon#198, and omeg's comments of 10 and 14 December, which propose another approach, are on our open qubes-core-agent-windows#21. The upstream-status page lists both under "Medium: fix under review" | precedents.py on the snapshot of 13:27:35Z, about 16:00 |
| The six other GitHub rows of the folder 04 index (qubes-bsd-guests#1, qubes-mcp#2, #3 and #4, qubes-salt-config#98, qubes-air#123) have no comment or review by anyone but us | community_rows.py on the snapshot of 13:27:35Z, 15:44; search of 15:29 |
| The 22 items of other people linked from README.md, UPSTREAM-STATUS.md, WORKAROUNDS.md, the coverage page and the three advisory indexes: none updated after 09:13 UTC (newest qubes-gui-agent-linux#282, 01:50Z) | anonymous API, one call per item, about 15:35 |
| No file in JUDGE-QUEUE (items, claimed, done, held, held-archive, held-released, parked, prejudge, verdicts) changed after 09:20 UTC | `find -newermt` on the lab host, 15:28 |
| STATUS or SUMMARY.md changed after 09:20 UTC: DOCS-REFRESH-20261219-0920 (09:46), XEN-WAVE-SETUP-20261219 (13:09, "done": the setup of a per-file Xen review wave, no finding), XEN-WAVE-SETUP-20261219-rev (14:42, verdict "changes" on that setup's tools, no finding); on aws2 only `xenwave` (13:09). No EXP or verification lane, no retraction | `find -newermt` on both hosts, 15:28 |
| Tracker commits after 09:20 UTC: `0083142f8` (the previous refresh), ops syncs `f5a854ba2`, `3cd4963df`, `c74fc7c07`, and `work/` mirrors `a9d2c45ca`, `3d9d34b82`, `b07fee148`, `40841a1ed`, `01db4b1ba`, `ec3f994fa`. No new proof folder | `git log --since --name-status`, 15:28 |
| Unchanged: R4.3 dom0 `current` has Xen 4.19.6-7, `qubes-gui-daemon` 4.3.20, kernel 6.18.64-1, kernel-latest 7.3.5-1, kernel-612 6.12.118-1, `python3-qubesadmin` 4.3.36, `qubes-db` 4.3.3, `qubes-core-dom0` 4.3.53, `fwupd-qubes-dom0` 2.0.16-4 (dated 10 December); `current-testing` has Xen 4.19.6-8 and -9, `qubes-gui-daemon` 4.3.21, kernel 6.18.66-2 and 6.18.68-1, kernel-latest 7.3.7-2 and 7.3.9-1, kernel-612 6.12.120-2 and 6.12.122-1, `qubes-db` 4.3.4, `qubes-core-dom0` 4.3.55; `security-testing` has kernel 6.18.66-2, kernel-612 6.12.120-2, kernel-latest 7.3.7-2; qubes-secpack `main` is `32b11ee0` (QSB-132); newest XSA is XSA-552 | yum.qubes-os.org listings (pkg.sh), `git ls-remote`, xenbits.xen.org/xsa/, 15:40 |
| lore.kernel.org has one message to or from the audit's list address dated 18 December or later: <email>, an automated AI review, on the igb RFC patch 1/2, 18 December 14:41:50 UTC, which notes the missing Signed-off-by. It is not a maintainer answer and came before this window | lore search `a:uugzozefng@proton.me AND d:20261218..` and the raw message, 15:37 |

## Last look before delivery (16:01 to 16:05 UTC)

- GitHub search `involves:faycalbaklouti updated:>=2026-12-19T15:24:00Z` at 16:01:43Z: one item, qubes-core-admin#921 (ben-grande's own draft), updated 15:51:07Z. That update is codecov[bot] editing its comment of 22 October; no review, no inline comment, head still `94ac1eb0e847`. No page links #921.
- fwupd/fwupd#11617 still has two comments: coderabbitai[bot] (17 Dec 22:50:50Z) and hughsie (19 Dec 15:23:37Z). hughsie's comment was not edited (`updated_at` equals `created_at`), and its body is exactly the two quoted sentences.
- The lab tracker's HEAD and `origin/main` are still the base `ec3f994fa`. No JUDGE-QUEUE file changed after 09:20 UTC. The GitHub snapshot was refreshed at 15:43:26Z.

## Checks (final tree)

- Base comparison (style-check `--kind issue` and render `--check` of each file before any edit, compared finding by finding with line numbers ignored): no file gains or loses a finding. README.md 0 failures and 4 warnings, 0 render errors and 12 render warnings, on base and after; UPSTREAM-STATUS.md 0/1 and 0/0; the folder 04 index 0/1 and 0/0; advisory 08 0/0 and 0/0.
- The first wording of the folder 04 cell made its table row 531 characters long (render WARN over 400). The cell now reads "Fix sent as [fwupd#11617][fwupd-11617] on 17 December 2026. A maintainer replied." The row is 400 characters, the same as the table's first row, and the label follows the table's `repo#N` style. The quote is on advisory 08 and the upstream-status page.
- Counts (counts.py over the final tree): every subsection heading of UPSTREAM-STATUS.md matches its bullets, every priority heading matches the sum of its subsections, and the states add up to 104; the table gives 12, 4, 19, 15, 51 and 3.
- Push gate `verification/maintainer-triage/check_index.py`: "PASS: 89 linked issues (including log-only #9084), 7737 local review links present, GUI fix coverage truthful". `pytest -q test_index.py`: 14 passed.
- Added lines: no lab host, IP address, instance ID or internal lane or item name.
- The comment checker flagged `crop.py`: its only flagged line is the shebang of the script copied from the previous refresh, which selects the render venv's Python; it stays. The script is a lane tool, not part of docs.patch.

# DOCS-UPSTREAM-STATUS-20261217-1430: lane notes

skills loaded: qubes-description-quality, clear-human-communication, qubes-submission-council, qubes-code-quality 2026-12-17 14:39 UTC

Host aws2 (qubes-lab-aws2, boot_id e8ad5338-df7d-4ce8-b79d-67546ebeb636); lab host aws (boot_id 01ef7bf1-d7c3-428f-b267-d98f2b13ad88).
Model of every turn: Claude Opus 5.5 (anthropic/claude-opus-5-5, PI_MODEL=claude-opus-5-5, PI_PROVIDER=anthropic); family.note says Fable was unavailable at lane start.

Base: tracker `main` at 4da284f50bd2 (17 Dec 14:17 UTC, the same commit as the lab checkout). docs.patch carries the unpublished DOCS-README-STATUS-20261217 patch byte for byte (it applied cleanly on this base).

## Sources of every new fact (checked 17 December 2026, 14:40 to 15:20 UTC)

| Fact | Source |
|---|---|
| gui-daemon#193 approved by marmarek 13:53:09Z ("Approved as of cd07eadd"), merged by marmarek 13:55:01Z into main | GitHub API pulls/193 and pulls/193/reviews |
| #11351 closed as completed 13:55:00Z by marmarek (closing commit 6889d7ed) | GitHub API issues/11351 and its events |
| andrewdavidwong: P: major -> P: critical at 13:46:36Z, needs diagnosis -> diagnosed at 13:46:01Z | issues/11351 events |
| qubesos-bot labels r4.3-*-cur-test and devel-*-cur-test on #11351 from 13:59:50Z to 14:32:14Z; no *-stable label (a stable package gets r4.3-host-stable, as on #11316) | issues/11351 events, search API labels of #11351 and #11316 |
| Our comment on #6768 at 03:03:59Z (issuecomment-7793523233); marmarek's answer at 10:18:50Z (issuecomment-7802721912): "If anything, this probably would be a better approach" | GitHub API issues/6768/comments |
| alex-schose/qubes-mcp#2, #3, #4 opened 03:15:42Z to 03:15:59Z, `[sec:low]`, no comments or labels | GitHub snapshot of 14:45:41Z; ACTIONS.md lines 1022-1024 |
| slchris/qubes-salt-config#98 opened 03:16:07Z `[sec:low]`; slchris/qubes-air#123 opened 03:28:44Z `[sec:low]`; no comments | snapshot; ACTIONS.md 1025, 1029 |
| salt-config priority lowered: "the setup is opt-in, almost nobody uses it, and the caller already holds most of the access" | PRIORITY-qubes-salt-config/VERDICT.md |
| #11420 labelled by andrewdavidwong 13:36:22Z (C: windows-tools, C: windows-vm, affects-4.3); no comment | issues/11420 events; snapshot |
| win-pv-devel xenvbd report has no reply; xenvbd master still df4cd2c55715 | lists.xenproject.org win-pv-devel 2026-12 thread index; git ls-remote xenvbd.git |
| mgmt-salt#50: qubesos-bot "OpenQA test summary" comment 13:20:28Z; no maintainer comment or review | snapshot |
| core-admin#1029: our replies 04:34 and 04:40 UTC; ben-grande 09:03:44Z and 09:07:53Z: regression tests "Even if both PRs on vmm-xen amd vmm-xen-stubdom-linux are merged" | snapshot (review comments); ACTIONS.md 1032-1033 |
| builderv2#277 opened 02:13 UTC; builder-gentoo#15 switched to sqv 02:22 UTC; only a codecov comment on #277 | ACTIONS.md 1015-1017; snapshot |
| SeaBIOS mail 02:40:48Z, subject "CBFS payloads run without a TPM measurement [sec:low]"; archive thread has 0 replies | JUDGE-QUEUE done record; mail.coreboot.org thread A4KWOTDXN5VUJDGE5O27YZUI6IXYJWBJ |
| SecureDrop mail to <email> 03:02:51Z, untagged subject | done record SG-D1-EXP-U37-04-FACTS-mail |
| Xen security team mails: EXP-U39-02 14:19:36Z `[sec:low]`, EXP-U39-08 14:19:46Z `[sec:mid]`, EXP-U39-09 14:19:56Z `[sec:low]`, EXP-U56-F01 14:20:10Z untagged | done records |
| igb RFC series 14:41:33Z to the igb maintainers, intel-wired-lan and netdev; test scripts privately to the maintainers, Cc security@kernel.org; untagged subjects | done record EXP-U41-02-FABLE, planned subjects |
| xen-devel grant-table report 14:35:24 +0000, archived as msg01346 | done record; lists.xenproject.org xen-devel 2026-12 msg01346 |
| qubes-linux-kernel#1438 opened 14:37:50Z "Fix race in Xen deferred grant accounting [bug:mid]" | snapshot; done record |
| 16 Dec Xen-team mails untagged, 16 Dec virglrenderer mail `[sec:mid]` (basis of the rating rule) | planned files of XEN-KITS-* and EXP-U35-F07-MAIL |
| No other change since 02:36 on threads involving the account that touches a page row | search API involves:faycalbaklouti updated:>=2026-12-17T02:36 (25 items) |
| #11406, #11407, anaconda#43, core-admin-linux#255 still open | snapshot |
| EXP-U36 4.3.2 verdicts | proof-for-publish/QubesOS__EXP-U36-live-verdict/README.md and verdict/VERDICT-GPT.md |
| qubes-gui-daemon v4.3.21 tag on release4.3 (version commit 89e98a4, 13:59:42Z) holds 3d72995, 168a0c7, a8c4ee7, cherry-picked from main with "Fixes QubesOS/qubes-issues#11351" | git clone of QubesOS/qubes-gui-daemon, `git log v4.3.20..v4.3.21` |
| R4.3 current-testing (host fc41) lists qubes-gui-daemon-4.3.21-1.fc41; current lists only 4.3.20 | yum.qubes-os.org r4.3/current-testing/host/fc41/rpm/ and r4.3/current/host/fc41/rpm/, 15:5x UTC |
| marmarek on qubes-linux-kernel#1438 at 15:29:44Z: "Can you create a test for this? Is it reproducible easily enough to have reliable test?" | GitHub API issues/1438/comments |
| After 14:45 only #1438, core-admin-client#541 and desktop-linux-manager#363 changed; no maintainer comment, review or label on #541 or #363 since 14:00 | second search (updated:>=14:45), issue comments, reviews and events |

## Checks

- Page reconciliation (tmp/reconcile.py): 98 rows before and after, every heading count equals its rows, per-state sums equal the summary table, the same 98 titles, and exactly 14 rows moved.
- render_md.py --check: 0 errors on all 27 pages; the warning count of each page equals its base (two pre-existing long-row warnings changed only their character counts).
- style-check --kind issue: no new FAIL and no new WARN on any page against its base (advisory 08 keeps its 43 pre-existing failures).
- Element screenshots at 1280 and 390 px, light and dark: render/shots/ (72), contact sheets render/sheet-*.png, looked at.
- git apply --3way on clean trees: this patch alone, this patch then DOCS-README-STATUS-20261217, and the reverse all give tree 40da26f6b6e4.
- Proof folder staged: 73 files, sha256 list identical to EXP-U36-LIVE-RUN's, 0 files ignored by the tracker's .gitignore, no IPs, instance IDs or key markers.
- Council: round 1 plan clean, round 2 prose clean, round 3 prose clean (all GPT 6.3 Astra); docs.patch is byte for byte the round-3 artifact (sha256 2bc0eb1908a11421...). Final tree of every apply order: e6a8c67548200ab1685de8e97636ccd83a58f46d.

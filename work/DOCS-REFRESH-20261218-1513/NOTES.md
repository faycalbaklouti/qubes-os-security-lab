# DOCS-REFRESH-20261218-1513: notes

skills loaded: qubes-description-quality (SKILL.md, references/doc-style.md), clear-human-communication, qubes-code-quality, qubes-submission-council 2026-12-18T15:16:59Z. No context compaction happened.

Model of this session: anthropic/claude-opus-5-5 (PI_MODEL=claude-opus-5-5, provider anthropic; the writer gate found Fable unavailable at start, family.note 15:14:02Z).

Host check: aws2 `qubes-lab-aws2`, boot_id e8ad5338-df7d-4ce8-b79d-67546ebeb636; lab host `<cloud-host>`, boot_id 01ef7bf1-d7c3-428f-b267-d98f2b13ad88.

Base: `8b149444379c1631b3530505cfd0384bdab57d18` (15:02:26 UTC), the lab checkout's HEAD and its `origin/main`, the state on GitHub. The lab checkout's local `main` branch is stale at `bbe1f1c0d` (16 Dec) and is not the base.

Window: since 2026-12-18T09:12Z. The previous refresh (DOCS-REFRESH-20261218-0912, published as `db6166707` at 11:19 UTC) carried facts up to about 10:10 UTC, so the new facts are those after it.

## Sources of every new fact

| Fact | Source, check time (UTC) |
|---|---|
| #11425 opened 10:56:56 with the Bug report template, `bug:mid`; body: symptom, the three `breaks dependency` and `unable to satisfy dependency` lines, the `IgnorePkg` workaround with three packages, #282 open and targeting `main`, R4.3 needs the backport and a rebuilt package | JUDGE-QUEUE/done/ARCH-XORG26-20261218-issue.md; snapshot `QubesOS__qubes-issues__11425.json` (taken 15:17:25) |
| Workaround test results and the verbatim lines quoted in WORKAROUNDS section 26 | proofs/QubesOS__qubes-gui-agent-linux__archlinux-xorg-26-abi/README.md and logs/repro-and-workaround.log lines 19 to 21, logs/fresh-install.log lines 9 to 11, logs/ignorepkg-pacman-syu.log lines 7 to 9, logs/repro-and-workaround.log line 38 |
| R4.3 Arch repositories: newest qubes-vm-gui 4.3.21-1 (09 Sep 2026) in `current`, 4.3.20-1 and 4.3.21-1 in `current-testing` | archlinux.qubes-os.org r4.3 listings, 15:33 |
| qubes-gui-agent-linux#282: open, by besendorf, base `main`, updated 17 Dec 11:52 | GitHub API, 15:3x |
| #1048 opened 11:23:37 ("tests: check freeing grants another qube still maps", `bug:mid`), reply on #1438 at 11:26:52 | done/REV-1438-MARMAREK-INTEG-pr.md and -reply.md; snapshot |
| #1048 results: 7.3.9-1 failed in 5 of 5, 7.3.9-104 with the fix passed in 5 of 5, 6.18.66-2 failed in 5 of 5, one bare-metal Qubes OS 4.3.2 machine | proofs/QubesOS__qubes-core-admin__gnttab-deferred-integ-test/README.md table; REV-1438-MARMAREK-INTEG-20261218/STATUS |
| #1049 13:28:49, #1050 13:51:25, #1051 13:51:44 opened; #1049 body edited 13:48; #1046 body 13:54 and reply 14:11; #1047 revision 14:01 and replies 14:04 and 14:08; #1045 reply 12:35 | JUDGE-QUEUE/done notes |
| Each PR body links its proof folder: #1046 qubesd-startup, #1048 gnttab-deferred-integ-test, #1049 netvm-loop-walk, #1050 entry-points-once, #1051 domains-sort-key, #11425 archlinux-xorg-26-abi, #1438 gnttab-deferred-count | snapshot bodies, 15:17 |
| No merge or closure since 10:04; open 234 to 239; labels added by maintainers on #11423 (C: gui-domain, affects-4.3), #11424 (C: storage, affects-4.3, pr submitted), #11425 (C: Arch Linux, community template, P: default, needs diagnosis, affects-4.3) | submissions.md 10:04 against 14:05; snapshot 15:17 |
| Maintainer comments since 09:12: ben on #1045 (10:28), #1046 (10:14) and #1047 (inline, 10:30); all answered by 14:11; nothing newer | snapshot 15:17 |
| Input-diversion audit: window managers and dom0 tools verified by a second family, two `bug:low` findings, no security issue; GUI daemon and Xorg findings not verified (provider filters) | docs/audits/input-diversion-2026-12-18.md; STATUS of EXP-INPUT-DIV-GUID-20261218-ver, -GUID-ASTRA-20261218 and -XORG-X11-20261218-ver; FINDINGS-INPUT-DIV-20261218/SUMMARY.md |
| Forum Thunderbird-freeze verification asks for changes before anything is published | FORUM-TB-FREEZE-20261218-ver/SUMMARY.md; nothing public, no page change |
| R4.3 dom0 `current`: xen-hypervisor 4.19.6-7, qubes-gui-daemon 4.3.20, kernel 6.18.64-1, kernel-612 6.12.118-1; none of 4.19.6-8/-9, GUI 4.3.21, 6.18.66-2, 7.3.7-2, 6.12.120-2, qubes-db 4.3.4, qubes-core-dom0 4.3.55 | yum.qubes-os.org listings, 15:26 |
| qubes-secpack `main` = `32b11ee0` (QSB-132: sign); newest XSA on xenbits is XSA-552 | `git ls-remote`, xenbits.xen.org/xsa/, 15:2x |
| linuxboot/heads#2295: open draft; the only new review is by `coderabbitai[bot]` at 11:27 | GitHub API, 15:3x |

## Checks

- Base comparison (`base/` worktree at the base commit): no changed file gains a render or style finding. proofs/README.md goes from 68 to 53 style failures; its table-width error was on the base.
- Push gate `verification/maintainer-triage/check_index.py`: PASS on the base (88 linked issues, 7698 local links) and with the patch (89, 7701).
- Renders: full pages before and after for all 9 files; close-ups of the README entry, WORKAROUNDS section 26 with the contents table, and the proof index rows, in light and dark at desktop and phone width. The phone view of section 26 led to naming `breaks dependency` before its code block. All after-renders were made again from the final tree at 16:00 UTC.
- Council: prose rounds 1, 2 and 3 clean (GPT 6.3 Astra, cut and reader); answers in each round's RESPONSES.md. docs.patch (sha256 `790c9d148249b3019dba...`) is byte for byte the round-3 input and equals `git diff` of the clone.
- Apply check at 16:06 UTC: the lab tracker's HEAD and `origin/main` were `3cff468d4` (one data-mirror commit after the base, touching none of the 9 files). `git apply --check` passes there; applied, the push gate gives PASS (89 linked issues, 7701 local links) and `pytest -q test_index.py` 14 passed. The temporary worktree and ref were removed.
- err.log of the lane holds only the harness's memory-reflection sandbox warning and a thread-wake notice; neither affects the work.

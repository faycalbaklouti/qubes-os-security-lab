# DOCS-REFRESH-20261219-0920: notes

skills loaded: qubes-description-quality clear-human-communication qubes-code-quality qubes-submission-council 2026-12-19T09:23Z. No context compaction so far.

Model of this session: Claude Opus 5.5 (`PI_MODEL=claude-opus-5-5`, provider ai-gateway-anthropic; family.note 09:20:49Z: the writer gate moved the lane from Fable 5.2 to Opus 5.5).

Host check: aws2 hostname qubes-lab-aws2, boot_id e8ad5338-df7d-4ce8-b79d-67546ebeb636; lab host boot_id 01ef7bf1-d7c3-428f-b267-d98f2b13ad88.

Base: `b9d37b1b38216b11cf56d4d6a70f76bb49d26299` (09:19:53 UTC, "docs: refresh the list of submissions"), the lab checkout's HEAD and its `origin/main` (its local `main` branch is stale and was not used).

Window: since 2026-12-19T03:17Z. The previous refresh (DOCS-REFRESH-20261219-0317, published as `d206d5b5d` at 04:18 UTC) carried facts up to about 03:55 UTC; UPSTREAM-STATUS.md names its GitHub check as 02:52 UTC (that lane's snapshot).

## Sources of every new fact (checked 19 December, 09:21 to 09:40 UTC)

| Fact | Source, check time (UTC) |
|---|---|
| valpackett on qubes-issues#11422, 2026-12-19T03:44:16Z: "That patch is probably not going anywhere (as gntdev-dmabuf also requires PVH dom0). I'll make sure to drop it from the branch to avoid further attention." Earlier: marmarek "FYI @valpackett" (18 Dec 22:11:04Z). No other comment since. Issue still open, labels C: other, P: default, needs diagnosis | GITHUB-SNAPSHOT taken 09:13:33Z (issue11422.py prints body and all comments) |
| The code #11422 reports is commit `625da9654a88` "xen/privcmd: fix ioeventfd crash under PV domain" on the QubesOS/linux-next `qubes-dev` branch, authored by Val Packett <val@invisiblethingslab.com>, GitHub login valpackett | issue body (snapshot); anonymous GitHub API `GET /repos/QubesOS/linux-next/commits/625da9654a88`, 09:3x |
| ben-grande approved qubes-core-admin #1046 (04:02:55Z), #1049 (04:04:54Z), #1050 (04:06:40Z), #1051 (04:13:44Z): "Changes seems correct. I'd batch the optimization calls to an openqa run nonetheless." All four still open | snapshot 09:13:33Z |
| #1047 (draft, perf:low): ben's review 03:41Z ("Cache the result."), comments 04:53Z, 05:00Z, 05:05Z (squash, cache table, Fixes for qubes-issues#10569 and #9902); our revisions R2 04:42Z (head b66215b56013) and R3 07:44Z (head 6685ba96df75, same tree 2cd663345232), reply 04:45Z, comment 07:50Z; proofs 1047-virt-mode-cache and 1047-first-listing published (tracker aa2b1991d, 5712a9cb8, 6154335b4) | JUDGE-QUEUE/done/REV-1047-BEN-R2-*, REV-1047-BEN-R3-*; snapshot |
| rust-vmm#1 rebased: signed head 24561f8863cd (tree 39d6c238565b), body set, 04:14Z; still a draft | JUDGE-QUEUE/done/REBASE-RUSTVMM1-20261219-PR-1.md; snapshot (isDraft) |
| Reply to ben on #1051, 05:03Z | JUDGE-QUEUE/done/REPLY-1051-BEN-20261219-sk2.md |
| openQA build 202612190520-devel (17 PRs incl. #541, #543, #705, qubes-gui-agent-linux#280, qubes-mgmt-salt#50): qubesos-bot comment 07:37-07:38Z ends "Installing updates failed, skipping the report!"; labels still openqa-pending | snapshot |
| No state change of any issue or PR we opened between 01:18 and 09:19 UTC (no item moved between the Open, Merged and Closed tables) | `git diff 57fbf4e70 b9d37b1b3 -- docs/submissions.md` |
| No new activity after 02:52Z on any GitHub item linked from README.md, UPSTREAM-STATUS.md, WORKAROUNDS.md or the coverage page (202 items), except #11422, #543, #705 and qubes-mgmt-salt#50 (openQA comment) | activity.py: 132 items by snapshot updatedAt; closed_act.py: 49 merged or closed items of ours by submissions.md (newest activity 00:32); api_other.py: 21 other items by anonymous API (newest update qubes-gui-agent-linux#282 at 01:50Z) |
| Unchanged: R4.3 dom0 `current` has Xen 4.19.6-7, `qubes-gui-daemon` 4.3.20, kernel-latest 7.3.5-1, kernel-612 6.12.118-1, `python3-qubesadmin` 4.3.36, `qubes-db` 4.3.3, `qubes-core-dom0` 4.3.53; `current-testing` has Xen 4.19.6-8 and -9, `qubes-gui-daemon` 4.3.21, kernel-latest 7.3.7-2 and 7.3.9-1, kernel-612 6.12.120-2 and 6.12.122-1, `python3-qubesadmin` 4.3.36, `qubes-db` 4.3.4, `qubes-core-dom0` 4.3.55; `security-testing` has kernel 6.18.66-2, kernel-612 6.12.120-2, kernel-latest 7.3.7-2; qubes-secpack `main` is `32b11ee0` (QSB-132); newest XSA is XSA-552 | yum.qubes-os.org listings (pkg.sh, pkg2.sh), `git ls-remote`, xenbits.xen.org/xsa/, 09:23 to 09:31 |
| Unchanged: qubes-core-admin-client `release4.3` `57a4b6c` (version 4.3.36), `main` `eef200f`; qubes-core-admin-linux `release4.3` `261db2ec539d` (no backport of #254); qubes-core-admin `release4.3` newest version commit `d092db8` "version 4.3.55" of 12 December | `git ls-remote` and shallow fetches, 09:3x |
| No EXP-* or *-ver lane STATUS or SUMMARY.md changed since 03:17Z on either host; no new retraction; no held/ note | `find -newermt` on both hosts, 09:24 |

## Checks (final tree, after council round 3)

- Base comparison (style-check `--kind issue` and render `--check` of both files before any edit, diffed finding by finding with line numbers ignored): neither file gains or loses a finding. README.md 0 failures, 4 warnings, 0 render errors, 12 render warnings, on base and after; UPSTREAM-STATUS.md 0/1 and 0/0 on both.
- Counts (counts.py over the final tree): every subsection heading of UPSTREAM-STATUS.md matches its bullets; the states add up to 104; the table gives 12, 4, 18, 15, 52 and 3.
- Push gate `verification/maintainer-triage/check_index.py`: "PASS: 89 linked issues (including log-only #9084), 7737 local review links present, GUI fix coverage truthful". `pytest -q test_index.py`: 14 passed.
- Added lines: no lab host, IP address, instance ID or internal lane or item name.
- The comment checker flagged `work/crop.py`: its only flagged line is the shebang of the script copied from the previous refresh, which selects the render venv's Python; it stays.
- Council: prose rounds 1, 2 and 3 clean (GPT 6.3 Astra, cut and reader); answers in each round's RESPONSES.md. docs.patch (sha256 `44ae3cc4cd2f18cd42952b6974a067765e5902ed392c50cf4a44d3f5d649827a`) is byte for byte the round-3 input (`cmp`) and equals `git diff` of the clone.
- Apply check: `git apply --check` passes on the lab tracker's HEAD `a6416f464` (09:30:57 UTC, "work: mirror lab working data (1 paths changed)"), which changes neither file.
- Last look, 09:45 UTC (anonymous API): #11422 unchanged (open, two comments, the last valpackett's of 03:44:16 UTC); `qubes-dev` head still `3d13cb0c61f3`.

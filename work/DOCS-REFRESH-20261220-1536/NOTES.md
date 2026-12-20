# DOCS-REFRESH-20261220-1536: notes

skills loaded: clear-human-communication qubes-description-quality qubes-submission-council 2026-12-20T15:38Z. No context compaction so far. qubes-code-quality doesn't apply: this lane writes no code and no commit message.

Model of this session: Claude Opus 5.5 (PI_PROVIDER=anthropic, PI_MODEL=claude-opus-5-5). family.note 15:37:06Z: the writer gate moved the lane from Fable 5.2 to Opus 5.5.

Host check: aws2 is `qubes-lab-aws2`, boot_id e8ad5338-df7d-4ce8-b79d-67546ebeb636. The lab host (`ssh aws`) has boot_id 01ef7bf1-d7c3-428f-b267-d98f2b13ad88.

Base: `6104d105d20eb0f0135f3d1e0b9937eb7bd823d3` (20 December 15:29:43 UTC, "work: mirror lab working data (7 paths changed)"). It is the lab checkout's HEAD and its `origin/main` at 15:38 UTC.

Window: after 2026-12-20T09:33Z. The previous refresh (DOCS-REFRESH-20261220-0933) checked its facts up to 10:21 UTC and was published as `e91767162` at 10:29 UTC.

## Sources (checked 20 December, about 15:38 to 15:58 UTC)

| Fact | Source, check time (UTC) |
|---|---|
| Tracker commits after 09:30 UTC: the previous refresh `e91767162` (10:29), `docs: refresh the list of submissions` `b56e9b6c8` (14:42), and eight `work/` mirrors (`eeaf20ec6`, `07507604f`, `3155cde1f`, `2ee8163a7`, `0ce0f1746`, `8a12630d9`, `9e42fddd3`, `6104d105d`): the snapshot, the upstream delta of 14:40Z and the previous lane's files. No proof folder was added or changed | `git log --since=2026-12-20T09:30:00Z --name-status` on the lab tracker, 15:39 |
| docs/submissions.md, `cc2f96360` to `b56e9b6c8`: the only change is the last activity of QubesOS/qubes-core-qrexec#263, 2026-12-16 19:02 to 2026-12-20 14:32 (and the "List as of" time) | `git diff b56e9b6c8^ b56e9b6c8`, 15:40 |
| JUDGE-QUEUE: no file in any folder (items, claimed, done, held, parked, prejudge, verdicts and the rest) changed after 09:33 UTC. The items that name #263, #712, fwupd/fwupd#11617 or #1047 are all older | `find -newermt '2026-12-20 09:33:00'` and `grep -r`, 15:41 and 15:57 |
| Lane verdicts: no STATUS or SUMMARY.md changed after 09:33 UTC on either host, apart from the previous docs lane | `find -maxdepth 2 -newermt` on both hosts, 15:43 |
| GitHub snapshot of 15:05:14Z against 08:41:02Z: the same 230 open items. Only #263 changed `updatedAt` (2026-12-16T19:02:05Z to 2026-12-20T14:32:41Z). Six other files changed only GitHub's `mergeable` value (qubes-core-qrexec#256, #257, #259, #262, qubes-gui-agent-linux#280, BawdyAnarchist/quBSD#14), and fwupd/fwupd#11617 and arkenoi/qubes-win-idd-driver#11 flipped it and back | `work/GITHUB-SNAPSHOT/` at `74b366cb8` and `6104d105d`, field by field, 15:42 |
| #263: review by marmarek (MEMBER), state `CHANGES_REQUESTED`, submitted 2026-12-20T14:32:41Z, empty body, one inline comment at 14:32:13Z on `qrexec/policy/parser.py` line 849: "`self.target` as in the non-remote case?" (pullrequestreview-6430709835, discussion_r4993427594). The pull request is open, not a draft, head `b21d985c1471`, no labels | snapshot file `QubesOS__qubes-core-qrexec__263.json`, 15:42 |
| Line 849 is the only line the fix changes in `parser.py`: `service = f"{transport_rpc}+{target_info['name']}+{request.service}"` (was `request.target`) | snapshot file `QubesOS__qubes-core-qrexec__263.diff`, 15:45 |
| GitHub, everything that involves the account and changed after 09:30 UTC: #263 (14:32:41Z) and boykopovar/AnyPS5#28132 (14:27:49Z, the separate graphics project). So QubesOS/qubes-core-admin#1013 had no activity after 09:30 UTC | anonymous search `involves:faycalbaklouti updated:>=2026-12-20T09:30:00Z`, 15:44 and 15:53:04 |
| Upstream delta of 14:40Z: none of the 263 tracked repositories moved (0 new commits, status `ok` on every row). The delta of 08:40Z had sdwdate only | `work/UPSTREAM-DELTA/20261220T1440Z/delta.tsv`, 15:45 |
| Kicksecure/sdwdate `master` is still `631d765a8027`; the newest tag is still `29.7-1` | `git ls-remote`, 15:47:38 |
| No upload after 09:33 UTC to R4.3 dom0 `current` (newest 10 December 21:17), `current-testing` and `security-testing` (newest 17 December 14:04), `templates-community-testing`, `templates-itl` or `templates-itl-testing`. Versions as at the previous refresh (Xen 4.19.6-7 in `current`, 4.19.6-8 and -9 in `current-testing`; `qubes-core-dom0` 4.3.53 and 4.3.55). The newest Arch Linux template is still `4.3.0-202608190001`. The R4.4 dom0 `current-testing` listing answered 404 | yum.qubes-os.org listings (`work/dates.py`, `work/pkg.sh`), 15:44 |
| qubes-secpack `main` is still `32b11ee0eeb1` (QSB-132); the newest XSA is still XSA-552 | `git ls-remote`; xenbits.xen.org/xsa/, 15:44 |
| Forum thread 44428: 197 posts. One new post since the previous refresh: #206 at 14:05:58Z by a community member (not staff), a reply to the user's post #173 that names no finding | forum.qubes-os.org JSON, 15:58 |
| Not checked: mailing-list archives and the audit's mail, which this lane can't read | |

## Pages read for possible staleness

- Every page that names #263 (`git grep` outside `work/`, `ops/` and docs/submissions.md): README.md (section 1c row, the 14 December entry, section 2 row), advisory 20, the folder 02 index, the upstream-status page, WORKAROUNDS.md section 25.4, proofs/README.md, and the proof READMEs `QubesOS__qubes-core-qrexec__263`, `QubesOS__qubes-core-qrexec__263-v3`, `QubesOS__qubes-core-qrexec__remotevm-transport-target` and `advisory-20-remotevm-dispvm-live-verdicts`.
- Not changed, with the reason: the section 1c row (that table marks only merged or closed states); the 14 December entry (a dated record); proofs/README.md (no state); the four proof READMEs (no "no review" claim; their "open ... on 18 December" lines are dated and still true, and the pull request links a pinned permalink of `QubesOS__qubes-core-qrexec__263-v3`, commit `135db2a4`); README line 13, "Issue and PR status checked 19 December 2026" (still true as written).
- The README's "Recent changes" had no 20 December entry. The 19 December entry records maintainer reactions of the same kind: marmarek's review of #712 and hughsie's reply on fwupd/fwupd#11617. README row 207 already writes "(open, changes requested)" for #712.

## Decisions

See PLAN.md (option D).

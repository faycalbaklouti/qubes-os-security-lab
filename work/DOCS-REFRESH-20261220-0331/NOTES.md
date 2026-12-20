# DOCS-REFRESH-20261220-0331: notes

skills loaded: clear-human-communication qubes-description-quality qubes-submission-council 2026-12-20T03:33Z. No context compaction so far. qubes-code-quality was not needed: this lane wrote no code and no commit message.

Model of this session: Claude Opus 5.5 (PI_PROVIDER=anthropic, PI_MODEL=claude-opus-5-5; family.note 03:31:11Z: the writer gate moved the lane from Fable 5.2 to Opus 5.5).

Host check: aws2 is `qubes-lab-aws2`, boot_id e8ad5338-df7d-4ce8-b79d-67546ebeb636; the lab host (`ssh aws`) has boot_id 01ef7bf1-d7c3-428f-b267-d98f2b13ad88.

Base: `73061a319b079834f990075da2816a31fc7d2a87` (20 December 02:47:47 UTC, "work: mirror lab working data (2 paths changed)"), the lab checkout's HEAD and its `origin/main`. Between the previous refresh's published commit `ebd92edbc` (19 December 22:19:00 UTC) and this base, the only change outside `work/` is the submissions list (`cc2f96360`).

Window: since 2026-12-19T21:28Z. The previous refresh (DOCS-REFRESH-20261219-2128) carried facts up to about 22:10 UTC.

## Sources (checked 20 December, about 03:35 to 03:50 UTC)

| Fact | Source, check time (UTC) |
|---|---|
| Tracker commits after 21:28 UTC: `ebd92edbc` (the previous refresh), `cc2f96360` (submissions list, 22:40:48), and `work/` mirrors only (`d37f2ebe5`, `bdd74bf02`, `62312a6ba`, `5d07bee75`, `13d626362`, `73061a319`: the snapshot index, the upstream delta of 02:39Z and the previous lane's council files). No proof folder was added | `git log --since=2026-12-19T21:28:00Z --name-status` on the lab tracker, about 03:36 |
| docs/submissions.md, `f273bf1dd` (18:40 UTC) to `cc2f96360` (22:40 UTC): the "List as of" line, and QubesOS/qubes-issues#11425 moved to the top of the open table with last activity 2026-12-19 20:29. Counts unchanged: 230 open, 30 merged, 67 closed, 327 in all. No later run changed the file | `git diff f273bf1dd cc2f96360 -- docs/submissions.md`, about 03:37 |
| GitHub, everything that involves the account and changed after 21:30 UTC: one item, boykopovar/AnyPS5#28132 (updated 03:13:55Z), in the separate graphics project that the submissions list excludes | anonymous search `involves:faycalbaklouti updated:>=2026-12-19T21:30:00Z`, about 03:38 and again at 03:48 |
| GitHub snapshot of 03:23:04Z: 230 open items; the newest `updatedAt` is 2026-12-19T20:29:53Z (#11425), so no open item of ours changed in the window | `GITHUB-SNAPSHOT/INDEX.json`, about 03:37 |
| Still unanswered by us, the maintainer spoke last: marmarek on QubesOS/qubes-core-agent-linux#712 (inline 17:55:52Z, review CHANGES_REQUESTED 18:06:31Z); hughsie on fwupd/fwupd#11617 (15:23:37Z); ben-grande on QubesOS/qubes-core-admin#1047 (13:44:11Z, after our comment of 07:50:30Z) | snapshot files of 03:23:04Z, about 03:50 |
| No lane works on them: no lane dir for #712, #11617 or #1047 changed after 21:28 UTC on either host. The newest #1047 lane, REV-1047-BEN-R3-20261219, answered ben-grande's earlier comments at 07:50 UTC | `find -newermt` on both hosts; JUDGE-QUEUE listings, about 03:50 |
| JUDGE-QUEUE: no file in any of its folders changed after 21:28 UTC. The newest files are `items/REV-1047-BEN-R3-pr1047-revision.json` (19 December 07:35:59) and `done/REV-1047-BEN-R3-comment.md` (07:50:31) | `find -newermt '2026-12-19 21:28:00'` and `ls -t` per folder, about 03:37 and 03:40 |
| Lane verdicts: no STATUS or SUMMARY.md changed after 21:28 UTC on either host, apart from the previous docs lane (22:14 to 22:15 UTC). No EXP or verification lane finished, and nothing was retracted | `find -maxdepth 2 -newermt` on both hosts, about 03:37 |
| Nothing else on the lab host changed after 21:28 UTC outside the previous docs lane, COUNCIL, UPSTREAM-DELTA and GITHUB-SNAPSHOT | `find R -mindepth 1 -maxdepth 2 -newermt`, about 03:44 |
| Upstream default branches: the delta of 02:39Z (20:39Z to 02:39Z) shows 0 new commits in all 263 tracked repositories, status `ok` everywhere | `UPSTREAM-DELTA/20261220T0239Z/delta.tsv`, about 03:38 |
| Branch heads at about 03:40 match the delta: qubes-core-agent-linux `main` `df0029e443cf` (`release4.3` `e1cf5585c031`), qubes-builder-archlinux `main` `15378956eba9`, qubes-doc `main` `5f9dcc779e27`, qubes-gui-agent-linux `main` `2ff799ab8542` and `release4.3` `a7528d157abe`, qubes-core-admin `main` `fb2b66d8a11b`, qubes-core-admin-client `main` `eef200fd55e2`, qubes-mgmt-salt `main` `f3619c8a669c`, qubes-core-qrexec `main` `af105736920a`, qubes-linux-kernel `main` `869282ab7274`, qubes-app-linux-split-ssh `main` `b7082e9c22cf` | `git ls-remote`, about 03:40 |
| Unchanged from the previous refresh: R4.3 dom0 `current` has Xen 4.19.6-7, `qubes-gui-daemon` 4.3.20, kernel-latest 7.3.5-1, kernel-612 6.12.118-1, `qubes-db` 4.3.3, `qubes-core-dom0` 4.3.53, `python3-qubesadmin` 4.3.36; `current-testing` has Xen 4.19.6-8 and -9, `qubes-gui-daemon` 4.3.21, kernel-latest 7.3.7-2 and 7.3.9-1, kernel-612 6.12.120-2 and 6.12.122-1, `qubes-db` 4.3.4, `qubes-core-dom0` 4.3.55 | yum.qubes-os.org listings (`pkg.sh`), about 03:40 |
| No package was uploaded after 21:28 UTC to R4.3 dom0 `current` (newest 10 December 21:17), `current-testing` or `security-testing` (newest 17 December 14:04), or to `templates-community-testing`, `templates-itl` and `templates-itl-testing` | directory dates of the listings (`dates.py`), about 03:42 |
| Arch Linux template: the newest R4.3 package is still `qubes-template-archlinux-4.3.0-202608190001` in `templates-community-testing`; `templates-community` has no Arch package. So no template built with QubesOS/qubes-builder-archlinux#83 is published | the same listings, about 03:40 |
| Bulletins: qubes-secpack `main` is still `32b11ee0eeb1` (QSB-132); the newest XSA is still XSA-552; the newest commit on Xen `staging` is from 18 December 16:00:28 -0800 (19 December 00:00:28 UTC), and none of the last 60 names the account | `git ls-remote`; xenbits.xen.org/xsa/; `git fetch --depth` of the GitHub mirror of xen.git, about 03:47 |
| QubesOS/qubes-issues#11425: Arch's xorg-server is still 26.1.0-4 (last update 18 December 01:36:53Z) with X-ABI-EXTENSION_VERSION=11.0, X-ABI-VIDEODRV_VERSION=28.0, X-ABI-XINPUT_VERSION=26.0; xf86-video-dummy 0.4.1-4. besendorf's "This is fixed upstream now" (19 December 20:29:53Z) is still unverified | archlinux.org package JSON, about 03:40 |
| "Fix merged, not released" rows of the upstream-status page: `release4.3` of qubes-core-admin-linux is still `261db2e` ("version 4.3.26", 6 November), of qubes-anaconda-addon `d19b7de` ("version 4.3.4", 10 September) and of qubes-core-admin-client `57a4b6c` ("version 4.3.36", 16 November), and no new R4.3 package appeared | lab clones in /srv/qubes-lab/repos and `git ls-remote`, about 03:45 |
| Wyng (Codeberg, tasket/wyng-backup): the newest tag is still `v0.8.1` (tag of 31 May 2026 22:27:18 -0400; `v0.9alpha2` was tagged at 22:14:51 the same evening). The fix commits `736a4b1654` and `b0e1597237` are in no tag, so "No release carries it yet" holds. Both are on `main` (head `f1e33ad`, 13 December), `08beta` and `fix08`. `09alpha` holds `a257842`, a cherry-pick of `736a4b1654`, and no commit with the subject of `b0e1597237`. `08beta` gained one commit in the window (`6e77164`, 20 December 02:08 UTC, "Fix None subscript error in get_configs_remote"), which no page tracks | `git clone --filter=blob:none` from Codeberg, about 03:46 |
| Chris Laprise (tasket) on Codeberg issue 311: 11 December, "This change will land in the '08beta' by tomorrow and will be released as main next week if there are no pointed objections."; 13 December, "Patches have been pushed to 08beta and 09alpha." The issue was closed on 13 December 21:56:14 +0100 | Codeberg API, issue 311 and its comments, about 03:47 |
| QubesOS/qubes-issues#11422: `625da9654a88` is still an ancestor of `qubes-dev` (head `3d13cb0c61f3`, unchanged in every delta of 19 and 20 December), so "The patch is still on the branch." holds | lab clone of QubesOS/linux-next, about 03:43 |
| Forum thread 44428: 193 posts, the last at 19 December 18:44:31Z, before the window | forum.qubes-os.org `/t/44428.json`, about 03:45 |
| Not checked: mail and private reports. This lane can't read the audit's inbox, as in the previous refreshes | - |

## Pages read for possible staleness

- README.md: section 1 intro ("Issue and PR status checked 19 December 2026") and the ranked row of the Arch key (line 207), which names the bare-metal run and gives #83 as "merged on 19 Dec 2026, not yet in a published template" and #712 as "open, changes requested". All still true.
- advisories/UPSTREAM-STATUS.md: opening (check times), state table, the four "fix merged, not released" rows, the #11422 row. All still true.
- advisories/02-outside-threat-model-worth-fixing/README.md row 1 and advisory 53 (lead and status table): still true; the lead and row 1 leave out the bare-metal run (follow-ups in SUMMARY.md).
- advisories/WORKAROUNDS.md §20 (names the bare-metal run and the plain-KVM runs) and the #11425 section: still true.

## Last look before delivery

- GitHub search at 03:48 UTC: the same single graphics-project item.
- Lab tracker HEAD and `origin/main`: still `73061a319` at 03:48:31 UTC.
- `git status --porcelain` of the clone: empty, so docs.patch is empty.

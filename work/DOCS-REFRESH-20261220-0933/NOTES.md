# DOCS-REFRESH-20261220-0933: notes

skills loaded: qubes-description-quality clear-human-communication qubes-code-quality qubes-submission-council 2026-12-20T09:35Z. No context compaction so far. qubes-code-quality applies only in part: this lane writes no code and no commit message.

Model of this session: Claude Opus 5.5 (PI_PROVIDER=anthropic, PI_MODEL=claude-opus-5-5). family.note 09:33:27Z: the writer gate moved the lane from Fable 5.2 to Opus 5.5.

Host check: aws2 is `qubes-lab-aws2`, boot_id e8ad5338-df7d-4ce8-b79d-67546ebeb636. The lab host (`ssh aws`) has boot_id 01ef7bf1-d7c3-428f-b267-d98f2b13ad88.

Base: `74b366cb83ef9c43c60cf0930474b70327320066` (20 December 09:24:08 UTC, "work: mirror lab working data (2 paths changed)"). It is the lab checkout's HEAD and its `origin/main` at 09:36 UTC.

Window: after 2026-12-20T03:31Z. The previous refresh (DOCS-REFRESH-20261220-0331) checked its facts up to about 03:50 UTC and shipped an empty patch.

## Sources (checked 20 December, about 09:35 to 10:00 UTC)

| Fact | Source, check time (UTC) |
|---|---|
| Tracker commits after 03:31 UTC: six `work/` mirrors only (`72e8bcb32`, `d302ace15`, `12796ef00`, `aa064b735`, `d7bc29ac2`, `74b366cb8`): the snapshot index, the upstream delta of 08:40Z and the previous lane's files. No proof folder was added. docs/submissions.md is unchanged since `cc2f96360` (19 December 22:40 UTC) | `git log --since=2026-12-20T03:31:00Z --name-status` on the lab tracker, 09:36 |
| JUDGE-QUEUE: no file in any folder changed after 03:31 UTC | `find -newermt '2026-12-20 03:31:00'`, 09:36 |
| Lane verdicts: no STATUS or SUMMARY.md changed after 03:31 UTC on either host, apart from the previous docs lane | `find -newermt` on both hosts, 09:36 and 09:40 |
| GitHub snapshot of 08:41:02Z: the same 230 open items as the snapshot of 02:19:25Z, and no `updatedAt` or title changed. The newest is still QubesOS/qubes-issues#11425 at 2026-12-19T20:29:53Z | `INDEX.json`, compared with the copy in commit `73061a319`, 09:40 |
| GitHub, everything that involves the account and changed after 03:30 UTC: QubesOS/qubes-core-admin#1013 (06:32:44Z) and boykopovar/AnyPS5#28132 (07:03:35Z, the separate graphics project) | anonymous search `involves:faycalbaklouti updated:>=2026-12-20T03:30:00Z`, 09:40 and 09:53:28 |
| #1013 is Zrubi's pull request, open. Zrubi commented at 06:32:44Z: "I force-pushed a reworked version." On our point: "**4. Paranoid restore (@faycalbaklouti)** Not addressed in this update. The feature is read from the template when a disposable is created, so a restored template can carry it, as described. [...] If the maintainers tell me what they want here, I will add it." On the design: "The PR is now an extension only. `qubes/vm/dispvm.py`, `gen_disposable()` and `devices.py` are not changed, there is no new event, and the handler is registered for `DispVM` only." On non-disposables: "this PR stays disposable-only." The handler "only acts on disposables with `auto_cleanup`" | GitHub API, issue 1013 and its comments (comment 7881945837), 09:41 |
| The new head is `2a475361936f252ec6ede26245c0999537307b85` (commit dated 19 December 16:22:35 UTC). The codecov comment of 06:29:26Z names head `2a47536`. The PR body: "Named disposables are not changed." and "No change in core code." Our live runs and unit tests used head `b4f3f4ce` (proof README and defects record) | `pull/1013.patch` from patch-diff.githubusercontent.com, 09:41; tracker proof READMEs |
| ben-grande's reply of 15 December and marmarek's comment of 18 December are still the last maintainer comments on #1013 | the same comment list, 09:41 |
| sdwdate (Kicksecure/sdwdate): `master` moved from `8bc75a5fcfb5` to `631d765a8027`, a merge by Patrick Schleizer at 2026-12-20T03:24:34-05:00 (08:24:34 UTC) of ArrayBolt3's `trixie` branch, 33 new commits. `url_to_unixtime` now calls `requests.get(url, proxies=proxies, stream=True, allow_redirects=False)` (lines 119 to 124); before it was `requests.get(url, proxies=proxies)`. The change came with "Merge PR #19: stream and close HTTP responses in url_to_unixtime (unbounded-body memory-exhaustion fix)" (`b451817`, 1 December, "[Codex Security] A time source can exhaust memory with an unbounded HTTP body"). Kicksecure/sdwdate pull request 19 is an unrelated closed one ("Add new addresses"), so that number belongs to another repository | `UPSTREAM-DELTA/20261220T0840Z/delta.tsv`; lab clone `/srv/qubes-lab/repos/sdwdate` (`git log`, `git show`, `merge-base --is-ancestor`); GitHub API `pulls/19`, 09:45 to 09:50 |
| No sdwdate release has it: `git tag --contains b451817` is empty, the remote's newest tag is `29.7-1`, and `debian/changelog` on the new `master` still starts with `3:29.7-1` of 4 December | lab clone, 09:45; `git ls-remote --tags`, 09:58 |
| `master` of Kicksecure/sdwdate is still `631d765a8027c694c247765c777d57f79eb6a239` | `git ls-remote`, 09:50 |
| This audit never reported the sdwdate finding ("The other findings are not reported." in advisory 34; "sdwdate, qubes-whonix: Not reported" in the frontiers index) | tracker pages at the base |
| Whonix/onion-grater#15 and #16: open, `updatedAt` 16 December, no comments and no reviews | snapshot files of 08:41:02Z, 10:00 |
| Unchanged since the previous refresh: no upload after 03:31 UTC to R4.3 dom0 `current` (newest 10 December 21:17), `current-testing` and `security-testing` (newest 17 December 14:04), or to `templates-community-testing`, `templates-itl` and `templates-itl-testing`. Package versions as in the previous refresh (Xen 4.19.6-7 in `current`, 4.19.6-8 and -9 in `current-testing`; `qubes-core-dom0` 4.3.53 in `current`, 4.3.55 in `current-testing`). The newest Arch Linux template is still `4.3.0-202608190001` in `templates-community-testing` | yum.qubes-os.org listings (`work/dates.py`, `work/pkg.sh`), 09:50 |
| Unchanged: qubes-secpack `main` `32b11ee0eeb1` (QSB-132); newest XSA is XSA-552; Xen `staging` head `4d908c5` (19 December 00:00:28 UTC), and none of its last 40 commits names the account | `git ls-remote`; xenbits.xen.org/xsa/; shallow fetch of the GitHub mirror of xen.git, 09:50 and 10:00 |
| Unchanged branch heads: qubes-core-admin `main` `fb2b66d8a11b` and `release4.3` `d092db8bd99f`; qubes-core-admin-client `eef200fd55e2` and `57a4b6c6baff`; qubes-core-agent-linux `df0029e443cf` and `e1cf5585c031`; qubes-builder-archlinux `15378956eba9`; qubes-gui-agent-linux `2ff799ab8542` and `a7528d157abe`; qubes-core-admin-linux `release4.3` `261db2ec539d`; qubes-anaconda-addon `release4.3` `d19b7de1a14d`; qubes-linux-kernel `869282ab7274`; qubes-doc `5f9dcc779e27`. The upstream delta of 08:40Z shows sdwdate as the only one of the tracked repositories that moved | `git ls-remote`, 09:50; delta.tsv |
| QubesOS/qubes-issues#11425: Arch's xorg-server is still 26.1.0-4 (last update 18 December 01:36:53Z) | archlinux.org package JSON, 09:50 |
| QubesOS/qubes-issues#11422: `qubes-dev` of QubesOS/linux-next is still `3d13cb0c61f3` | `git ls-remote`, 09:50 |
| Wyng: the newest tag is still `v0.8.1`; `main` is still `f1e33ad6eb` (13 December). `08beta` and `fix08` are at `6e77164a08` (20 December 02:08 UTC) and `09wip` at `d3159c4cae` (01:58 UTC), both before the window | Codeberg API, 09:50 |
| Forum thread 44428: 196 posts, the last at 07:27:25Z. The three posts after the previous check (#203 to #205, 07:09 to 07:27 UTC) are by community members, about AI vendor programs and models, and name no finding | forum.qubes-os.org JSON, 09:50 |
| The frontiers patch index, every row on 20 December: qubes-issues#11359 (`P: default`), qubes-core-admin-linux#251, qubes-issues#11394, #11380, #11381, qubes-video-companion#48 and #49, Whonix/onion-grater#15 and #16, qubes-issues#11355 (`P: minor`), qubes-notification-proxy#24 and qubes-issues#11395 (`P: minor`, no pull request) are open with the labels the page names and no `updatedAt` after 16 December. qubes-issues#11360 is closed (10 December) with its `r4.3-*-stable` labels. qubes-fwupd#12 and fwupd/fwupd#11575 are merged | snapshot of 09:44:44Z, about 10:05; GitHub API, issue 11360, about 10:05 |
| Not checked: mailing-list archives (lore.kernel.org answered both hosts with a bot check) and the audit's mail, which this lane can't read | 09:50 |

## Pages read for possible staleness

- README.md: rank row 67 (still true: it names the open pull request and says released Qubes OS is not affected) and the Whonix row (it describes this audit's patch, and like its `anon-gw-anonymizer-config` `3:22.1-1` note it would name an upstream fix once a release has it). "Issue and PR status checked 19 December 2026" is still true as written.
- advisories/02-outside-threat-model-worth-fixing/README.md rows 67 and 34: still true, same reasons.
- proofs/QubesOS__qubes-core-admin__1013__sriov-pool-paranoid-restore/README.md: its first paragraph names the tested commit `b4f3f4ce`; advisory 67 carries the status.
- docs/audits/exp-u41-2026-12-14.md and docs/coverage-status-2026-12-18.md: dated records. The coverage page says "We will review new code when it lands: [...] the SR-IOV redesign in QubesOS/qubes-core-admin#1013". Whether the rework of 20 December is that redesign is for the orchestrator (follow-up in SUMMARY.md).
- advisories/WORKAROUNDS.md: no section for #1013 or sdwdate.

## Decisions

See PLAN.md (option B).

## Last look before delivery

- GitHub search `involves:faycalbaklouti updated:>=2026-12-20T09:50:00Z` at 10:21:16 UTC: no item.
- Kicksecure/sdwdate `master` at 10:21 UTC: still `631d765a8027`.
- Lab tracker HEAD and `origin/main` at 10:20:47 UTC: `eeaf20ec6` (a `work/` mirror); `git apply --check` of docs.patch passes there.
- `git status --porcelain` of the clone lists exactly the five files of FILES.txt.

# DOCS-REFRESH-20261219-2128: notes

skills loaded: clear-human-communication qubes-description-quality qubes-code-quality qubes-submission-council 2026-12-19T21:29Z. No context compaction so far.

Model of this session: Claude Opus 5.5 (PI_PROVIDER=anthropic, PI_MODEL=claude-opus-5-5; family.note 21:28:12Z: the writer gate moved the lane from Fable 5.2 to Opus 5.5).

Host check: aws2 hostname qubes-lab-aws2, boot_id e8ad5338-df7d-4ce8-b79d-67546ebeb636; lab host <cloud-host>, boot_id 01ef7bf1-d7c3-428f-b267-d98f2b13ad88.

Base: `5672ecd2b682b1c26427998c998cde4c7d98de71` (21:27:31 UTC, "work: mirror lab working data (2 paths changed)"), the lab checkout's HEAD and its `origin/main`.

Window: since 2026-12-19T15:25Z. The previous refresh (DOCS-REFRESH-20261219-1525, published as `3a7423e70` at 16:10:58 UTC) carried facts up to about 16:05 UTC.

## Sources of every new fact (checked 19 December, 21:30 to 21:47Z UTC)

| Fact | Source, check time (UTC) |
|---|---|
| QubesOS/qubes-builder-archlinux#83 (`sec:high`): marmarek (MEMBER) approved it at 18:15:34Z ("Approved as of 15378956eba95b37273347f8cc7c83a6d1956f3e") and merged it at 18:15:55Z. `merge_commit_sha` equals the head `15378956`; no comment on the pull request | anonymous API `pulls/83`, `pulls/83/reviews`, `issues/83/comments`, about 21:36 |
| qubes-builder-archlinux `main` moved from `02f6d3b47785` to `15378956eba9`, 1 new commit | UPSTREAM-DELTA/20261219T2039Z/delta.tsv on the lab host |
| No Arch Linux template built with the fix is published: the newest R4.3 `templates-community-testing` package is `qubes-template-archlinux-4.3.0-202608190001`; the R4.3 `templates-community` listing has no Arch package | yum.qubes-os.org/r4.3/templates-community-testing/rpm/ and templates-community/rpm/, about 21:45 |
| qubes-issues#11350 is still open; labels unchanged (P: major, security, C: Arch Linux, needs diagnosis, pr submitted, affects-4.3, community template); its timeline now shows #83 as merged | snapshot of 21:01:28Z |
| QubesOS/qubes-core-agent-linux#712 (`sec:high`): marmarek (MEMBER) review CHANGES_REQUESTED at 18:06:31Z, with one inline comment at 17:55:52Z on `archlinux/PKGBUILD.install`: "Why `--gpgdir`? The intention is to adjust keyring that pacman will use, regardless of its location, no?" No reply from us since | snapshot of 21:01:28Z |
| QubesOS/qubes-doc#1787 (`sec:low`): maiska (CONTRIBUTOR) closed it at 16:14:41Z, not merged on GitHub, with the comment "merged: https://github.com/QubesOS/qubes-doc/commit/5f9dcc779e2727161dbf01975b73a8cc25bcb80d and https://github.com/QubesOS/qubes-doc/commit/e27e3eb9b54ecf58980ef244977842cb0f34c1f3" | anonymous API `pulls/1787`, `issues/1787/comments`, `issues/1787/events`, about 21:36 |
| Both commits are "Merge PR 1787 Limit qubes.ConnectTCP examples to one port" by qubedmaiska, signed (verified), each changing the two policy lines of `user/security-in-qubes/firewall.rst` from `*` to `+444`. `e27e3eb9` is a merge whose parents are `9ff6f666e46d` and our head `d7a88f06d854`; `5f9dcc77` has one parent, `24a01d2c31e2` | anonymous API `commits/<sha>`, about 21:38 |
| qubes-doc `main` is `5f9dcc77` and `r4.3` is `e27e3eb9` | `git ls-remote`, about 21:39; delta.tsv: qubes-doc `main` 43dfee9c4592 -> 5f9dcc779e27 |
| doc.qubes-os.org shows the two rules with `+444` on /en/latest/ and /en/r4.3/ user/security-in-qubes/firewall.html | HTTPS fetch, about 21:44 |
| QubesOS/qubes-doc#1788 is still open, not a draft, last updated 16 December, no comments | snapshot of 21:01:28Z |
| QubesOS/qubes-core-admin#1045 (`bug:mid`): marmarek (MEMBER), 18:24:00Z: "Generally, I prefer minimal fix for stable branch, so this one looks okay, even if introduces a delay in this corner case (not a common one)." No page tracks the review state of #1045 | snapshot of 21:01:28Z; grep of README.md, advisories/, docs/, proofs/ |
| QubesOS/qubes-issues#11425 (`bug:mid`): besendorf (author association NONE, author of qubes-gui-agent-linux#282), 20:29:53Z: "This is fixed upstream now". Not verified: Arch's xorg-server is still 26.1.0-4 (last update 18 Dec 01:36Z) with provides X-ABI-EXTENSION_VERSION=11.0, X-ABI-VIDEODRV_VERSION=28.0, X-ABI-XINPUT_VERSION=26.0; #282 is open (updated 01:50Z); qubes-gui-agent-linux `release4.3` is still `a7528d157abe` and `main` `2ff799ab8542` | snapshot; archlinux.org package JSON, about 21:44; anonymous API `pulls/282`; `git ls-remote` |
| QubesOS/qubes-core-admin#1048: only a codecov[bot] comment (18:28:11Z) | snapshot |
| qubes-mgmt-salt#50, qubes-gui-agent-linux#280, qubes-core-agent-linux#705, qubes-core-admin-client#543 and #541: updated about 18:01Z, no new comment or review, label still `openqa-pending` | snapshot |
| qubes-core-admin#921 (ben-grande's own draft): updated 20:14:56Z; no page links it | GitHub search |
| Everything on GitHub that involves the account and changed after 15:25 UTC: the 12 items above (#11425, #921, #1048, #1045, #83, #712, #50, #280, #705, #543, #541, #1787) | GitHub search `involves:faycalbaklouti updated:>=2026-12-19T15:25:00Z`, about 21:37 |
| Still unanswered by us: hughsie on fwupd/fwupd#11617 (15:23:37Z), ben-grande on qubes-core-admin#1047 (13:44:11Z), marmarek on #712 (18:06:31Z) | snapshot of 21:01:28Z |
| docs/submissions.md regenerated at 18:40 UTC (`f273bf1dd`): 230 open, 30 merged, 67 closed; #83 moved to Merged, #1787 to Closed ("not merged") | `git diff b9d37b1b3 f273bf1dd` on the lab tracker |
| No file in JUDGE-QUEUE (items, claimed, done, held, held-archive, held-released, parked, prejudge, verdicts) changed after 15:25 UTC | `find -newermt` on the lab host, 21:30 |
| STATUS or SUMMARY.md changed after 15:25 UTC: only DOCS-REFRESH-20261219-1525, on both hosts. No EXP or verification lane, no retraction | `find -newermt` on both hosts, 21:30 |
| Tracker commits after 15:25 UTC: `3a7423e70` (the previous refresh), `f273bf1dd` (submissions list) and `work/` mirrors. No new proof folder | `git log --since --name-status`, 21:30 |
| Unchanged: R4.3 dom0 `current` has Xen 4.19.6-7, `qubes-gui-daemon` 4.3.20, kernel-latest 7.3.5-1, kernel-612 6.12.118-1, `qubes-db` 4.3.3, `qubes-core-dom0` 4.3.53, `python3-qubesadmin` 4.3.36; `current-testing` has Xen 4.19.6-8 and -9, `qubes-gui-daemon` 4.3.21, kernel-latest 7.3.7-2 and 7.3.9-1, kernel-612 6.12.120-2 and 6.12.122-1, `qubes-db` 4.3.4, `qubes-core-dom0` 4.3.55; qubes-secpack `main` is `32b11ee0` (QSB-132); newest XSA is XSA-552 | yum.qubes-os.org listings (pkg.sh), `git ls-remote`, xenbits.xen.org/xsa/, about 21:47 |

## Base checks (before any edit)

| File | style-check (failures/warnings) | render `--check` (errors/warnings) |
|---|---|---|
| README.md | 0/4 | 0/12 |
| advisories/UPSTREAM-STATUS.md | 0/1 | 0/0 |
| advisories/WORKAROUNDS.md | 0/2 | 0/8 |
| advisories/02-outside-threat-model-worth-fixing/README.md | 0/0 | 0/12 |
| advisories/02-outside-threat-model-worth-fixing/53-HIGH-OPTIN-...md | 0/78 | 0/1 |
| proofs/QubesOS__qubes-doc__security-pages-4.3.2/README.md | 0/1 | 0/1 |
| proofs/QubesOS__qubes-doc__connecttcp-single-port/README.md | 0/4 | 0/0 |

## Last look before delivery (22:05 to 22:11 UTC)

- GitHub search `involves:faycalbaklouti updated:>=2026-12-19T21:30:00Z` at 22:09:52Z: no item.
- No JUDGE-QUEUE file changed after 21:30 UTC. The GitHub snapshot was refreshed at 22:05:00Z.
- The lab tracker's HEAD and `origin/main` moved to `d37f2ebe5` (22:07:18 UTC, "work: mirror lab working data (1 paths changed)"). Between the base `5672ecd2b` and it only `work/COUNCIL/DOCS-REFRESH-20261219-2128/round-1/` files changed, so docs.patch can't conflict.

## Checks (final tree)

- style-check `--kind issue` and render `--check` on each file, compared finding by finding with line numbers ignored: no file gains or loses a warning or an error. The added findings are low-level notes ("is published", S3, on five pages; "pacman master secret key", S10, in the README).
- counts.py: every heading of UPSTREAM-STATUS.md matches its rows; the states add up to 104 (13, 4, 19, 15, 50 and 3).
- Push gate `verification/maintainer-triage/check_index.py`: "PASS: 89 linked issues (including log-only #9084), 7737 local review links present, GUI fix coverage truthful". `pytest -q test_index.py`: 14 passed.
- Added lines: no lab host, IP address, instance ID or internal lane or item name.
- docs.patch equals `git diff` of the clone and the round-3 input (`cmp`), sha256 `b99f5ff8749cfcfc6c788fe7bf1a49b6ba6c1f54ec476f3d9c0fdff403d4b67b`.
- Model of every assistant message of this session: claude-opus-5-5 (59 of 59 at 21:59 UTC; recounted at delivery).

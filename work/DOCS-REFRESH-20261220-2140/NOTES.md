# DOCS-REFRESH-20261220-2140: notes

skills loaded: clear-human-communication qubes-description-quality qubes-submission-council 2026-12-20T21:42Z. No context compaction so far. qubes-code-quality doesn't apply: this lane writes no code and no commit message.

Model of this session: Claude Opus 5.5 (PI_PROVIDER=anthropic, PI_MODEL=claude-opus-5-5). family.note 21:40:14Z: the writer gate moved the lane from Fable 5.2 to Opus 5.5.

Host check: aws2 is `qubes-lab-aws2`, boot_id e8ad5338-df7d-4ce8-b79d-67546ebeb636. The lab host (`ssh aws`) has boot_id 01ef7bf1-d7c3-428f-b267-d98f2b13ad88.

Base: `9446a23049f47ec6f88469dcd8bb03522d7bebf7` (20 December 22:13:08 UTC, "work: mirror lab working data (58 paths changed)"), the lab checkout's HEAD and its `origin/main` at 22:16 UTC. The lane started on `cd8ca16fe` (21:33:18 UTC); the three commits after it (`eb3d25de4` the #712 proof, `2b77266e1` an ops sync, `9446a2304` a mirror) don't touch the six pages first edited, so their before renders and base checks hold for both heads (`git diff --stat cd8ca16fe 9446a2304` on them is empty). Advisory 53 was first read and checked at `9446a2304`. The clone's own `origin/main` is the lab checkout's stale local `main` (`bbe1f1c0d`, 16 December); the real head is the lab's `refs/remotes/origin/main`.

Window: after 2026-12-20T15:36Z. The previous refresh (DOCS-REFRESH-20261220-1536) checked its facts up to about 16:20 UTC and was published as `9ad238679` at 16:28 UTC.

## Sources (checked 20 December, about 21:41 to 21:57 UTC)

| Fact | Source, check time (UTC) |
|---|---|
| Tracker commits after 15:30 UTC: `0e657c8ea` (16:09), the previous refresh `9ad238679` (16:28), `388022987` (16:49), `782a9c6fc` (17:29), `80ab07420` (18:51), `e52da9417` (20:49, "proofs: add QubesOS__qubes-issues__11425-r43-still-fails"), `67f170673` (20:53), `cd8ca16fe` (21:33). All but `9ad238679` and `e52da9417` are `work/` mirrors. `e52da9417` adds the proof folder and its row in proofs/README.md | `git log --since=2026-12-20T15:30:00Z --name-status` on the lab tracker, 21:41 |
| docs/submissions.md is unchanged since `b56e9b6c8` (14:42 UTC) | `git log -- docs/submissions.md`, 21:42 |
| JUDGE-QUEUE after 15:36 UTC: three items posted. CLOSE-11425-20261220-r43-comment, a comment on QubesOS/qubes-issues#11425 at 20:56:05Z (issuecomment-7894393306). REV-263-MARMAREK-20261220-reply, a reply in marmarek's review thread on QubesOS/qubes-core-qrexec#263 at 21:02:05Z (discussion_r4994996191). REV-11617-HUGHSIE-20261219-reply, a reply in hughsie's review thread on fwupd/fwupd#11617 at 21:40:22Z (discussion_r4995146637). No held, parked or claimed file changed | `find -newermt '2026-12-20 15:36:00'`, the done notes, items and verdicts, 21:43 |
| The posted texts, byte for byte | the `planned` files of the three items (comment-final.md, reply.final.md, reply.final.md), 21:44 |
| Lane verdicts: no STATUS or SUMMARY.md of an EXP-* or *-ver lane changed after 15:36 UTC on either host. Changed: the three posting lanes above, XEN-WAVE-SETUP-20261219 and its -rev2 (tooling setup, no finding verdict), and three POSTJUDGE lanes. REV-712-MARMAREK-20261219 has only NOTES.md and no STATUS or queue item, so nothing about #712 is public | `find -maxdepth 2 -newermt` on both hosts, 21:43 |
| GitHub snapshot of 21:07:54Z against 15:05:14Z (the one the previous refresh read): the same 230 open items, none gone, none new. Three changed. fwupd/fwupd#11617: hughsie (MEMBER) review COMMENTED at 20:52:30Z with one inline comment on `contrib/qubes/src/fwupd_receive_updates.py` line 116, "yet another external tool seems kinda crazy", then review CHANGES_REQUESTED at 20:52:35Z. QubesOS/qubes-issues#11425: our comment at 20:56:06Z, and besendorf at 20:58:07Z: "My PR for qubes-gui-agent-linux was merged to main but not backported to 4.3 yet". QubesOS/qubes-core-qrexec#263: our reply at 21:02:06Z | `work/GITHUB-SNAPSHOT/` at `6104d105d` against the live `GITHUB-SNAPSHOT/`, field by field, 21:47 |
| Line 116 of the pull request's `fwupd_receive_updates.py` is `"-verify",` in the `openssl cms -verify` command | snapshot file `fwupd__fwupd__11617.diff`, 21:52 |
| QubesOS/qubes-gui-agent-linux#282 ("archlinux: derive Xorg module ABI dependencies from pkg-config", by besendorf): merged into `main` by marmarek at 2026-12-20T14:48:25Z, merge `da90c4ff73e9`. No refresh recorded it: the 15:36 refresh's sources list only items that involve our account | anonymous API, about 21:50 |
| No comment after our posts: #11425 (last besendorf 20:58:07Z), #263 review comments (last ours 21:02:06Z), #11617 review comments, issue comments and reviews (last ours 21:40:22Z) | anonymous API, about 21:50 |
| Everything on GitHub that involves the account and changed after 15:30 UTC: fwupd/fwupd#11617 (21:40:22Z), QubesOS/qubes-core-qrexec#263 (21:02:06Z), boykopovar/AnyPS5#28132 (20:58:30Z, the separate graphics project the tracker leaves out) and QubesOS/qubes-issues#11425 (20:58:07Z). The first try at about 21:50 got a rate-limit error; the one retry answered | anonymous search `involves:faycalbaklouti updated:>=2026-12-20T15:30:00Z`, 21:56:41 |
| linuxboot/heads#1600 is open, last updated 2024-02-01 | anonymous API, 21:51:59 |
| Folder 04's GitHub rows we own (qubes-bsd-guests#1, qubes-mcp#2, #3 and #4, qubes-salt-config#98, qubes-air#123): open, no comment by anyone else | snapshot of 21:07:54Z, 21:52 |
| R4.3 Arch repositories: the newest `qubes-vm-gui` in `current` and in `current-testing` is 4.3.21-1. qubes-gui-agent-linux `main` is `da90c4ff73e9`, `release4.3` is `a7528d157abe` | archlinux.qubes-os.org listings and `git ls-remote`, about 21:50 |
| No upload after 15:30 UTC to R4.3 dom0 `current` (newest 10 December 21:17), `current-testing` and `security-testing` (newest 17 December 14:04), vm fc42 `current` and `current-testing`, `templates-community`, `templates-community-testing`, `templates-itl` or `templates-itl-testing` | yum.qubes-os.org listings (`work/dates.py`), about 21:50 |
| qubes-secpack `main` is still `32b11ee0eeb1` (QSB-132), the newest XSA is still XSA-552, Kicksecure/sdwdate `master` is still `631d765a8027` and its newest tag `29.7-1` | `git ls-remote`; xenbits.xen.org/xsa/, about 21:48 |
| Forum thread 44428: highest post 206 (14:05:58Z), so no new post since the previous refresh | forum.qubes-os.org JSON, about 21:48 |
| QubesOS/qubes-core-agent-linux#712 (`sec:high`): the judge pushed a signed revision at 22:07:45Z (head `b67ec93fd5dd`, tree `04baea4776d2`) and set the body. The verdict: "pacman-key now runs without --gpgdir, and the fingerprint lookup reads pacman's configured keyring". The proof page was republished as `eb3d25de4` (21:55:11 UTC): "It does this in the keyring that pacman uses, wherever GPGDir in pacman.conf points." Our reply in marmarek's thread at 22:20:00Z (discussion_r4995301722): "Yes, `--gpgdir` tied every step to the ramfs path, so moving GPGDir left pacman trusting the published key. Now `pacman-key` and the fingerprint lookup use the configured keyring, and only the ramfs check and bind mount stay on /etc/pacman.d/gnupg." | done notes `REV-712-MARMAREK-20261219-pr712-revision.md` and `-reply-gpgdir.md`, the item and verdicts, the proof page at `eb3d25de4`, 22:16 to 22:24 |
| Snapshot of 22:11:18Z against 21:07:54Z: the same 230 open items; only fwupd/fwupd#11617 (our reply, 21:40:22Z) and #712 (the push, 22:07:45Z) changed | live `GITHUB-SNAPSHOT/` against `work/GITHUB-SNAPSHOT/` at `cd8ca16fe`, 22:24 |
| A second search at 22:22:06 UTC got a rate-limit error and was not retried. So the last full GitHub check is the search of 21:56:41 UTC; after it, only the snapshot of 22:11:18Z (our open items) and the judge queue were read | |
| The newest Arch Linux template in R4.3 `templates-community-testing` is still 4.3.0-202608190001; `templates-community` has none. So no template built with qubes-builder-archlinux#83 is published | yum.qubes-os.org listings, 22:28:15 |
| Not checked: mailing-list archives and the audit's mail, which this lane can't read | |

## Pages read for possible staleness

- Every page that names #263, #282, #11425 or #11617, or quotes hughsie or marmarek's #263 question (`git grep` outside `work/`, `ops/` and docs/submissions.md).
- Changed: README.md (the 20 December entry and a link definition), advisories/UPSTREAM-STATUS.md (check time, #263 and #11617 rows), advisory 20 (status table, fix section, link definition), advisory 08 of folder 04 (fix state, model line), the folder 04 index (row 08, check line), WORKAROUNDS.md §26 ("Permanent fix").
- Not changed, with the reason: WORKAROUNDS §25.4 (no installable fix yet; "marmarek requested changes on 20 December 2026" stays true); folder 02 row 20 and the README section 2 row ("open, changes requested" stays true); the README entries of 18 and 19 December (dated records); README line 13, "Issue and PR status checked 19 December 2026" (true as written); the Arch proof page of 18 December (it claims no state for #282); proofs/README.md (the publisher added the new row); docs/submissions.md (generated); docs/audits/exp-u48-2026-12-14.md (a dated record, "fix sent ... on 17 December 2026" is true); the four #263 proof READMEs (dated lines, still true).

## Decisions

See PLAN.md (option C).

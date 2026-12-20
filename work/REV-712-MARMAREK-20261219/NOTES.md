# Lane notes: REV-712-MARMAREK-20261219

host: qubes-lab-aws2 boot_id e8ad5338-df7d-4ce8-b79d-67546ebeb636
model: this session runs on anthropic/claude-opus-5-5 (PI_MODEL claude-opus-5-5, lane.conf "anthropic/claude-opus-5-5 max"; family.note: Fable unavailable at start, writer gate chose Claude Opus 5.5)
skills loaded: qubes-code-quality debe010d, qubes-description-quality 45b74d3c, clear-human-communication fac588bb, qubes-submission-council a457918d, qubes-maintainer-review 1a91346f 2026-12-20T20:48:25Z
guide read: qubes-core-agent-linux (references/repos/qubes-core-agent-linux.md 7faf2c3f) 2026-12-20T20:48:25Z
rules read: /srv/lanes/rules/{REVIEW-RULES,PROOF-RULES}.md, JUDGE-QUEUE/README.md, /srv/lanes/council.py 2026-12-20T20:48:25Z

## State check (2026-12-20T20:48:25Z)

- Live PR (anonymous API, 4 calls): open, updated_at 2026-12-19T18:06:31Z = marmarek's review, head 4545eea08f761c93dad7fe1c609698195f728634 (tree a65edfa3e1f2797cc69a39ff010731d0e4d99625, base 573c5c05), 3 issue comments (codecov, DemiMarie 16 Dec, ours 16 Dec), 1 review comment: 4989163700 marmarek 2026-12-19T17:55:52Z on archlinux/PKGBUILD.install:419, no reply in its thread; 1 review: 6425379359 CHANGES_REQUESTED 18:06:31Z, empty body.
- GitHub snapshot (taken_at 2026-12-20T18:17:34Z) agrees.
- JUDGE-QUEUE: no item answers comment 4989163700 (items, claimed, done, held searched for 4989163700, REV-712 and 712 with marmarek).
- Upstream main moved by one commit since the PR base: df0029e4 "tests: make firewall log_error() coverage independent of the runner" (15 Dec); it doesn't touch archlinux/. The PR stays on base 573c5c05.

## Maintainer view and revision (2026-12-20T21:15:00Z)

- Why `--gpgdir`: the 14 Dec plan round (RCALW2B-712 round 1, GPT blocking point 4) asked that every call name the checked
  directory. pacman 7.1.0 pacman-key line 709 takes GPGDir from pacman.conf when --gpgdir isn't given. marmarek's own
  populate_keyring() (qubes-meta-packages 96abff3) tests the ramfs at the fixed path and calls pacman-key without --gpgdir.
- Owner note: owner post_upgrade() of archlinux/PKGBUILD.install; reuse pacman-key's own config lookup and pacman-conf; siblings
  PKGBUILD-keyring.install and populate_keyring() call pacman-key without --gpgdir; places: the lookup line, the pacman-key line,
  two comment lines.
- C3.7 counts: `pacman-key` calls in archlinux/PKGBUILD.install: 0 on base, 3 on head (unchanged count against the posted head);
  `pacman-conf` in the repository: 0 on base, 1 on head (the lookup; pacman-key resolves the same setting itself).
- Asked for / not asked for (C6.3): asked: the repair adjusts the keyring pacman uses wherever it is. Not asked: anything else; the
  rm-before-message point of patch round 2 stays out (unchanged line, tracker note).
- Container cases (aws2, pacman 7.1.0, gnupg 2.4.9): evidence/gpgdir-cases-run2-A-vs-Aprime.txt (lane folder). Decision A' (drop --gpgdir and look the
  fingerprint up in pacman's keyring); A alone missed case 3 and nagged in case 4.
- Revision: commit 1fc4c3eb7f162f9cff53c3e9587b900c00a2e684, tree 04baea4776d2e7c7751889c87981f4621f7ad046, 1 file, 27 insertions
  (posted head: 1 file, 27 insertions). Tests: none committed (no harness for Arch scriptlets in the repository), so the branch
  stays one commit. style-check commit-msg 0/0, shape 0/0 (INFO only). CI's job: main df0029e4 39 OK, base 573c5c05 35 OK,
  revision 35 OK; ShellCheck 0.11.0 clean over 113 files each (work/ci/logs/).
- Councils: REV-712-MARMAREK-PLAN round 1 (plan) blocking 3, round 2 (patch) blocking 2, all answered (RESPONSES.md);
  REV-712-MARMAREK-SHAPE round 1 (shape, tree 04baea47): clean, ship. Critic in every round: GPT 6.3 Astra.
- Build: qubes-vm-core 4.3.48-6 from v4.3.48 + the commit (43fb6754); .INSTALL sha256 93872527... = PKGBUILD.install of 1fc4c3eb.

## Live re-proof, texts, queue and cleanup (2026-12-20T21:52Z)

- Lab: perf3bm (bare-metal Qubes OS 4.3.2, KSM off, dom0 boot_id 7824a2b8-eb42-41a8-83e8-a7c58072aefd), SWAP.log START
  21:16:55Z / END 21:48:11Z; no dom0 package change, no LOCK needed, no policy file. The probe of the host's `archlinux` template
  (20:41Z) showed it was changed on 12 Dec by our old four-file head, so the published RPM was imported into e2e-r712-pub.
- Evidence kept in this lane folder: `evidence/` (container runs, CI logs, lab logs, build log, repository-copy log) and the proof
  folder `proof-for-publish/QubesOS__qubes-core-agent-linux__712-arch-keyring/` (lab names mapped to roles).
- Texts: reply `reply/reply-final.md` (council REV-712-MARMAREK-REPLY round 1, clean), body `body/body.final.md` (council
  REV-712-MARMAREK-BODY rounds 1-2, clean). Writer sessions under /srv/prose-writer/REV-712-MARMAREK-{reply,reply-v2,body} on aws2
  (MODEL.txt: claude-opus-5-5); the first reply draft (reply-draft-v1.md) was replaced after a writer run with a clearer task.
- Queue: JUDGE-QUEUE/items/REV-712-MARMAREK-20261219-pr712-revision.json and -reply-gpgdir.json, both "priority": "maintainer".
- Cleanup: perf3bm lane qubes 0, lane folder removed (cleanup log in evidence/lab-logs/cleanup.log); aws2 clone, worktree,
  repository copy, exported template keyring and build outputs removed; council records and writer sessions kept as records.

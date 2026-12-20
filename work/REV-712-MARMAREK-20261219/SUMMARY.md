# REV-712-MARMAREK-20261219: summary (20 Dec 2026)

Brief: answer marmarek's review of QubesOS/qubes-core-agent-linux#712 ("archlinux: stop trusting the published pacman master
key [sec:high]"): inline comment 4989163700 on `archlinux/PKGBUILD.install` line 419, "Why `--gpgdir`? The intention is to
adjust keyring that pacman will use, regardless of its location, no?", and review 6425379359 (CHANGES_REQUESTED, no body).
Nothing was pushed, posted or mailed. Everything below was done by Claude Opus 5.5 (this session: 180 assistant messages in
out.jsonl, all `claude-opus-5-5`; the writer gate chose it, Fable was unavailable), except the reviews named per step.

## State check

The live PR (anonymous API, 20 Dec 20:48 UTC) and the GitHub snapshot of 18:17 UTC agree. It is open, at head 4545eea0 (tree
a65edfa3, base 573c5c05), last updated at his review (2026-12-19T18:06:31Z), and nobody has replied in his thread. No queue item
answered it. Upstream main moved by one commit (df0029e4, firewall tests); the PR stays on its base.

## What changed and why

He is right. `--gpgdir /etc/pacman.d/gnupg` came from the 14 Dec plan round, which wanted every call to name the directory the
ramfs test had checked. With GPGDir moved in pacman.conf, though, the posted head repaired a keyring that pacman doesn't read, so
pacman kept trusting the published key. This was shown live: with the keyring copied to /var/lib/pacman-gnupg, the test package
signed with the published key still installed after the posted version's upgrade. pacman 7.1.0 `pacman-key` takes GPGDir from
pacman.conf when `--gpgdir` is absent (line 709). marmarek's own `populate_keyring()` (qubes-meta-packages 96abff3) does the same:
it tests the ramfs at the fixed path and calls `pacman-key` without `--gpgdir`.

Revision, commit `1fc4c3eb`, tree `04baea47`, one file, 27 insertions (as before):
- `--gpgdir "$gnupg"` is dropped from the three `pacman-key` calls, now one line.
- The fingerprint lookup reads `gpg --homedir "$(pacman-conf GPGDir)"`. Dropping only `--gpgdir` (option A) still missed a
  keyring whose files were moved, and printed its failure line on every upgrade for a keyring set up from scratch at the new path.
  Container cases 3 and 4 show both (`evidence/gpgdir-cases-run2-A-vs-Aprime.txt` in the lane folder), and the plan round's blocking point 1 predicted them.
- The ramfs test and the bind mount stay on /etc/pacman.d/gnupg, where this package's fstab line mounts the ramfs.
- Two comment lines and the commit message's second paragraph say "the keyring pacman uses" and where the new master key lives.
- No committed test: the repository has no harness for the Arch scriptlets. The branch stays one commit, so "tests in their own
  commit" holds trivially.

Trade-off I rejected as a blocker in two council rounds: with GPGDir moved to a directory without a ramfs, pacman-key now writes
the new master key there, on disk. Evidence: his "regardless of its location"; his own populate_keyring() does the same on that
layout; the alternative leaves pacman trusting a key whose secret is public. The commit message and the PR text say it in one
clause, and the proof page records it, so he can ask for a skip if he prefers.

## Re-proof

Live on perf3bm: bare-metal Qubes OS 4.3.2, Xen 4.19.6-7, qubes-core-dom0 4.3.53, KSM off, boot_id 7824a2b8. No dom0 package
change; START and END lines are in SWAP.log. The host's own `archlinux` template had been changed on 12 Dec by our old four-file
head (qubes-vm-core 4.4.2-99.2, key already removed). So the published template RPM
qubes-template-archlinux-4.3.0-202608190001 (sha256 f3445c1c, signature OK with the 4.3 community templates key 27219F35) was
imported into a throwaway template, and every arm used a fresh clone. Packages came from makepkg on aws2 from v4.3.48: 4.3.48-1
(control), 4.3.48-5 (posted version, kept from 15 Dec) and 4.3.48-6 (this revision, `.INSTALL` 93872527, identical to
`PKGBUILD.install` of 1fc4c3eb and of main plus the commit).

| Arm | Result |
|---|---|
| control, default GPGDir | key file stays, key trusted, test package installed (also after a restart) |
| revision, default GPGDir | key file and key gone, test package refused after the upgrade, a second upgrade, a restart, in an app qube; `pacman-key -l` as a user works |
| revision, key added by hand | hand key stays valid (f) |
| posted version, keyring copied to /var/lib/pacman-gnupg | key removed from /etc/pacman.d/gnupg only; pacman's keyring still trusts it; test package installed |
| revision, keyring copied | pacman's keyring: key gone; test package refused; one new secret key file on disk in the moved keyring |
| posted version, keyring files moved | key not found; still trusted; installed |
| revision, keyring files moved | refused |
| normal use, control and revision | after a restart, `pacman -Syu` (holding back xorg-server, xorg-server-common and xf86-input-libinput for QubesOS/qubes-issues#11425) upgraded 311 and installed 30, exit 0, on both; `pacman -S tree qubes-gpg-sign` and `pacman -Swdd tzdata qubes-vm-utils` exit 0 on both; archlinux-keyring's "no secret key" message on both |

The host's qubes have no network, so a copy of the 20 Dec Arch and Qubes R4.3 repositories was fetched in a container on aws2
(pacman checked every signature) and served from file:// in the qubes. Two first tries are kept and described on the proof page.
The first stopped on the xf86-input-libinput conflict. The second's helper had broken the Qubes repository symlink with `sed -i`,
which caused qubes-vm-repo's `ln` error.

Container (aws2, pacman 7.1.0, gnupg 2.4.9): the eleven cases of the proof page on this tree with the published template's
keyring pass, failure and retry included (`logs/container/cases-on-this-revision.txt`). Four GPGDir layouts were run on main (also
the reverted arm), the posted version and this tree (`logs/container/gpgdir-cases.txt`). CI's job (Fedora 44 image, ShellCheck
0.11.0) passes: main df0029e4 39 OK, base 573c5c05 35 OK, the tree 35 OK, shellcheck clean over 113 files each.

Proof folder for publication: `proof-for-publish/QubesOS__qubes-core-agent-linux__712-arch-keyring/`. It is the published
folder (tracker cd8ca16f), extended with logs/revision, logs/container, logs/ci, logs/build, scripts/revision and the new patch,
and the README is rewritten. Lab names are mapped to roles. `git check-ignore` on the tracker finds nothing ignored.

## Queued (both `"priority": "maintainer"`)

- `JUDGE-QUEUE/items/REV-712-MARMAREK-20261219-pr712-revision.json`: pr-revision, head 1fc4c3eb, tree 04baea47, bundle sha256
  01b07bdd, body `body/body.final.md` (sha256 b3bce78e) with PROOF_URL, title unchanged. It supersedes the head that
  RESUBMIT-V3-core-agent-linux-712 posted.
- `JUDGE-QUEUE/items/REV-712-MARMAREK-20261219-reply-gpgdir.json`: reply in his thread (in_reply_to 4989163700), depends on the
  revision, `reply/reply-final.md` (sha256 66d6da35).

## Councils (critic in every round: GPT 6.3 Astra)

| Item | Round | Kind | Result |
|---|---|---|---|
| REV-712-MARMAREK-PLAN | 1 | plan | blocking 3: lookup in the old keyring (fixed, A'), key on disk (rejected with evidence), proof on the current base (container arms on main; live on v4.3.48 with the byte-identical scriptlet) |
| REV-712-MARMAREK-PLAN | 2 | patch | blocking 2: key on disk (rejected again, made visible in the message and the PR), installed-package proof (done) |
| REV-712-MARMAREK-SHAPE | 1 | shape, tree 04baea47 | clean, ship |
| REV-712-MARMAREK-BODY | 1, 2 | prose, cut and reader | clean (6 cuts, then 4); the final body is the round-2 cut text |
| REV-712-MARMAREK-REPLY | 1 | reply, cut and reader | clean (2 cuts); the final reply is the cut text |

Every round has RESPONSES.md; shortstat before and after every code round: 1 file, 27 insertions.

## Style checks (every WARN answered)

- Commit message: 0 failures, 0 warnings. Branch shape: 0 failures, 0 warnings (it skips `.install` files; `git diff --numstat`
  gives 27 0).
- Reply: 0 failures, 0 warnings. Before its round I removed "You're right:" (T5) and the semicolon in the disclosure (S6).
- Body: 0 failures, 3 warnings, all on the disclosure sentence. It is unchanged from the posted body, and the rules require one
  sentence.
- Proof README (`--kind issue`, the PR title): 0 failures, 4 warnings. One is the per-step model line, which must stay one line on
  the proof page (models-line, S11, S6). The other is the `archlinux:` prefix of the PR title passed as --title.

## Which model did each step

| Step | Model |
|---|---|
| state check, reading, maintainer view, plan, container cases, CI, builds, live arms, proof README, items, this summary | Claude Opus 5.5 |
| code and commit message of the revision | Claude Opus 5.5 |
| plan, patch and shape reviews | GPT 6.3 Astra |
| PR text, changed parts | drafted by Claude Opus 5.5 (prose_writer.py, MODEL.txt claude-opus-5-5), assembled by Claude Opus 5.5 with two reader fixes, cut by GPT 6.3 Astra |
| reply | drafted by Claude Opus 5.5 (prose_writer.py item REV-712-MARMAREK-reply-v2), two style fixes by Claude Opus 5.5, cut by GPT 6.3 Astra |
| Gemini | none |

## Follow-ups, not queued

- Tracker note: `rm -f "$key"` comes before the success line in the scriptlet, which is unchanged from the reviewed head. This was
  patch round 2's non-blocking point. It only matters on a read-only or immutable directory that still holds the key file, a layout
  no template has.
- The host's `archlinux` template on perf3bm still carries the old four-file head's qubes-vm-core 4.4.2-99.2, installed on 12 Dec.
  Lanes that need a published template should import the RPM as this lane did, or the orchestrator can decide to reinstall it.

## Cleanup

- perf3bm: all lane qubes removed (e2e-r712-*, template e2e-r712-pub). /root/e2e/REV-712-MARMAREK-20261219 is removed, there is no
  policy file, and SWAP.log has the END line.
- aws2: the clone, worktree, repository copy, exported template keyring and build outputs are deleted (see NOTES.md); this lane
  folder stays.


## Hold fix, 2026-12-20T22:15:03Z (pre-judge automatic round 1)

The pre-judge held REV-712-MARMAREK-20261219-reply-gpgdir because the item carried `kind_priority: sec:high`. That makes the executor treat the reply as a security item, and the reply doesn't open with the four security grounds. I removed `kind_priority` from the queue item and from its lane copy, as the judge asked. The reply makes no new security claim, and the #712 body it sits under opens with the [sec:high] grounds, the same setup as the 16 Dec reply-demi item. A note in the item's `notes` says this.

reply-final.md is unchanged (sha256 66d6da35d7746e526d7db9b421fdc45c2864a8dc197ece7863170e412497355d, checked before and after the edit), so no text, plan or prose round was needed. `priority` stays `maintainer`. The item file (22:14:47 UTC) is newer than its hold verdict (22:12:45 UTC), so the pipeline re-judges it. The revision it depends on was posted at 2026-12-20T22:07:45Z (head b67ec93f, tree 04baea47).

Model for this step: metadata edit by Claude Opus 5.5 (this lane); no new code or text.

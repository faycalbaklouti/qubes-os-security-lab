# RCALW2B-712 round 4 (patch, commit a365a8e0, tree 4503dc03): answers

Author of the answers and of the code changes below: Claude Opus 5.5. Under the user's rule of 15 Dec, Opus 5.5
writes patches while Fable 5.2 and 5.1 are unavailable (writer gate, 10:37 UTC). Result of the round: blocking, 3
points, all from GPT 6.3 Astra. Gemini 4 Neon was "ready after the non-blocking changes". The Claude Fable 5.2 slot
was answered by Claude Opus 5.5 (SUMMARY.md, "actual"), so the two critics from other families are GPT and Gemini.

The code changed after this round: new commit d2ff8498 (tree a65edfa3), parent main 573c5c05. `git diff --shortstat`
against main: before 1 file changed, 28 insertions(+); after 1 file changed, 27 insertions(+). Every accepted point
is outcome (a), fixed in the owner with no new branch.

## GPT 6.3 Astra

- BLOCKING 1, "Other keys in the keyring stay as they are." overclaims, because `--populate` signs keys, imports
  ownertrust and disables revoked keys: **accepted (a).** The message now says "Keys added by hand stay valid."
  Shown live on the round-4 package (logs/live-final/arm-patched-hand4.log: validity `f` after the upgrade, after a
  restart and in an app qube). Shown in container case 6 (key added in the same boot) and in the new case 11 (key
  added in an earlier boot) on the final tree, with both the R4.3 and the R4.2 keyring
  (work/arch-harness/real-run6-d2ff8498.txt, real-run6-r4.2-d2ff8498.txt).
- BLOCKING 2, the failure guarantee exceeds the evidence: **accepted (a) for the text, rejected (d) for a new
  branch.** The message now claims only what case 9 shows: "If signing fails, nothing is deleted and the next upgrade
  tries again." When `--init` or `--populate` fails, `--delete` doesn't run, the key file stays and the next upgrade
  finds it again. The runtime failure message is now one line that asserts no trust state: "Removing pacman master
  key $fpr failed: its secret part is on the root volume." That holds on every path into the else branch, because
  `rm` didn't run. A separate branch for a failed `--delete` is rejected under C3.8: no such failure was reproduced on
  the built package. `pacman-key --delete` prints its own error ("A specified key could not be removed from the
  keyring.", /usr/bin/pacman-key line 393). In the one case where gpg deletes the key and the trust database update
  after it fails, the published key is no longer trusted and the message above is still true.
- BLOCKING 3, the live hand-added-key check ran only on pkgrel 3: **accepted.** It ran on pkgrel 4 (a365a8e0) at
  10:47-10:58 UTC and passed. After this round's change, all patched arms run again on pkgrel 5, built from v4.3.48
  plus d2ff8498 (commit 4d493d6c; its PKGBUILD.install has the same sha256 28ab56af as the final tree).
- NON-BLOCKING, keep the repair inline in `post_upgrade()`: agreed, no change.
- NON-BLOCKING, keep the ramfs check and the non-recursive bind mount, and state the limits in the PR: agreed. The
  limits are in FACTS.md.
- NON-BLOCKING, prefer a direct keygrip lookup: **rejected, the tested lookup stays.** `gpg --list-keys "&KEYGRIP"`
  prints "gpg: error reading key: No public key" when no key matches, for example a key file whose public key is
  gone; the listing pipeline prints nothing there (checked in an Arch container, gnupg 2.4.9). Both forms take two
  lines. gpg prints each key's `grp` record right after its `fpr` record (the R4.2 build's master key: `fpr` D0DFB65F,
  then `grp` B116DC32, then `uid`). The lookup found the right key in every run: 3FF924EE on the R4.3 build and
  D0DFB65F on the R4.2 build.
- NON-BLOCKING, keep the order (sign first) and `pacman-key --delete`: agreed, no change.
- NON-BLOCKING, the success message is printed even if `rm` fails: **rejected (d).** `rm -f` runs on the root volume
  that pacman has just written the package to; if it fails, rm prints its own error above the line. No failure seen.
- NON-BLOCKING, subject, opening and bare issue line follow the repository: agreed, kept.
- NON-BLOCKING, "let pacman-key sign" (W3, S6): accepted. The body now says "sign the keys of the installed keyrings
  with a master key that exists only in the ramfs".
- NON-BLOCKING, the shape check skips .install files: recorded. `git diff --numstat` gives 27 added lines, 0 removed,
  all in archlinux/PKGBUILD.install.

## Gemini 4 Neon

- NON-BLOCKING, the round-3 inlining dropped `--no-permission-warning`, so every repair prints a false warning:
  **accepted (a).** The warning is in the round-4 live log ("gpg: WARNING: unsafe permissions on homedir
  '/etc/pacman.d/gnupg'", arm-patched-hand4.log, upgrade output). The option is back on the gpg listing, as in
  pacman-key's own `GPG_PACMAN` (/usr/bin/pacman-key line 711). Neither final-tree container run prints the warning
  (0 lines in real-run6-d2ff8498.txt and real-run6-r4.2-d2ff8498.txt).
- NON-BLOCKING, the success message goes to stderr while the file prints status lines to stdout: **accepted (a).**
  The success line now goes to stdout, like "Pre upgrade..." (line 46) and "SELINUX not enabled on archlinux.
  skipped." (line 66). The failure line stays on stderr, like the EFI error at line 94.
- NON-BLOCKING, "the root volume" and "the disk" for one place (W9): accepted. The message says "its file from the
  root volume".
- NON-BLOCKING, "let pacman-key sign" (W3): accepted, as under GPT.
- NON-BLOCKING, live parity on the final tree: accepted. pkgrel 5 is built and the patched arms run on it before the
  shape round: upgrade of a fresh clone, the normal-user check, the hand-added key, one transaction with
  archlinux-keyring, and the full `pacman -Syu`. The control package didn't change, so the control arms stand.

## Claude Fable 5.2 slot (answered by Claude Opus 5.5)

- NON-BLOCKING, the repair was checked only on the R4.3 build, and the issue also names the R4.2 build: **accepted as
  a check, no code change.** Every published build ships `/usr/share/pacman/keyrings/qubesos-vm-trusted` with its
  Qubes repository key at trust 4: E5001C1D49BE9129DEEC06284C6270146C463D90 in the three R4.2 builds,
  F3DFBD70558A3F45F01A7BA3AB187C9F85BDFCC0 in the four R4.3 builds and the devel build (extracted builds on the lab
  host, arch-key-full-fix/extracted). So `--populate` re-signs that key before the old master key is deleted.
  Container cases 1-11 ran on the keyring of the R4.2 build 202309141139 with the R4.2 Qubes repository
  (real-run6-r4.2-d2ff8498.txt). The published key D0DFB65F is removed and the forged signature refused, and
  `pacman -Swdd qubes-vm-utils` verifies before and after the repair, after a restart and after a failed run. The
  valid-key count stays at 47. That run uses current pacman and gnupg, as a template has after `pacman -Syu`; no R4.2
  template ran live.
- NON-BLOCKING, the `grep -B 1` lookup: rejected, as under GPT.
- NON-BLOCKING, W3 "let pacman-key sign": accepted.
- NON-BLOCKING, W9 "that secret key" and "the old key": accepted. The body says "the published key".
- NON-BLOCKING, D1.5 and T6, the body walks through the code: accepted. The second paragraph now says the action in
  two sentences.
- NON-BLOCKING, the body doesn't say who can use the copied key: accepted. "...and pacman then accepts packages signed
  with it from any mirror." In round 3 the same request was rejected; the repository guide's example of a good body
  names the effect (section 5, `Restart qubes-firewall on failure`), so the effect is now in the message.
- NON-BLOCKING, repeated failures leave one more ramfs master key each boot: no code change; one clause in FACTS.md
  limits.

## Next

Round 5 is the arbiter round on d2ff8498 (`--kind patch`, with the open points as the question), then the shape round
on the final tree with the pkgrel-5 live results in its context.

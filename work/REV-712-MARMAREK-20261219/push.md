# Push instructions for the judge: QubesOS/qubes-core-agent-linux#712 (REV-712-MARMAREK-20261219, 20 Dec 2026)

Security grounds, unchanged in the body's first lines: an attacker who controls one of the template's update mirrors can get a
package installed as root in a community Arch Linux template, and it then runs in every qube based on it, because pacman trusts a
master key whose secret part ships in the public template package; a qube based on the template can also read the key.
Precondition: a community Arch template built since qubes-builder-archlinux f077e5e (January 2021), its clones and standalones
(opt-in). Shown on Qubes OS 4.3.2 with the published template 202608190001: installed before the upgrade, refused after it. The
tag stays `[sec:high]`.

This revision answers marmarek's review of 19 Dec (inline comment 4989163700 on archlinux/PKGBUILD.install line 419, "Why
`--gpgdir`? The intention is to adjust keyring that pacman will use, regardless of its location, no?", and review 6425379359,
CHANGES_REQUESTED, no body).

## What is pushed

| | |
|---|---|
| Bundle | `qubes-core-agent-linux-712.bundle`, ref `refs/heads/fix/arch-pacman-keyring-remediation`, prerequisite `573c5c057134b6966c2d507e671d7f55dfbd5e1b` (the PR's base), sha256 `01b07bdd511027d42e4315c0a3d1848112acae7d5f4c691001ac049b6587edaf` |
| Commit (unsigned) | `1fc4c3eb7f162f9cff53c3e9587b900c00a2e684` |
| Tree, as reviewed in the shape round | `04baea4776d2e7c7751889c87981f4621f7ad046` (COUNCIL/REV-712-MARMAREK-SHAPE/round-1, TREE.txt) |
| Replaces | the PR's only commit `4545eea08f761c93dad7fe1c609698195f728634` (tree `a65edfa3`, 1 file, +27) |
| Author and committer | faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>; author date kept from the posted commit |
| Body | `body/body.final.md` (the body round-2 cut text byte for byte), with `PROOF_URL` once in the testing fold |
| Title | unchanged: `archlinux: stop trusting the published pacman master key [sec:high]` |

## Steps

1. Re-read the PR. Expected: open, head `4545eea0`, last activity by another person marmarek's review of 2026-12-19T18:06:31Z,
   no answer in his thread. If anyone has written since, stop and return both items to this lane.
2. Publish `proof-for-publish/QubesOS__qubes-core-agent-linux__712-arch-keyring/` as
   `proofs/QubesOS__qubes-core-agent-linux__712-arch-keyring/` (it is the published folder plus this revision's logs, scripts and
   patch, with an updated README) and replace `PROOF_URL` in `body/body.final.md` with the README permalink.
3. Fetch the bundle, check the tree `04baea47` and the identity, sign (tree unchanged), and push with
   `--force-with-lease=fix/arch-pacman-keyring-remediation:4545eea08f761c93dad7fe1c609698195f728634`.
4. Set the body from `body/body.final.md`. The title stays.
5. Then post the reply item `REV-712-MARMAREK-20261219-reply-gpgdir` in marmarek's thread (in_reply_to 4989163700).

## What changed against the posted head

`git range-diff 573c5c05 4545eea0 1fc4c3eb` is in `range-diff.txt`: `--gpgdir "$gnupg"` dropped from the three `pacman-key`
calls (now one line), the fingerprint lookup reads `$(pacman-conf GPGDir)` instead of `$gnupg`, the top comment says "in the keyring
pacman uses", the inner one "Sign them with another master key first.", and the second paragraph of the commit message says the
keyring that pacman uses and where the new master key lives. Shortstat against the base: 1 file, 27 insertions, as before.

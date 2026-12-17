# Plan: #15 to `sqv`, and `sequoia-sqv` in the qubes-builderv2 images

Problem. QubesOS/qubes-builder-gentoo#15 (open, head `b5756ab`, `[sec:low]`) verifies the stage3 tarball against Gentoo's detached signature with `gpg`. That `gpg` accepts the expired 2020 copies of Gentoo's keys in `keys/` (it prints a note and exits 0), and in a new qubes-builderv2 Fedora container `gpg` 2.4 uses keyboxd, ignores `--keyring` and refuses every stage3. DemiMarie asked "Should Sequoia be used instead?" (14 Dec). We answered that the switch needs current keys in `keys/` and `sequoia-sqv` in the builderv2 executor images. She replied "`sequoia-sqv` in the images is a good idea." (17 Dec 00:15 UTC).

Facts the options rest on:
- builderv2 `main` `a2cc57b`: `sqv` is in the host lists (`dependencies-fedora.txt`, `dependencies-debian.txt`) and `fetch/scripts/verify-file` prefers it. It is in no executor image: not in `dockerfiles/{fedora,fedora-mock,debian,ubuntu}.Dockerfile`, not in `dependencies-fedora-qubes-executor.txt` (read by the ansible roles `builder-executor-template` and `builder-qube-template`). `example-configs/gentoo.yml` builds in `qubes-builder-fedora:latest`, and GitLab `QubesOS/docker-images` builds that image from `dockerfiles/fedora.Dockerfile`.
- No duplicate: GitHub search for `sqv` and `sequoia` in builderv2 finds only closed fetch PRs (#97, #103, #107, #165, #230); open PRs #209, #218 and #271 touch other files. Nothing in our submissions or the judge queue.
- `keys/gentoo-release.asc.20200704` is version 20200704 of Gentoo's `sec-keys/openpgp-keys-gentoo-release` file (fepitre's `4ca299e`, "Use keys provided by ...openpgp-keys-gentoo-release"). Its four keys expired in 2020 and 2022. The current version is 20260125: same four keys, expiry 2028-07-01, and its hash matches the Gentoo repository Manifest from distfiles.gentoo.org and dev.gentoo.org.
- Proof of 14 Dec: `sqv` 1.3.0 in the Fedora 42 image rejects both Gentoo signatures with the shipped file and accepts them with current keys.

## Part 1: qubes-builderv2 PR
- A1. Add `sequoia-sqv` to `fedora.Dockerfile`, `fedora-mock.Dockerfile` and `dependencies-fedora-qubes-executor.txt`, one line each, one commit. Precedent: marmarek `3691fd8` "Install 'hostname' in build container" ("pbuilder needs it.") touched exactly these three files. fepitre `3da126c` keeps the executor list in step with the Dockerfile.
- A2. A1 plus `sqv` in the Debian and Ubuntu images. Not needed: Gentoo templates build in the Fedora image, so this would be a change beyond the bug.
- A3. Install `sqv` from builder-gentoo or the template plugin at build time. No: a distribution special case in a generic plugin (#233), and network installs during a build.
- Choice: A1. Title and tag: `Install 'sequoia-sqv' in build container [sec:low]`, the tag of the fix it serves (one issue, its fix PRs share the tag). The first paragraph gives the security grounds in one sentence that points to #15 and QubesOS/qubes-issues#11386.

## Part 2: #15 revision
Checks:
- B1. `sqv --keyring <Gentoo keys> <sig> <file>` for the stage3 and the Portage snapshot. Drop the import of the Gentoo keys into the GnuPG keyring. `gpg` stays only for the opt-in `GENTOO_MIRROR` binhost check, which uses fepitre's own key (its binhost no longer answers).
- B2. B1 plus the binhost check, removing `GPG_KEYRING`/`GPG_OPTS`. Cleaner, but it changes an opt-in path nobody asked about, which we can't test with a real signature.
- B3. `sqv` with a `gpg` fallback, like `verify-file`. The fallback keeps the expired-key acceptance and adds code.
- Choice: B1, the scope we proposed on 14 Dec and she agreed to. The key path goes into one variable used by both calls (one place).
Keys:
- K1. Replace the file with Gentoo's current version of the same file, `keys/gentoo-release.asc.20260125`, byte for byte. This is the maintainer's convention, and anyone can check it against Gentoo's Manifest.
- K2. Export only the two keys the script needs (`13EB...2910` stage3, `DCD0...BF6D` Portage). Narrower trust, but a custom file nobody can compare with Gentoo's.
- Choice: K1. Fingerprints come from Gentoo's official list (www.gentoo.org/downloads/signatures/) and are cross-checked on keyserver.ubuntu.com and against the Manifest hash. The proof shows whether `sqv` ignores the DSA1024 key in the file.
Commits (the repository has no test suite or lint job, so there are no test commits):
1. `prepare-chroot-base: verify the stage3 detached signature`, the pushed commit, tree `b6937a1`, written by Claude Opus 5.5 in this lane on 16 Dec. Kept as is.
2. `keys: update the Gentoo release keys`: the new file, the old one removed, the path updated; still `gpg`.
3. `prepare-chroot-base: verify Gentoo signatures with sqv`: stage3 and Portage.
Alternative: squash 2 and 3. Each commit runs on its own: 1 and 2 with `gpg`, 3 with `sqv`.
Title: keep `prepare-chroot-base: verify the stage3 detached signature [sec:low]`; the commits show the tool change.
Limit for the body: when Gentoo extends the keys past 2028-07-01, `sqv` rejects new signatures until `keys/` gets the new copies.
Order: push both PRs now. The #15 trailers are `Fixes QubesOS/qubes-issues#11386`, then `Requires: <builderv2 PR>` (filled in when that PR exists), then the disclosure sentence last. Until the images carry `sqv`, a build with #15 fails closed with "sqv: command not found", and Gentoo builds stop at the Portage listing today anyway.

## Part 3: reply on #15
One or two sentences to DemiMarie: #15 now checks both signatures with `sqv` against current keys, and the builderv2 PR adds `sequoia-sqv` to the images (link). Then the parenthesised disclosure.

## Verification (podman on aws2; aws3, aws4 and e2e1 don't answer)
- Images from builderv2 `a2cc57b`: stock and patched `fedora.Dockerfile`. `rpm -q sequoia-sqv`, `sqv --version`. `dnf install --assumeno` for the executor list and the mock list in Fedora 42.
- Stage3 arms (local server as distfiles.gentoo.org): `main` extracts a dummy tarball behind a forged `.DIGESTS`; the fix refuses it (real `.asc`, forged file as `.asc`, no `.asc`, `--help` name); fix reverted extracts it again; a one-byte-tampered real stage3 is refused; the fix in the stock image fails closed.
- Portage arm: a one-byte-tampered snapshot is refused.
- Real files: old checks on `main`, new checks on the fix, both from distfiles.gentoo.org and through the mirror gentoo.osuosl.org. Then `./qb -t gentoo-minimal template prep` up to `emerge --sync`. The one-line fix for the Portage listing bug is applied to every tree as a test-only commit. It is a separate bug with its own tracker note.
- Per-commit runs: commits 1 and 2 with `gpg`, commit 3 with `sqv`.
Out of scope (tracker notes): the listing fix, the HTTPS default, the binhost check.

## Decision after round 1 (round-1/RESPONSES.md)
- builderv2: A1, one commit adding `sequoia-sqv` to `fedora.Dockerfile`, `fedora-mock.Dockerfile` and `dependencies-fedora-qubes-executor.txt` (the ansible copies are symlinks to it). Title `Install 'sequoia-sqv' in build container [feat:low]`: no security impact of its own. The commit body says why and ends with a bare `QubesOS/qubes-issues#11386` line.
- #15: B1 (gpg stays only for the binhost; fepitre's key there has SHA-1 self-signatures, which Fedora's policy refuses) and K1, in two commits. (1) `keys: update the Gentoo release keys`: `gentoo-release.asc.20260125` byte for byte, the old file removed, the import path updated. (2) `prepare-chroot-base: verify stage3 and Portage with sqv`: the detached `.asc` for the stage3, `sqv --keyring <keys> -- <sig> <file>` for both checks, no Gentoo import into gpg, `Fixes QubesOS/qubes-issues#11386`. The pushed gpg commit is replaced. Title: commit 2's subject plus `[sec:low]`.
- Bodies of both PRs: visible what and why, the bold Testing and verification spoiler, plain folds with the decisive lines only, the trailers, and the disclosure last.
- Arms added: F1 (`main` in a new container fails closed), T3 (a wrong `.gpgsig` for Portage), shellcheck of `main` against the branch, and the DSA-1024 probe (done: `sqv` refuses DSA-1024, `gpg` accepts it).

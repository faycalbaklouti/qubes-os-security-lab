# REPLY-GENTOO-15: findings for the reply to DemiMarie on QubesOS/qubes-builder-gentoo#15

Checked 14 Dec 2026, 16:56-17:10 UTC, from the lane host. Every fact below names its source.
Raw output of the runs: `verify.log`, `executor-deps.log`; scripts: `g/fetch.sh`, `g/verify.sh`, `g/executor-deps.sh`.

## The question

1. DemiMarie asked "Should Sequoia be used instead?" on the PR, 2026-12-14T16:53:26Z, comment id 7706838373. It is the only comment on the PR.
   Source: the PR's HTML page, fetched 17:00 UTC (the snapshot of 15:59:55Z predates the comment and the anonymous API was rate limited).
2. Nothing of ours answers it yet. The judge queue holds one other item for this PR, a retitle to `[sec:mid]` (`SEC-KIND-SWEEP-20261214-QubesOS-qubes-builder-gentoo-15`, held for a cross-family check). It doesn't overlap with this reply.
   Source: `JUDGE-QUEUE/{items,claimed,done,held}`, tracker `docs/submissions.md` lines 181 and 234.

## What the PR does now

3. PR head `5c2610a`, base `c668a71` (current `main`). `prepare-chroot-base` downloads the stage3 tarball and `<tarball>.DIGESTS`, runs `gpg --output <tmp> --decrypt` on the clearsigned `.DIGESTS`, takes the SHA512 line for the tarball from that verified output with `awk`, and checks it with `sha512sum --strict -c`.
   Source: `git show pr15:prepare-chroot-base` lines 47-62; snapshot `QubesOS__qubes-builder-gentoo__15.diff`.
4. It parses `gpg --decrypt` output because stock code ran `gpg --verify` on `.DIGESTS` and then read hashes from the raw file, so text appended after the signature was trusted. Reading only what gpg wrote out as signed text closes that.
   Source: PR body and commit message in the snapshot JSON.
5. The Portage snapshot is already verified with a detached signature and gpg's exit status: `gpg $GPG_OPTS --verify "${PORTAGE_LATEST}.gpgsig" "${PORTAGE_LATEST}"`.
   Source: `git show pr15:prepare-chroot-base` line 87.
6. The keys come from `keys/gentoo-release.asc.20200704`. In that copy the release key `13EBBDBEDE7A12775DFDB1BABB572E0E2D182910` (signing subkey `534E4209AB49EEE1C19D96162C44695DB9F6043D`) expired on 2022-01-01, and so did the Portage snapshot key `DCD05B71EAB94199527F44ACDB6B8C1F96D8BF6D`.
   Source: `gpg --show-keys --with-subkey-fingerprints keys/gentoo-release.asc.20200704` on the fresh clone.

## What the Qubes build tooling uses

7. qubes-builderv2 (`main`, `12fc331`) verifies fetched sources with `sqv --keyring ... <sig> <file>` when sqv is 1.2.0 or newer, and falls back to `gpgv` otherwise. It sets `SEQUOIA_CRYPTO_POLICY` to its own policy file.
   Source: `qubesbuilder/plugins/fetch/scripts/verify-file` lines 127-137,
   https://github.com/QubesOS/qubes-builderv2/blob/12fc331b832e7384ceeba902a2af6978464857cc/qubesbuilder/plugins/fetch/scripts/verify-file#L127-L137
8. qubes-builderv2-github verifies signed commands with `sqv --time ... --keyring` (`lib/functions.sh` line 73, `4d5630e`). qubes-builderv2's CI checks the codecov uploader with `sqv` (`ci/codecov-wrapper` line 9).
9. Other places still use GnuPG or rpm: `gpg2 --verify` in `publish_archlinux` and `publish_deb`, `rpmkeys --checksig` in `sign_rpm` and qubes-builder-rpm, `gpg --verify` with a detached signature in qubes-builder-archlinux `template_archlinux/00_prepare.sh` line 38.
   Source: `git grep` in `/srv/qubes-lab/repos` on the lab host.
10. Where sqv is installed: `dependencies-fedora.txt` (the builder's own dependencies) lists `sequoia-sqv`, `sequoia-sq` and `sequoia-chameleon-gnupg`; `dependencies-debian.txt` lists `sqv` and `sq`. The executor lists don't: `dockerfiles/fedora.Dockerfile` and `dependencies-fedora-qubes-executor.txt` name no Sequoia package and no GnuPG package.
    Source: those files at `origin/main` (`12fc331`), `grep -c -i -E "sequoia|sqv"` gives 0 for both executor files.
11. `prepare-chroot-base` runs in the executor: the template plugin runs `make -C <plugins>/template prepare build-rootimg` through `self.executor.run`, that runs `scripts/prepare-image`, which calls `${TEMPLATE_CONTENT_DIR}/01_install_core.sh`, which calls `../prepare-chroot-base`.
    Source: qubes-builderv2 `qubesbuilder/plugins/template/__init__.py` lines 815-818, `template/Makefile` line 69, `template/scripts/prepare-image` line 116; qubes-builder-gentoo `scripts/01_install_core.sh` line 10. `example-configs/gentoo.yml` uses the docker executor with `qubes-builder-fedora:latest`.
12. In the Fedora image the Dockerfile pins (`fedora@sha256:3da64cb8...`, Fedora 42), neither gpg nor sqv is present at first. Installing the Dockerfile's package list would bring in `gnupg2-2.4.9-2.fc42` as a dependency and no Sequoia package. `sequoia-sqv-1.3.0-6.fc42` is available in the Fedora 42 repositories.
    Source: `executor-deps.log` (`dnf -y install --assumeno <list>` in a fresh container of that image).
13. Not determined: whether the disposable template used by Qubes' own build infrastructure has sqv. qubes-infrastructure `build-infra/template-build.sls` installs `sequoia-sqv` in the build template, and the builder config there uses `dispvm: builder-dvm`, but which template `builder-dvm` is based on isn't in the repository files read here. The reply therefore speaks only about the executor package lists in qubes-builderv2.

## What Gentoo publishes, and whether sqv can verify it

14. Next to each stage3 tarball Gentoo publishes `<tarball>.asc`, `<tarball>.DIGESTS`, `<tarball>.sha256` and `<tarball>.CONTENTS.gz`.
    Source: directory listing of `https://distfiles.gentoo.org/releases/amd64/autobuilds/20261213T170451Z/`, 17:00 UTC.
15. `<tarball>.asc` is a detached signature (525 bytes) by the release key's signing subkey. `.DIGESTS` is a clearsigned text with SHA512 and BLAKE2B hashes.
    Source: `verify.log` sections 2, 5 and 7.
16. `sqv --keyring <keys> <tarball>.asc <tarball>` gives a clean exit status. With Gentoo's current keys (`https://qa-reports.gentoo.org/output/service-keys.gpg`, where the release key now expires 2028-07-01) it prints the fingerprint and exits 0 for the real tarball, and exits 1 ("Message has been manipulated") for the tarball with one byte appended. The same holds with a key file that contains only the release key.
    Source: `verify.log` sections 2, 3 and 8. sequoia-sqv 1.3.0-6.fc42 in the pinned Fedora 42 image, stage3 `stage3-amd64-systemd-20261213T170451Z.tar.xz` (sha256 `b5c3d4fe...`).
17. With the key file shipped in the repository, sqv exits 1: "The primary key is not live because: Expired on 2022-01-01T12:00:02Z". `sq verify` fails the same way. For the Portage snapshot signature sqv also exits 1 with the shipped file (the 2020 copy has a SHA1 key binding that the policy rejects) and 0 with the current keys.
    Source: `verify.log` sections 1, 4 and 6.
18. GnuPG 2.4.9 accepts the same signature with the shipped, expired key copy: `gpg --verify <tarball>.asc <tarball>` prints "Good signature ... [expired]" and "Note: This key has expired!" and exits 0. `gpgv` exits 0 too.
    Source: `verify.log` section 7. The PR's own trace shows the same `[expired]` note on stock and patched code.
19. sqv 1.3.0 can also verify the clearsigned `.DIGESTS` (`sqv --cleartext --output <file>`), and writes out only the signed text: a `# SHA512 HASH` block appended after the signature is in the input (3 matches) but not in the output (2 matches). The detached signature makes this unnecessary.
    Source: `verify.log` section 5.

## What follows for the answer

- Yes: the detached `.asc` plus `sqv` verifies the tarball itself by exit status, so the `.DIGESTS` download, the `--decrypt` step, the `awk` and the `sha512sum` can go. This matches what `verify-file` in qubes-builderv2 does for fetched sources.
- It needs two more things: a current Gentoo key file in `keys/` (sqv rejects the 2020 copy, gpg doesn't), and `sequoia-sqv` in the executor package lists of qubes-builderv2 (another repository).
- The parsing could also go without Sequoia (`gpg --verify` or `gpgv` on the same detached signature, as the script does for Portage), but gpg would keep accepting the expired key copy.
- No patch was written in this lane. A switch would be a PR revision by an implementation lane, after her answer.

## Added on resume (14 Dec 2026, 18:40-18:55 UTC)

20. The thread still has one comment, hers (comment 7706838373), no review and nothing of ours; the PR is open.
    Source: the PR's HTML page fetched 18:42:48 UTC (one `issuecomment-` id, no `pullrequestreview-` id); snapshot of 18:11:55Z.
21. The key file tested is the one on qubes-builder-gentoo `main`: `keys/gentoo-release.asc.20200704` at `c668a7141f33dcf48314ce69541f9b95260cad68` has sha256 `0fbaf157...`, the value in the header of `verify.log`.
    Source: fresh shallow clone at 18:44 UTC, `sha256sum`.
22. The proof folder `proof-for-publish/QubesOS__qubes-builder-gentoo__15-sequoia/` holds `sqv-gpg.log`, a verbatim excerpt of `verify.log`: the environment header without the boot_id line, and sections 1, 2, 4 and 7. Every line of the excerpt is a line of `verify.log`, in the same order. The quoted block in its `README.md` equals the log lines with the stage3 file name shortened.
    Source: the two checks run when the folder was built (Python line comparison, no missing line).
23. Stock `prepare-chroot-base` on `main` runs `gpg --verify` on the clearsigned `.DIGESTS` (line 51) and on the Portage detached signature (line 83). Section 7 of `verify.log` ran `gpg --verify` on the stage3 detached signature with the same key file, so its title "what the script does today" describes the tool and the key file, not the exact file checked. The proof README says so.
    Source: `grep -n gpg prepare-chroot-base` on the clone of fact 21.

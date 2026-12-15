CONTEXT FOR THE CRITICS (not part of the text to be posted)

The reply answers the only comment on QubesOS/qubes-builder-gentoo#15, by DemiMarie, 2026-12-14T16:53:26Z:
"Should Sequoia be used instead?". It is posted as a plain PR comment.

Rounds 1-4 of this council reviewed an earlier version; round 4 was clean. A judge then held the reply for one
reason about its text: it states observed results ("In my test sqv 1.3.0 rejected ...", gpg exits 0 on the expired
key) that no public page carried. This round's version changes two things only:
 1. "In my test" is now a link, [my test](PROOF_URL). The publisher replaces PROOF_URL with the permalink of the
    proof page below (README.md of a folder in our public tracker, next to sqv-gpg.log).
 2. The subject all three round-4 critics called heavy, "the release key copy in the key file here", is replaced by
    "`keys/gentoo-release.asc.20200704` holds a copy of the release key that expired on 2022-01-01".
Everything else is the round-4 text.

Please check: (a) every observed result and number in the reply appears on the proof page or in the two linked
qubes-builderv2 files; (b) the proof README states nothing beyond sqv-gpg.log and is clear to a maintainer who
opens it from the reply; (c) the two changed sentences.

===== PROOF PAGE: README.md =====
# qubes-builder-gentoo#15: `sqv` and `gpg` on Gentoo's stage3 and Portage signatures

The Sequoia signature verifier rejects Gentoo's current stage3 and Portage signatures when it gets the key file that qubes-builder-gentoo ships. It accepts both with Gentoo's current keys. GnuPG accepts the stage3 signature with the shipped key file: it prints a note that the key has expired and exits 0. The tools were `sqv` 1.3.0 and `gpg` 2.4.9. The runs below back the answer to "Should Sequoia be used instead?" on QubesOS/qubes-builder-gentoo#15.

## What was run

The commands ran on 14 Dec 2026 in a container of the Fedora 42 image that qubes-builderv2 pins for its executor ([fedora.Dockerfile](https://github.com/QubesOS/qubes-builderv2/blob/12fc331b832e7384ceeba902a2af6978464857cc/dockerfiles/fedora.Dockerfile), line 1). The tools came from the Fedora repositories: `sequoia-sqv-1.3.0-6.fc42` and `gnupg2-2.4.9-2.fc42`.

| Name in the log | What it is |
|---|---|
| `/keys/gentoo-release.asc.20200704` | the key file from qubes-builder-gentoo `main` ([c668a71](https://github.com/QubesOS/qubes-builder-gentoo/blob/c668a7141f33dcf48314ce69541f9b95260cad68/keys/gentoo-release.asc.20200704)) |
| `/g/service-keys.gpg` | Gentoo's current keys, from https://qa-reports.gentoo.org/output/service-keys.gpg |
| `stage3-amd64-systemd-20261213T170451Z.tar.xz` and its `.asc` | from https://distfiles.gentoo.org/releases/amd64/autobuilds/20261213T170451Z/ |
| `portage-20261213.tar.bz2` and its `.gpgsig` | from https://distfiles.gentoo.org/snapshots/ |

The log starts with the sha256 of each file. Every command verifies a detached signature against the file it signs.

## Results

| Signature | Key file | Tool | Exit status | Message |
|---|---|---|---|---|
| stage3 | shipped | `sqv` | 1 | primary key expired on 2022-01-01 |
| stage3 | Gentoo's current keys | `sqv` | 0 | |
| Portage | shipped | `sqv` | 1 | key binding uses SHA1 |
| Portage | Gentoo's current keys | `sqv` | 0 | |
| stage3 | shipped | `gpg --verify` | 0 | "Note: This key has expired!" |
| stage3 | shipped | `gpgv` | 0 | |

The two runs on the stage3 signature with the shipped key file, with the file names shortened to `stage3.tar.xz`:

```
$ sqv --keyring /keys/gentoo-release.asc.20200704 stage3.tar.xz.asc stage3.tar.xz
Signing key on 13EBBDBEDE7A12775DFDB1BABB572E0E2D182910 is bad:
           The primary key is not live
  because: Expired on 2022-01-01T12:00:02Z
rc=1

$ gpg --batch --verify stage3.tar.xz.asc stage3.tar.xz
gpg: Signature made Sun Dec 13 18:21:04 2026 UTC
gpg:                using RSA key 534E4209AB49EEE1C19D96162C44695DB9F6043D
gpg: Good signature from "Gentoo Linux Release Engineering (Automated Weekly Release Key) <releng@gentoo.org>" [expired]
gpg: Signature notation: manu=2,2.5+1.12,2,2
gpg: Note: This key has expired!
Primary key fingerprint: 13EB BDBE DE7A 1277 5DFD  B1BA BB57 2E0E 2D18 2910
     Subkey fingerprint: 534E 4209 AB49 EEE1 C19D  9616 2C44 695D B9F6 043D
rc=0
```

`sqv-gpg.log` has the complete output of all six runs with the full file names.

## Limits

- The commands ran on the downloaded files directly. No changed `prepare-chroot-base` was built or run.
- `gpg` was run on the stage3 signature only, not on the Portage one.
- The log is an excerpt of a longer run. Its section numbers are those of that run. The sections left out tested a modified tarball, the clearsigned `.DIGESTS` file and `sq verify`. One line that identifies the test host is left out too.
- Section 7 of the log is titled "what the script does today". That refers to the tool and the key file. The script itself runs `gpg --verify` on `.DIGESTS`, not on the detached signature.

Models used: verification by Claude Fable 5.2, text by Claude Fable 5.2.

Written with AI assistance.

===== PROOF PAGE: sqv-gpg.log (verbatim excerpt of the lane's verify.log: environment header and sections 1, 2, 4, 7) =====
=== environment ===
2026-12-14T17:02:08Z
PRETTY_NAME="Fedora Linux 42 (Container Image)"
sequoia-sqv-1.3.0-6.fc42.x86_64
sequoia-sq-1.3.1-11.fc42.x86_64
gnupg2-2.4.9-2.fc42.x86_64
b5c3d4fe87096134d7badee1cdeb8966deb6925dc672850a0e8ed20bcfaa2186  stage3-amd64-systemd-20261213T170451Z.tar.xz
7cc2084a531783c7a4218b7ca7d315f829185f210bd233dc1d59b23ab3731b48  stage3-amd64-systemd-20261213T170451Z.tar.xz.asc
f161165dc053ba740db559c4b3ab841a12702ac74a9faf9fef4349fdc8c7fbd9  stage3-amd64-systemd-20261213T170451Z.tar.xz.DIGESTS
76546b9ac5714f95aa41c17b229f49df602f10c691c71f8d37eb06a42337d99f  portage-20261213.tar.bz2
ba91fba15d18c3951cf8027f799d69402a31fd3efbc15e46e4eab1b18fa63cf5  portage-20261213.tar.bz2.gpgsig
7000bc96201149aa69ff06092c0ed7f054f50605ae29830df8026e76bdfdf052  /g/service-keys.gpg
0fbaf15760f08564fea5f68515ef1627ff6edb2d0aaf390b046e2023024fc38c  /keys/gentoo-release.asc.20200704

=== 1. stage3 detached signature, key file shipped in the repository (2020 copy) ===
$ sqv --keyring /keys/gentoo-release.asc.20200704 stage3-amd64-systemd-20261213T170451Z.tar.xz.asc stage3-amd64-systemd-20261213T170451Z.tar.xz
Signing key on 13EBBDBEDE7A12775DFDB1BABB572E0E2D182910 is bad:
           The primary key is not live
  because: Expired on 2022-01-01T12:00:02Z
rc=1

=== 2. stage3 detached signature, Gentoo's current keys ===
$ sqv --keyring /g/service-keys.gpg stage3-amd64-systemd-20261213T170451Z.tar.xz.asc stage3-amd64-systemd-20261213T170451Z.tar.xz
13EBBDBEDE7A12775DFDB1BABB572E0E2D182910
rc=0

=== 4. Portage snapshot detached signature ===
$ sqv --keyring /keys/gentoo-release.asc.20200704 portage-20261213.tar.bz2.gpgsig portage-20261213.tar.bz2
Signing key on DCD05B71EAB94199527F44ACDB6B8C1F96D8BF6D is not bound:
           Policy rejected non-revocation signature (PrimaryKeyBinding) requiring second pre-image resistance
  because: SHA1 is not considered secure
rc=1

$ sqv --keyring /g/service-keys.gpg portage-20261213.tar.bz2.gpgsig portage-20261213.tar.bz2
DCD05B71EAB94199527F44ACDB6B8C1F96D8BF6D
rc=0

=== 7. gpg with the shipped 2020 key file (what the script does today) ===
$ gpg --batch --verify stage3-amd64-systemd-20261213T170451Z.tar.xz.asc stage3-amd64-systemd-20261213T170451Z.tar.xz
gpg: Signature made Sun Dec 13 18:21:04 2026 UTC
gpg:                using RSA key 534E4209AB49EEE1C19D96162C44695DB9F6043D
gpg: Good signature from "Gentoo Linux Release Engineering (Automated Weekly Release Key) <releng@gentoo.org>" [expired]
gpg: Signature notation: manu=2,2.5+1.12,2,2
gpg: Note: This key has expired!
Primary key fingerprint: 13EB BDBE DE7A 1277 5DFD  B1BA BB57 2E0E 2D18 2910
     Subkey fingerprint: 534E 4209 AB49 EEE1 C19D  9616 2C44 695D B9F6 043D
rc=0

$ gpgv --keyring /tmp/tmp.FHHaYeyMys/pubring.kbx stage3-amd64-systemd-20261213T170451Z.tar.xz.asc stage3-amd64-systemd-20261213T170451Z.tar.xz
gpgv: Signature made Sun Dec 13 18:21:04 2026 UTC
gpgv:                using RSA key 534E4209AB49EEE1C19D96162C44695DB9F6043D
gpgv: Good signature from "Gentoo Linux Release Engineering (Automated Weekly Release Key) <releng@gentoo.org>"
rc=0

===== FINDINGS.md (each fact with its source; internal, not published) =====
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


# Facts: QubesOS/qubes-builder-gentoo#15, revision of 17 Dec 2026 (`[sec:low]`)

Placement: V = visible text, T = the bold Testing and verification fold, F = the plain folds with the decisive lines, X = leave out. Every fact below is on the proof page (PROOF_URL) or in the diff.

## Security grounds (V, first paragraph)
- Attacker: anyone on the network path of a Gentoo template build. By default the build downloads the stage3 list, the stage3 tarball and its signature file over plain HTTP from distfiles.gentoo.org.
- What they control: the stage3 list, the tarball and the signed checksum file (`.DIGESTS`).
- Boundary: the build's signature check. The tarball is extracted as root into the template's root image.
- Precondition: a Gentoo template build. No R4.3 template repository lists a Gentoo template, so this is a template users build themselves. The current check works at all only where root's GnuPG home exists before the build: in a new qubes-builderv2 Fedora executor container it fails for every stage3, before anything is extracted.
- What was shown: in the qubes-builderv2 Fedora 42 executor image, with root's GnuPG home created before the build, `main` extracted a dummy tarball that Gentoo never signed. With this PR the build refused it and extracted nothing. With the PR reverted, the dummy was extracted again.

## Cause (V, one sentence)
- The script verifies the signature of the clearsigned `.DIGESTS` file but takes SHA512 lines from the whole file, including lines appended after the signed part.

## The change (V)
- The stage3 is now verified against the detached signature that Gentoo publishes next to it, as the script already does for the Portage snapshot.
- Both checks use `sqv` against the Gentoo key file, and the Gentoo keys are no longer imported into GnuPG.
- The key file is replaced with Gentoo's current version of the same file, `sec-keys/openpgp-keys-gentoo-release` version 20260125, byte for byte. The four keys in the old copy expired in 2020 and 2022; the new copies expire on 2028-07-01. The SHA512 of the distfile matches the Gentoo repository Manifest. Gentoo's list at https://www.gentoo.org/downloads/signatures/ and keyserver.ubuntu.com give the same fingerprints.
- Two commits: the key update, then the check.

## Why this design (V, only what a maintainer would ask)
- DemiMarie asked on this PR whether Sequoia should be used, and agreed to `sequoia-sqv` in the executor images.
- Unlike gpg, `sqv` rejects the Gentoo signatures when given the expired key copies, and with the default Fedora policy it rejects DSA-1024 signatures. gpg accepts both (gpg printed "Good signature ... [expired]" and exited 0).
- `sqv` needs no GnuPG directory. In a new Fedora builder container, GnuPG 2.4 turns on keyboxd and ignores the keyring option, which is why `main` fails closed there.

## Limits (V, one sentence each, both change the merge decision)
- It needs the qubes-builderv2 change that adds `sequoia-sqv` to the Fedora executor images and to the package list for the Qubes executor (BUILDERV2_PR_URL). Without it, the build stops at the stage3 check with "sqv: command not found", before extracting anything.
- With these key copies, `sqv` will reject signatures made after 2028-07-01, until `keys/` gets newer copies.
- X: the `GENTOO_MIRROR` binary host check still uses gpg; its key has SHA-1 self-signatures, which the default Fedora policy for `sqv` refuses. (Out of scope; only say it if the text needs it.)

## Verification (T: three to five plain sentences)
- Where: qubes-builderv2's podman executor, with the Fedora 42 image built from its Dockerfile with the companion change (`sequoia-sqv` 1.3.0). A local web server stood in for distfiles.gentoo.org.
- Before and after: `main`, with root's GnuPG home created before the build, extracted the dummy tarball behind a forged `.DIGESTS`. With this PR, in a new container, the build refused it and also refused a missing `.asc`, the forged file as `.asc`, a stage3 list naming the file `--help`, a stage3 with one byte changed, and a Portage snapshot with one byte changed. None of the refused files was extracted. (In the Portage case the real stage3 before it was verified and extracted as normal, so do not write that nothing at all was extracted.)
- Normal use: `./qb -t gentoo-minimal template prep` with this PR verified and extracted the stage3 and the Portage snapshot, synced the Gentoo tree and reached the first package build, where the run was stopped. On `main` the same command in the same image stopped at "No public key". The stage3 also verified from distfiles.gentoo.org and gentoo.osuosl.org over the real network.
- Caveat: the qb runs carried a one-line fix for a separate bug. The Portage snapshot listing now has `title` attributes, which stops every build at the snapshot download, `main` too. That fix isn't part of this PR.
- Untested: a full template build, and the Qubes executor.
- Link: the proof page, PROOF_URL.

## Decisive lines (F; one fold per run, verbatim from the proof logs)

Before, `main` (arm A1, `logs/arm-A1-main-forged-digests.log`):
```text
gpg: Good signature from "Gentoo Linux Release Engineering (Automated Weekly Release Key) <email>" [expired]
stage3-amd64-systemd-20261213T170451Z.tar.xz: OK
  --> Extracting Gentoo gentoo stage3...
### install dir: MODIFIED present
```

After, with this PR (arm A2, `logs/arm-A2-final-forged-digests.log`):
```text
  --> Verifying Gentoo gentoo stage3...
Verifying signature:
           Message has been manipulated
    --> Wrong signature for stage3-amd64-systemd-20261213T170451Z.tar.xz
### install dir: MODIFIED absent
```

Normal use, `./qb -t gentoo-minimal template prep` with this PR (`logs/qb-final.log`; the qb timestamp and logger prefix are cut):
```text
  --> Verifying Gentoo gentoo stage3...
13EBBDBEDE7A12775DFDB1BABB572E0E2D182910
  --> Extracting Gentoo gentoo stage3...
  --> Verifying latest Portage...
DCD05B71EAB94199527F44ACDB6B8C1F96D8BF6D
portage-20261216.tar.bz2: OK
>>> Emerging (1 of 31) media-fonts/liberation-fonts-2.1.5::gentoo
```

## Trailers (last lines)
- `Fixes QubesOS/qubes-issues#11386`
- `Requires: BUILDERV2_PR_URL`
- The disclosure sentence is added after the writer, from the lane records.

## Title
`prepare-chroot-base: verify stage3 and Portage with sqv [sec:low]`

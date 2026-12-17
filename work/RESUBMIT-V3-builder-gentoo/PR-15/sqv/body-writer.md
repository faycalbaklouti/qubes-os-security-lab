Anyone on the network path of a Gentoo template build can replace the stage3 tarball and its `.DIGESTS` file and still pass the signature check. The tarball is then extracted as root into the template's root image. By default the build downloads the stage3 list, the tarball and `.DIGESTS` over plain HTTP from distfiles.gentoo.org. I tested this in the qubes-builderv2 Fedora 42 executor image, with root's GnuPG home created before the build. There, `main` extracted a dummy tarball that Gentoo never signed. With this PR the build refused it and extracted nothing. With the PR reverted, the dummy was extracted again.

This only affects users who build a Gentoo template themselves, because no R4.3 template repository lists one. In a new qubes-builderv2 Fedora executor container, the current check fails for every stage3 before anything is extracted.

The script verifies the signature of the clearsigned `.DIGESTS` file. It then takes SHA512 lines from the whole file, including lines appended after the signed part.

This PR verifies the stage3 against the detached signature that Gentoo publishes next to it. The script already does this for the Portage snapshot. As DemiMarie suggested, both checks now use `sqv` with the Gentoo key file, and nothing is imported into GnuPG. `sqv` needs no GnuPG directory. That matters because in a new container GnuPG 2.4 turns on keyboxd and ignores the keyring option, which is why `main` fails there.

The first commit replaces the key file with Gentoo's current `sec-keys/openpgp-keys-gentoo-release` 20260125, byte for byte. The keys in the old copy expired in 2020 and 2022. gpg still accepts signatures from them, but `sqv` rejects them. The SHA512 of the distfile matches the Gentoo repository Manifest. The fingerprints match https://www.gentoo.org/downloads/signatures/ and keyserver.ubuntu.com.

This PR needs BUILDERV2_PR_URL, which adds `sequoia-sqv` to the Fedora executor images and to the package list for the Qubes executor. Without it, the build stops at the stage3 check with "sqv: command not found", before extracting anything. With these key copies, `sqv` will reject signatures made after 2028-07-01 until `keys/` gets newer copies.

<details><summary><strong>Testing and verification</strong></summary>

I ran this in qubes-builderv2's podman executor. I used the Fedora 42 image built with the companion change (`sequoia-sqv` 1.3.0), and a local web server stood in for distfiles.gentoo.org. With this PR, in a new container, the build refused the forged `.DIGESTS`, a missing `.asc`, the forged file used as `.asc`, and a stage3 list naming the file `--help`. It also refused a stage3 or Portage snapshot with one byte changed. Nothing was extracted in any of these cases.

`./qb -t gentoo-minimal template prep` verified and extracted the stage3 and the Portage snapshot, synced the Gentoo tree and reached the first package build, where I stopped it. On `main`, the same command in the same image stopped at "No public key". The stage3 also verified from distfiles.gentoo.org and gentoo.osuosl.org over the real network. The qb runs carried a one-line fix for a separate bug, which is not part of this PR. The Portage snapshot listing now has `title` attributes, and that stops every build at the snapshot download, on `main` too.

I didn't test a full template build or the Qubes executor. Full logs are on PROOF_URL.

</details>

<details><summary>Before, main, forged .DIGESTS</summary>

```text
gpg: Good signature from "Gentoo Linux Release Engineering (Automated Weekly Release Key) <email>" [expired]
stage3-amd64-systemd-20261213T170451Z.tar.xz: OK
  --> Extracting Gentoo gentoo stage3...
### install dir: MODIFIED present
```

</details>

<details><summary>After, this PR, forged .DIGESTS</summary>

```text
  --> Verifying Gentoo gentoo stage3...
Verifying signature:
           Message has been manipulated
    --> Wrong signature for stage3-amd64-systemd-20261213T170451Z.tar.xz
### install dir: MODIFIED absent
```

</details>

<details><summary>Normal use, ./qb -t gentoo-minimal template prep with this PR</summary>

```text
  --> Verifying Gentoo gentoo stage3...
13EBBDBEDE7A12775DFDB1BABB572E0E2D182910
  --> Extracting Gentoo gentoo stage3...
  --> Verifying latest Portage...
DCD05B71EAB94199527F44ACDB6B8C1F96D8BF6D
portage-20261216.tar.bz2: OK
>>> Emerging (1 of 31) media-fonts/liberation-fonts-2.1.5::gentoo
```

</details>

Fixes QubesOS/qubes-issues#11386
Requires: BUILDERV2_PR_URL

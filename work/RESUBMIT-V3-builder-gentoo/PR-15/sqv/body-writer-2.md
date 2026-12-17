An attacker on the network path of a Gentoo template build can get a stage3 that Gentoo never signed extracted as root into the template's root image. By default the build downloads the stage3 list, the tarball and its `.DIGESTS` file over plain HTTP. I showed this in the qubes-builderv2 Fedora 42 executor, with root's GnuPG home created before the build. In a new executor container, the current check fails for every stage3 before anything is extracted.

The script verifies the signature of the clearsigned `.DIGESTS` file, but it takes the SHA512 lines from the whole file, including lines appended after the signed part.

The build now verifies the stage3 against the detached signature that Gentoo publishes next to it, as it already does for the Portage snapshot. Both checks use `sqv` with the Gentoo key file, and the keys are no longer imported into GnuPG. I used `sqv`, as agreed with @DemiMarie, because it needs no GnuPG home and, unlike gpg, rejects signatures when the key copy has expired. The key file is now Gentoo's current `sec-keys/openpgp-keys-gentoo-release` (20260125), byte for byte, because the keys in the old copy expired in 2020 and 2022.

There are two limits:
- It needs BUILDERV2_PR_URL, which adds `sequoia-sqv` to the executor images. Without it, the build stops at the stage3 check with "sqv: command not found", before extracting anything.
- With these key copies, `sqv` will reject signatures made after 2028-07-01 until `keys/` gets newer copies.

<details><summary><strong>Testing and verification</strong></summary>

I ran this in qubes-builderv2's podman executor. I used the Fedora 42 image built with the companion change, and a local web server stood in for distfiles.gentoo.org. On `main`, the build extracted a dummy tarball behind a forged `.DIGESTS`. With the fix, the build refused that tarball and extracted nothing. It also refused a missing `.asc`, the forged file as `.asc`, a stage3 list naming the file `--help`, and a stage3 or Portage snapshot with one byte changed. `./qb -t gentoo-minimal template prep` verified and extracted the stage3 and the Portage snapshot, then reached the first package build, where I stopped it. On `main`, the same command stopped at "No public key". The stage3 also verified from distfiles.gentoo.org and gentoo.osuosl.org over the real network. The qb runs carried a one-line fix for a separate bug at the Portage snapshot download, which also stops `main`. That fix is not included here. I didn't test a full template build or the Qubes executor. The full logs are at PROOF_URL.

</details>

<details><summary>Before, on main, with a forged .DIGESTS</summary>

```text
gpg: Good signature from "Gentoo Linux Release Engineering (Automated Weekly Release Key) <email>" [expired]
stage3-amd64-systemd-20261213T170451Z.tar.xz: OK
  --> Extracting Gentoo gentoo stage3...
### install dir: MODIFIED present
```

</details>

<details><summary>After, with the same forged file</summary>

```text
  --> Verifying Gentoo gentoo stage3...
Verifying signature:
           Message has been manipulated
    --> Wrong signature for stage3-amd64-systemd-20261213T170451Z.tar.xz
### install dir: MODIFIED absent
```

</details>

<details><summary>Normal use, ./qb -t gentoo-minimal template prep</summary>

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

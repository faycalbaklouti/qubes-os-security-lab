An attacker on the network path of a Gentoo template build can make the build extract a stage3 tarball that Gentoo never signed into the template's root image, as root. By default the build downloads the stage3 list, the tarball and its signed checksum file over plain HTTP. The script checks the signature on the clearsigned `.DIGESTS` file, but it takes SHA512 lines from the whole file, including lines added after the signed part. In the qubes-builderv2 Fedora 42 executor image, with root's GnuPG home created before the build, `main` extracted a dummy tarball behind a forged `.DIGESTS`. With both commits applied, the build refused it and extracted nothing.

Only users who build a Gentoo template themselves are affected, because no R4.3 template repository lists one. The current check also needs root's GnuPG home to exist before the build. In a new Fedora builder container it fails for every stage3 before anything is extracted.

The stage3 is now verified against the detached signature that Gentoo publishes next to it, as the script already does for the Portage snapshot. Both checks use `sqv` against the Gentoo key file, so the keys are no longer imported into GnuPG. The first commit replaces the key file with Gentoo's current `sec-keys/openpgp-keys-gentoo-release` 20260125, byte for byte. The old copy's keys expired in 2020 and 2022, and the new ones expire on 2028-07-01.

We agreed earlier in this discussion to put `sequoia-sqv` in the executor images. Unlike gpg, `sqv` rejects Gentoo's signatures when given the expired key copies. It also needs no GnuPG directory, so it works in a new container where GnuPG 2.4 turns on keyboxd and ignores the keyring option.

Two limits:
- It needs BUILDERV2_PR_URL, which adds `sequoia-sqv` to the Fedora executor images and to the Qubes executor package list. Without it, the build stops at the stage3 check with "sqv: command not found", before extracting anything.
- With these key copies, `sqv` will reject signatures made after 2028-07-01 until `keys/` gets newer copies.

<details><summary><strong>Testing and verification</strong></summary>

I ran the build in qubes-builderv2's podman executor, using the Fedora 42 image built with the companion change (`sequoia-sqv` 1.3.0) and a local web server in place of distfiles.gentoo.org. In a new container with both commits, the build refused the forged `.DIGESTS`, a missing `.asc`, the forged file as `.asc`, a stage3 list naming the file `--help`, a stage3 with one byte changed and a Portage snapshot with one byte changed, and it extracted none of the refused files. `./qb -t gentoo-minimal template prep` verified and extracted the stage3 and the Portage snapshot and reached the first package build, where I stopped it. On `main` the same command stopped at "No public key", and the stage3 also verified from distfiles.gentoo.org and gentoo.osuosl.org over the real network. The qb runs carried a one-line fix, not included here, for a separate bug: the Portage snapshot listing now has `title` attributes, which stops every build at the snapshot download. I didn't test a full template build or the Qubes executor, and the logs are at PROOF_URL.

</details>

<details><summary>Before, <code>main</code>, forged <code>.DIGESTS</code></summary>

```text
gpg: Good signature from "Gentoo Linux Release Engineering (Automated Weekly Release Key) <email>" [expired]
stage3-amd64-systemd-20261213T170451Z.tar.xz: OK
  --> Extracting Gentoo gentoo stage3...
### install dir: MODIFIED present
```

</details>

<details><summary>After, forged <code>.DIGESTS</code></summary>

```text
  --> Verifying Gentoo gentoo stage3...
Verifying signature:
           Message has been manipulated
    --> Wrong signature for stage3-amd64-systemd-20261213T170451Z.tar.xz
### install dir: MODIFIED absent
```

</details>

<details><summary>After, <code>./qb -t gentoo-minimal template prep</code></summary>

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

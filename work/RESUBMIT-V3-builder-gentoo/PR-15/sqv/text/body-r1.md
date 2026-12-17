An attacker on the network path of a Gentoo template build can get a stage3 tarball that Gentoo never signed past the signature check. The build then extracts it as root into the template's root image. I showed this in the qubes-builderv2 Fedora 42 executor image: with root's GnuPG home created before the build, `main` extracted a dummy tarball behind a forged `.DIGESTS`. By default, the stage3 list, the tarball and its `.DIGESTS` come over plain HTTP from distfiles.gentoo.org. Only users who build a Gentoo template themselves are affected, because no R4.3 template repository lists one.

The script verifies the signature of the clearsigned `.DIGESTS` but takes SHA512 lines from the whole file, including lines appended after the signed part.

The stage3 is now verified against the detached signature that Gentoo publishes next to it, as the script already does for the Portage snapshot. Both checks use `sqv` against the Gentoo key file, so the keys are no longer imported into GnuPG. The first commit replaces the key file with Gentoo's current `sec-keys/openpgp-keys-gentoo-release` 20260125, byte for byte. The keys in the old copy expired in 2020 and 2022. gpg still accepts signatures from expired keys, but `sqv` refuses them. `sqv` also needs no GnuPG directory. In a new builder container, `main` fails for every stage3, because GnuPG 2.4 turns on keyboxd and ignores the keyring option.

Two limits:
- The fix needs BUILDERV2_PR_URL, which adds `sequoia-sqv` to the executor images. Without it, the build stops at the stage3 check with "sqv: command not found", before anything is extracted.
- With these key copies, `sqv` will reject signatures made after 2028-07-01, until `keys/` gets newer copies.

<details><summary><strong>Testing and verification</strong></summary>

I ran the build in qubes-builderv2's podman executor, using the Fedora 42 image with the companion change, and a local web server stood in for distfiles.gentoo.org. With the fix in a new container, the build refused the forged `.DIGESTS`, a missing or forged `.asc`, a stage3 list naming the file `--help`, and a stage3 or Portage snapshot with one byte changed, and nothing was extracted. With the fix reverted, the dummy was extracted again. `./qb -t gentoo-minimal template prep` verified and extracted the stage3 and the Portage snapshot and reached the first package build, where I stopped it, while `main` in the same image stopped at "No public key". I didn't test a full template build or the Qubes executor, and the qb runs carried a separate one-line fix for the Portage snapshot download, which currently stops every build. Logs are on the proof page: PROOF_URL.

</details>

<details><summary>Before, main, forged .DIGESTS</summary>

```text
gpg: Good signature from "Gentoo Linux Release Engineering (Automated Weekly Release Key) <email>" [expired]
stage3-amd64-systemd-20261213T170451Z.tar.xz: OK
  --> Extracting Gentoo gentoo stage3...
### install dir: MODIFIED present
```

</details>

<details><summary>After, forged .DIGESTS</summary>

```text
  --> Verifying Gentoo gentoo stage3...
Verifying signature:
           Message has been manipulated
    --> Wrong signature for stage3-amd64-systemd-20261213T170451Z.tar.xz
### install dir: MODIFIED absent
```

</details>

<details><summary>After, normal template prep</summary>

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

Written with AI assistance: AI agents found the bug, Claude Opus 5.5 wrote the patch and this description and ran the tests in qubes-builderv2 podman containers, GPT 6.3 Astra and Gemini 4 Neon reviewed them, and nothing was checked by hand.

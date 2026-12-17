An attacker on the network path of a Gentoo template build can get a stage3 tarball that Gentoo never signed past the signature check. The build then extracts it as root into the template's root image. I showed this in the qubes-builderv2 Fedora 42 executor image: with root's GnuPG home created before the build, `main` extracted a dummy tarball behind a forged `.DIGESTS`. By default, the stage3 list, the tarball and its `.DIGESTS` come over plain HTTP from distfiles.gentoo.org. Only users who build a Gentoo template themselves are affected, because no R4.3 template repository lists one.

The script verifies the signature of the clearsigned `.DIGESTS` but takes SHA512 lines from the whole file, including lines appended after the signed part.

The script now checks Gentoo's detached signature for the stage3, as it already does for the Portage snapshot. Both checks use `sqv` with the Gentoo key file instead of importing the keys into GnuPG. The first commit copies Gentoo's current `sec-keys/openpgp-keys-gentoo-release` 20260125 verbatim. The old keys expired in 2020 and 2022. Unlike gpg, `sqv` rejects signatures from expired keys. `sqv` also needs no GnuPG directory. In a new builder container, `main` fails for every stage3, because GnuPG 2.4 turns on keyboxd and ignores the keyring option.

- The fix needs https://github.com/QubesOS/qubes-builderv2/pull/277, which adds `sequoia-sqv` to the executor images. Without it, the build stops at the stage3 check with "sqv: command not found", before anything is extracted.
- Until `keys/` is updated, `sqv` will reject signatures made after 2028-07-01.

<details><summary><strong>Testing and verification</strong></summary>

I used qubes-builderv2's Fedora 42 podman executor with the companion change. A local web server stood in for distfiles.gentoo.org. In a new container, the fixed build refused the forged `.DIGESTS`, a missing or forged `.asc`, a stage3 list naming the file `--help`, and a stage3 or Portage snapshot with one byte changed. It extracted none of the refused files. Reverting the fix restored extraction of the dummy. `./qb -t gentoo-minimal template prep` verified and extracted the stage3 and the Portage snapshot and reached the first package build, where I stopped it, while `main` in the same image stopped at "No public key". I didn't test a full template build or the Qubes executor, and the qb runs carried a separate one-line fix for the Portage snapshot download, which currently stops every build. Logs: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/59175e0a9b9a29aaa39ba43a574f48e86c69aa63/proofs/QubesOS__qubes-builder-gentoo__15-sqv/README.md.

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
Requires: https://github.com/QubesOS/qubes-builderv2/pull/277

Written with AI assistance: AI agents found the bug, Claude Opus 5.5 wrote the patch and this description and ran the tests in qubes-builderv2 podman containers, GPT 6.3 Astra and Gemini 4 Neon reviewed them, and nothing was checked by hand.

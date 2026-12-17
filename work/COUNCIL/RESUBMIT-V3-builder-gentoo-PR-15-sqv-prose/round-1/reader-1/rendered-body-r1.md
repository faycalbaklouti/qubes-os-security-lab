An attacker on the network path of a Gentoo template build can get a stage3 tarball that Gentoo never signed past the signature check. The build then extracts it as root into the template's root image. In the qubes-builderv2 Fedora 42 executor image, with root's GnuPG home already present, `main` extracted a dummy tarball behind a forged `.DIGESTS`. By default, the stage3 list, the tarball and its `.DIGESTS` come over plain HTTP from distfiles.gentoo.org. Only users who build a Gentoo template themselves are affected, because no R4.3 template repository lists one.

The script verifies the signature of the clearsigned `.DIGESTS` but takes SHA512 lines from the whole file, including lines appended after the signed part.

The script now checks Gentoo's detached signature for the stage3, as it already does for the Portage snapshot. Both checks use `sqv` with the Gentoo key file instead of importing the keys into GnuPG. The first commit copies Gentoo's current `sec-keys/openpgp-keys-gentoo-release` 20260125 verbatim. The old keys expired in 2020 and 2022. Unlike gpg, `sqv` rejects signatures from expired keys. `sqv` also needs no GnuPG directory. In a new builder container, `main` fails for every stage3, because GnuPG 2.4 turns on keyboxd and ignores the keyring option.

- The fix needs BUILDERV2_PR_URL, which adds `sequoia-sqv` to the executor images. Without it, the build stops at the stage3 check with "sqv: command not found", before anything is extracted.
- Until `keys/` is updated, `sqv` will reject signatures made after 2028-07-01.

[collapsed: Testing and verification]

[collapsed: Before, main, forged .DIGESTS]

[collapsed: After, forged .DIGESTS]

[collapsed: After, normal template prep]

Fixes QubesOS/qubes-issues#11386
Requires: BUILDERV2_PR_URL

Written with AI assistance: AI agents found the bug, Claude Opus 5.5 wrote the patch and this description and ran the tests in qubes-builderv2 podman containers, GPT 6.3 Astra and Gemini 4 Neon reviewed them, and nothing was checked by hand.

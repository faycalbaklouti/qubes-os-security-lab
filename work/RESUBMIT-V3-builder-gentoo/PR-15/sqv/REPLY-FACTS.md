# Facts for the reply on QubesOS/qubes-builder-gentoo#15

Thread:
- DemiMarie, 14 Dec: "Should Sequoia be used instead?"
- Ours, 14 Dec: yes. The switch needs current copies of the Gentoo keys and `sequoia-sqv` in the qubes-builderv2 executor images. We asked which option she wanted.
- Ours, 16 Dec: we kept gpg for now, for that reason.
- DemiMarie, 17 Dec 00:15 UTC, the comment this answers: "`sequoia-sqv` in the images is a good idea."

What changed:
- BUILDERV2_PR_URL adds `sequoia-sqv` to the Fedora executor images and to the package list for the Qubes executor.
- This PR now checks the stage3 and the Portage snapshot with `sqv` against current copies of Gentoo's release keys. The 2020 copies in `keys/` had expired, and they are replaced by Gentoo's current version of the same file.
- This PR requires the qubes-builderv2 one. Without it the build stops at the stage3 check, before extracting anything.

Not done, and why:
- The `GENTOO_MIRROR` binary host check keeps gpg. Its key has SHA-1 self-signatures, which the default Fedora policy for `sqv` refuses, and it isn't part of the stage3 fix.

Tone: a factual update answering her comment, two or three sentences, no question, no offer. Link the qubes-builderv2 PR. The disclosure line is added after the writer.

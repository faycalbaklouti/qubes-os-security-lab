Gentoo template builds use plain HTTP by default. An attacker on the download path controls the stage3 list, tarball and signed checksum file. They can bypass the signature check and have the build extract their own tarball as root into the template. In qubes-builderv2's Fedora executor image, `main` extracted a dummy tarball that Gentoo never signed.

No R4.3 template repository lists a Gentoo template. The stage3 check must otherwise work. In a new qubes-builderv2 Fedora executor container it currently fails for every stage3, before anything is extracted, because gpg 2.4 there ignores the script's keyring option. This separate bug fails closed. The check works where root's GnuPG home exists before the build, or with a gpg that doesn't default to keyboxd, such as Ubuntu's.

The build verifies the clearsigned digests file but trusts SHA512 lines from the whole file, including those appended after the signature. Gentoo's signed stage3 list has no SHA512 section of its own. Served as the digests file, it passes both checks with an appended hash.

The build now downloads the detached signature that Gentoo publishes next to each stage3 and verifies the tarball against it, as it already does for the Portage snapshot.  The build passes both full paths so gpg won't read a name starting with a dash from the unverified stage3 list as an option. A mirror set in `GENTOO_DISTFILES` must now serve the `.asc` instead of the `.DIGESTS`, which Gentoo mirrors already do.

[collapsed: Testing and verification]

[collapsed: Decisive lines]

Fixes QubesOS/qubes-issues#11386

Written with AI assistance: AI agents found the bug, wrote the patch and this description and ran the tests in a qubes-builderv2 container, and nothing was checked by hand.

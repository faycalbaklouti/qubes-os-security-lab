Gentoo template builds use plain HTTP by default. An attacker on the download path controls the stage3 list, tarball and signed checksum file. They can bypass the signature check and have the build extract their own tarball as root into the template. I showed this in qubes-builderv2's Fedora executor image: `main` extracted a dummy tarball that Gentoo never signed.

No R4.3 template repository lists a Gentoo template. The stage3 check must also work at all. In a new qubes-builderv2 Fedora executor container it currently fails for every stage3, before anything is extracted, because gpg 2.4 there ignores the script's keyring option. The check works where root's GnuPG home exists before the build, or with a gpg that doesn't default to keyboxd, such as Ubuntu's.

The build verifies the clearsigned digests file but trusts SHA512 lines from the whole file, including those appended after the signature. Gentoo's signed stage3 list has no SHA512 section of its own. Served as the digests file, it passes both checks with an appended hash.

The build now downloads the detached signature that Gentoo publishes next to each stage3 and verifies the tarball against it, as it already does for the Portage snapshot.  The build passes both full paths so gpg won't read a name starting with a dash from the unverified stage3 list as an option. A mirror set in `GENTOO_DISTFILES` must now serve the `.asc` instead of the `.DIGESTS`, which Gentoo mirrors already do.

<details><summary><strong>Testing and verification</strong></summary>

I used qubes-builderv2's podman executor with an image built from its Fedora Dockerfile and created root's GnuPG home before the build. A local server stood in for distfiles.gentoo.org and served Gentoo's signed stage3 list plus the dummy tarball's hash as `.DIGESTS`. `main` extracted it. With the fix the build refused it, whether the server gave Gentoo's real signature, the forged file as the signature, no signature, or a list naming the stage3 `--help`. `./qb -t gentoo-minimal template prep` verified and extracted the real stage3 on `main` and with the fix. The fix also did so with `GENTOO_DISTFILES=https://gentoo.osuosl.org`. All three runs stopped at the Portage snapshot download due to a separate file name bug. I didn't test the Qubes executor or a full template build, and all logs, scripts and image layers are on https://github.com/faycalbaklouti/qubes-os-security-lab/blob/135db2a497d959ad5d386cb022ae6d722ccfc8f8/proofs/QubesOS__qubes-builder-gentoo__15-detached-signature/README.md.

</details>

<details><summary>Decisive lines</summary>

Before, `main`:
```text
gpg: Good signature from "Gentoo Linux Release Engineering (Automated Weekly Release Key) <releng@gentoo.org>" [expired]
stage3-amd64-systemd-20261213T170451Z.tar.xz: OK
  --> Extracting Gentoo gentoo stage3...
### install dir: MODIFIED present
```

After, with Gentoo's real `.asc`:
```text
gpg: BAD signature from "Gentoo Linux Release Engineering (Automated Weekly Release Key) <releng@gentoo.org>" [expired]
    --> Wrong signature for stage3-amd64-systemd-20261213T170451Z.tar.xz
### install dir: MODIFIED absent
```

Normal use, with the real files:
```text
gpg: Good signature from "Gentoo Linux Release Engineering (Automated Weekly Release Key) <releng@gentoo.org>" [expired]
  --> Extracting Gentoo gentoo stage3...
  --> Downloading latest Portage...
```

</details>

Fixes QubesOS/qubes-issues#11386

Written with AI assistance: AI agents found the bug, wrote the patch and this description and ran the tests in a qubes-builderv2 container, and nothing was checked by hand.

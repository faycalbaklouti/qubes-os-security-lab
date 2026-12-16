An attacker on the network path of a Gentoo template build, which downloads over plain HTTP by default, controls the stage3 list, the tarball and its signed checksum file, and can get a tarball of their own past the signature check and extracted as root into the template. I showed this in qubes-builderv2's Fedora executor image, with a local web server answering for distfiles.gentoo.org: `main` extracted a dummy tarball that Gentoo never signed.

This needs a Gentoo template build, and no R4.3 template repository lists a Gentoo template. The stage3 check must also work at all. In a new qubes-builderv2 Fedora executor container it currently fails for every stage3, before anything is extracted, because gpg 2.4 there ignores the script's keyring option. That is a separate, fail-closed bug and stays out of this PR. The check works where root's GnuPG home exists before the build, or with a gpg that doesn't default to keyboxd, such as Ubuntu's.

The check verifies the signature of the clearsigned digests file, then takes SHA512 lines from the whole file, so a hash line appended after the signature is trusted. Gentoo's signed stage3 list has no SHA512 section of its own. Served as the digests file with a hash line appended, it gets a good signature and the appended hash passes.

The build now downloads the detached signature that Gentoo publishes next to each stage3 and verifies the tarball against it, as it already does for the Portage snapshot. Nothing is left to parse. Both files are passed with their full path. The file name comes from the stage3 list, which isn't verified, and gpg would read a name starting with a dash as an option. A mirror set in `GENTOO_DISTFILES` must now serve the `.asc` instead of the `.DIGESTS`, which Gentoo mirrors already do.

<details><summary><strong>Testing and verification</strong></summary>

I ran this with qubes-builderv2's podman executor, in an image built from its Fedora Dockerfile with root's GnuPG home created before the build, so the stage3 check works at all. With the local web server serving Gentoo's signed stage3 list plus a dummy tarball's hash as the digests file, `main` extracted the dummy tarball. With the fix the build refused it, whether the server gave Gentoo's real signature, the forged file as the signature, no signature, or a list naming the stage3 `--help`. `./qb -t gentoo-minimal template prep` with the real files, and with `GENTOO_DISTFILES=https://gentoo.osuosl.org`, verified and extracted the stage3 with the fix as on `main`, then stopped at the Portage snapshot download on both (a separate bug in the snapshot file name). I didn't test the Qubes executor or a full template build, and all logs, scripts and image layers are on PROOF_URL.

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

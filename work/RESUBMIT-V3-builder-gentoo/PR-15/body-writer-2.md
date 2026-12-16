Anyone on the network path of a Gentoo template build controls the stage3 list, the stage3 tarball and its `.DIGESTS` file, because the build fetches them from distfiles.gentoo.org over plain HTTP. The stage3 check should let only a stage3 that Gentoo signed into the template, but it verifies the signature on `.DIGESTS` and then reads SHA512 lines from the whole file, so a hash line appended after the signature is trusted and the tarball is extracted as root. Only Gentoo template builds are affected, and no R4.3 template repository lists one. The check must also work at all, which it currently doesn't in a new qubes-builderv2 Fedora executor container: gpg 2.4 there ignores the script's `--keyring` and refuses every stage3 before anything is extracted (a separate bug, kept out of this PR). In that executor image, with a local web server answering for distfiles.gentoo.org, `main` extracted a dummy tarball that Gentoo never signed; with the fix the build refused it.

The build now downloads the detached `.asc` that Gentoo publishes next to each stage3 and verifies the tarball against it, as it already does for the Portage snapshot. Nothing is parsed from the signed file any more, so the hash check goes. Both files are passed with their full path: the file name comes from the stage3 list, which isn't verified, and gpg would read a name starting with a dash as an option. A mirror set in `GENTOO_DISTFILES` must now serve the `.asc`; the Gentoo mirrors I checked do. Like any detached-signature check, this accepts any stage3 that Gentoo signed, an older one included.

<details><summary><strong>Testing and verification</strong></summary>

I ran this in qubes-builderv2 `12fc331` with its podman executor, in an image built from its Fedora Dockerfile with root's GnuPG home created before the build, since the stage3 check fails for every stage3 without it. A web server answering for distfiles.gentoo.org served Gentoo's signed stage3 list with a dummy tarball's hash appended as `.DIGESTS`: `main` extracted the dummy tarball, and the fix refused it with Gentoo's real `.asc`, with the forged file served as the `.asc`, with no `.asc`, and with a list naming the stage3 `-h` or `--help`. `./qb -t gentoo-minimal template prep` with the real files, and again with `GENTOO_DISTFILES=https://gentoo.osuosl.org`, verified and extracted the stage3 on `main` and with the fix; every run then stops at the Portage snapshot download, on `main` too (separate bug). I didn't test the Qubes executor or a full template build. Logs, scripts and image layers: PROOF_URL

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

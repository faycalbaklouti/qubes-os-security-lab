Anyone on the network path of a Gentoo template build can make it extract a stage3 tarball of their own as root. The build downloads the stage3 list, the tarball and its `.DIGESTS` file from `http://distfiles.gentoo.org` over plain HTTP, and the signature check is what should keep an unsigned stage3 out of the template. I showed this in the qubes-builderv2 Fedora executor: with a local web server answering for distfiles.gentoo.org, `main` extracted a dummy tarball that Gentoo never signed, and with this change the build refused it.

The check verifies the signature of the clearsigned `.DIGESTS`, but then takes SHA512 lines from the whole file, so a hash line appended after the signature is trusted. An attacker serves any file Gentoo clearsigned, for example the stage3 list itself, with the hash of their tarball appended.

This change verifies the tarball against the detached `.asc` that Gentoo publishes next to it, as the script already does for the Portage snapshot. The hash check and the `pushd`/`popd` around it go away. Both files are passed with their full path: the file name comes from the stage3 list, which isn't verified, and gpg would read a name starting with a dash as an option.

A mirror set in `GENTOO_DISTFILES` must now serve the `.asc` instead of `.DIGESTS`; Gentoo mirrors carry both. The check still accepts any stage3 Gentoo signed, an older one included, and gpg still accepts the expired release key in `keys/`, as on `main`.

<details><summary><strong>Testing and verification</strong></summary>

I ran this with qubes-builderv2 `12fc331` and its podman executor, in an image built from its Fedora Dockerfile (Fedora 42, GnuPG 2.4.9), not on a Qubes OS system. With a web server answering for distfiles.gentoo.org that served Gentoo's signed stage3 list with a dummy tarball's hash appended as `.DIGESTS`, `main` extracted the dummy tarball; the fix refused it with Gentoo's real `.asc`, with the forged file served as the `.asc`, with no `.asc` at all, and with a list that names the stage3 `-h` or `--help`. `./qb -t gentoo-minimal template prep` with the real files, and with `GENTOO_DISTFILES=https://gentoo.osuosl.org`, verified and extracted the stage3 on `main` and with the fix; every run then stops at the Portage snapshot download, on `main` too, because the script picks a broken file name from the changed listing. I didn't test the Qubes executor or a full template build. Note that in a fresh executor container the stage3 check fails for every stage3 on `main` and with the fix, because gpg 2.4 there ignores `--keyring` in favour of keyboxd, so my runs create root's GnuPG home before the build; I think that's a separate bug. Logs, scripts and image layers: PROOF_URL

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

Normal use, the fix with the real files:

```text
gpg: Good signature from "Gentoo Linux Release Engineering (Automated Weekly Release Key) <releng@gentoo.org>" [expired]
  --> Extracting Gentoo gentoo stage3...
  --> Downloading latest Portage...
```

</details>

Fixes QubesOS/qubes-issues#11386

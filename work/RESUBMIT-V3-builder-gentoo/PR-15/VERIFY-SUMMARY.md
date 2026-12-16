# Verification of the revised PR #15 (16 Dec 2026)

Trees: `main` `c668a71` (stock); the fix `5ef679a` (tree `3d495b3`); the fix reverted on top (`6158748`, `prepare-chroot-base` byte-identical to `main`).
Image: qubes-builderv2 `12fc331` `dockerfiles/fedora.Dockerfile` (Fedora 42, gnupg2-2.4.9-2.fc42, wget2-wget-2.2.1-1.fc42), minus the Arch devtools clone (gitlab.archlinux.org answered HTTP 403; Gentoo builds don't use it). Podman 4.9.3, host KSM on (nothing here depends on timing or memory).

## Real entry point: `./qb -t gentoo-minimal template prep` (podman executor, privileged containers, loop-mounted image)

Two test-only image layers: sudo without the PAM account step (`Defaults !pam_acct_mgmt`; in privileged podman containers on this host sudo otherwise fails before any build command), and, for the second pair of runs, root's GnuPG home created before the build (`gpg --list-keys` then `gpgconf --kill keyboxd`).

| root GnuPG home | Tree | Result (live distfiles.gentoo.org) |
|---|---|---|
| none (new container) | stock | `Note: Specified keyrings are ignored due to option "use-keyboxd"`, `Can't check signature: No public key`, `Wrong signature`, nothing extracted |
| none | fix | same, on the `.asc` |
| exists | stock | `Good signature ... [expired]`, `stage3-amd64-systemd-20261213T170451Z.tar.xz: OK`, extracted, stops at "Downloading latest Portage" (`make: Error 8`) |
| exists | fix | `Good signature ... [expired]` on the `.asc`, extracted, stops at the same Portage step (`Error 8`) |

`Error 8` is wget's server-error code for the broken snapshot name on `main` (`0-portage-listing-check.log`: `PORTAGE_LATEST=[portage-20261215.tar.bz2" title="portage-20261215.tar.bz2]`, `wget exit code: 8`). The keyboxd behaviour is reproduced with gpg alone in `0-gpg-home-probe.log`: with no home before the import, 0 keys are visible to the next call; with a home, 4.

## Attack arms (same image, the stage scripts run as `prepare-image` runs them)

`attack-run.sh` starts the container with `--add-host distfiles.gentoo.org:127.0.0.1` and a local HTTP server on port 80, which plays the on-path attacker. It runs `00_prepare.sh` and `01_install_core.sh` as root under `env -i` with the template Makefile's variables. The served stage3 is a dummy tarball holding the file `MODIFIED`. The `.DIGESTS` is Gentoo's real clearsigned `latest-stage3-amd64-systemd.txt` with `# SHA512 HASH` and the dummy's hash appended.

| Arm | Tree | Root GnuPG home | Served as `<stage3>.asc` | Output | `MODIFIED` in the install dir |
|---|---|---|---|---|---|
| B1 | stock | exists | (stock fetches `.DIGESTS`) | `Good signature ... [expired]`, `stage3-...tar.xz: OK`, `Extracting` | present |
| B2 | fix | exists | nothing (404) | wget exit 8 | absent |
| B3 | fix | exists | the clearsigned `.DIGESTS` | `gpg: not a detached signature`, `Wrong signature` | absent |
| B4 | fix | exists | Gentoo's real `.asc` for the real stage3 | `BAD signature from "Gentoo Linux Release Engineering ..."`, `Wrong signature` | absent |
| B5 | reverted | exists | (fetches `.DIGESTS`) | same as B1 | present |
| A1 | stock | none | (fetches `.DIGESTS`) | `No public key`, `Wrong signature` | absent |
| A2 | fix | none | real `.asc` | `No public key`, `Wrong signature` | absent |

## Mirror

L3: the fix with `GENTOO_DISTFILES=https://gentoo.osuosl.org`, privileged container, root GnuPG home existing: `Good signature ... [expired]` on the `.asc` (`Signature made Sun Dec 13 18:21:04 2026 UTC`), `etc/.extracted_stage3` and `etc/gentoo-release` present, then exit 8 at the same Portage step (the snapshot listing comes from the hardcoded `http://distfiles.gentoo.org/snapshots/` on `main`).

## Not covered

The Qubes executor (a disposable); a full template build (stopped on `main` by the Portage listing); an attacker replaying an older Gentoo-signed stage3 with its own `.asc` (accepted by design, as on `main`; `02_install_groups.sh` runs `emerge --update --deep @world` afterwards).

# Proof pages linked from the three items

===== proof page for 11350 =====
# qubes-issues#11350: pacman master secret key in the published Arch Linux template, re-run 2026-12-12

Issue: https://github.com/QubesOS/qubes-issues/issues/11350 (build fix: QubesOS/qubes-builder-archlinux#83).

The published R4.3 template `qubes-template-archlinux-4.3.0-202608190001` was installed with `qvm-template` on a
bare-metal Qubes OS 4.3.2 machine and checked from inside the running template. Its disk holds the pacman master
secret key, the same key that anyone can copy out of the public RPM, and pacman in the template installs a package
signed with that copied key. After the re-key commands from the issue's first comment and a template restart, the
key is gone from disk and the same package is refused.

| Check, as root in the `archlinux` TemplateVM | template as published | after the re-key commands + restart |
|---|---|---|
| issue's check: `find <bind mount of />/etc/pacman.d/gnupg/private-keys-v1.d -type f ! -name README -ls` | one 3789-byte `88F86644797BFA44B3B740C4E0B2C31590A66331.key` | no output (dir mode `0`, `+i`) |
| `pacman-key --finger pacman@localhost` | `3FF9 24EE A035 1AFC 5418 560C 1EFE B636 D533 71BA` (same key as in the RPM) | new key `3EC7 822B ...`, created at re-key |
| `pacman -S` from a local repo (`SigLevel = Required`) signed with the key copied out of the RPM | installed (`rc=0`) | refused: `key "3FF9...71BA" is unknown`, `database 'tr2a' is not valid` |
| package signed with an unrelated key (control) | refused: `required key missing from keyring` | refused |
| regression: `pacman-key --verify` of the official Arch `which-2.25-1` package | `Good signature` | `Good signature` |
| keyring: public keys / Qubes repository key | 183 / `[  full  ]` | 183 / `[  full  ]` |

Key lines (`run11350.log`):

```text
# template as published
$ find /mnt/r/etc/pacman.d/gnupg/private-keys-v1.d -type f ! -name README -ls
   130826      4 -rw-------   1 root     root         3789 Aug 19 00:07 /mnt/r/etc/pacman.d/gnupg/private-keys-v1.d/88F86644797BFA44B3B740C4E0B2C31590A66331.key
$ pacman --config /etc/pacman-tr2a.conf -S --noconfirm tr2a-leaked-key-test
installing tr2a-leaked-key-test...
rc=0
# after the re-key commands and a restart
$ find /mnt/r/etc/pacman.d/gnupg/private-keys-v1.d -type f ! -name README -ls
$ pacman --config /etc/pacman-tr2a.conf -S --noconfirm tr2a-leaked-key-test
error: database 'tr2a' is not valid (invalid or corrupted database (PGP signature))
rc=1
```

## How it was run

- Machine: bare-metal Qubes OS 4.3.2 (dom0 kernel 6.18.64-1.qubes.fc41, Xen 4.19.6, KSM off). Template package:
  `qubes-template-archlinux-4.3.0-202608190001.noarch.rpm` (sha256 `f3445c1c...04ef6aa`), `rpm -K`: digests and
  signatures OK, installed with `qvm-template install --keyring=/etc/qubes/repo-templates/keys/RPM-GPG-KEY-qubes-4.3-templates-community`.
  In the template: `pacman 7.1.0.r9.g54d9411-2`, `gnupg 2.4.9-3`, `archlinux-keyring 20260727-1`, `qubes-vm-core 4.3.47-1`.
  The template had no network (`netvm` empty), so `pacman -Sy` also reports that the Qubes repository could not be
  reached; the local `tr2a` repository syncs.
- Attacker side, on another machine with only the public RPM: `rpm2cpio | cpio`, `cat root.img.part.* | tar -xS`,
  read-only loop mount of the root partition, copy of `/etc/pacman.d/gnupg` (it holds the secret key; the copy was
  deleted after signing). `mkrepo.sh` (in an `archlinux:latest` container, log `mkrepo.log`) builds two dummy packages
  (`tr2a-leaked-key-test` and `tr2a-unrelated-key-test`, each only writes one file under `/usr/share/tr2a/`), signs
  the first one and the repository database with the copied key and the second one with a freshly generated unrelated
  key. Hashes: `repo-files.sha256`.
- In the template: `arch-in-template.sh before`, then `rekey.sh` (the commands from the issue's first comment,
  verbatim, without the final `pacman -Syu`), `qvm-shutdown --wait archlinux; qvm-start archlinux`, then
  `arch-in-template.sh after`. Driver: `run11350.sh`, full output `run11350.log`.
- Cleanup: the template, the test files and the copied keyring were removed after the run.

## Not covered

- Only the R4.3 build `202608190001` was installed and booted. Other builds were checked from their unpacked images
  only.
- `pacman -Syu` after re-keying (no network in this test), and AppVMs based on the template.
- The fix in QubesOS/qubes-builder-archlinux#83 has its own record (template build); a template built with it was
  not installed here.


===== proof page for 83 =====
# End-to-End Proof: QubesOS/qubes-builder-archlinux#83

PR head tested: `620536335c04cfd69aab21931c25321031aadbee` (base: `02f6d3b47785f9bb79a0ccab7f2cb507cc016f39`)

## Environment

- Container: `registry.gitlab.com/qubesos/docker-images/qubesos-ci:latest` (`--privileged`, `Fedora release 45`, KSM enabled on L0 host)
- Bootstrap & key: live `archlinux-bootstrap-x86_64.tar.zst` (PGP-signed by `3E80CA1A8B89F69CBA57D98A76A5EF9054449A5C`) and Qubes Arch repo key `E5001C1D49BE9129DEEC06284C6270146C463D90`

## Results

| Arch template chroot state after `00_prepare.sh`, Qubes key `lsign`, and `09_cleanup.sh` | Stock (`02f6d3b`) | PR #83 (`6205363`) |
|---|---|---|
| On-disk `/etc/pacman.d/gnupg/private-keys-v1.d` mode & ext4 attributes | `mode=700`, no `+i` | `mode=0`, immutable `+i` (`----i---------e-------`) |
| Leaked pacman master secret `.key` files on template disk | `1` leaked `.key` file | `0` (`leaked_secret_keys=0`) |
| Leaked revocation certificates (`openpgp-revocs.d/*.rev`) on disk | `1` leaked `.rev` file | `0` (`leaked_rev_certs=0`) |
| `/etc/fstab` `ramfs` mount permissions for `private-keys-v1.d` | `mode=600` | `mode=000` |
| Regression: Qubes Arch repo key local signature & second `00_prepare.sh` run | `Locally signed 1 key`, `rc=0` | `Locally signed 1 key`, `rc=0` |

## Scope Not Covered

Packaging the full multi-gigabyte `qubes-template-archlinux` `.rpm` via `qb template all` was not re-run from scratch; the touched scripts (`00_prepare.sh`, `arch-chroot-lite`, `04_install_qubes.sh` keyring block, and `09_cleanup.sh`) were executed directly against a real Arch Linux bootstrap rootfs.


===== proof page for 712 =====
# End-to-End Proof: QubesOS/qubes-core-agent-linux#712

PR head tested: `ba4c3a6ed88c3fb2728e885ad72536b93f34971c` (base: `573c5c057134b6966c2d507e671d7f55dfbd5e1b`)

## Environment

- Bare-metal Qubes OS 4.3.2 dom0 (`Xen 4.19.6`, kernel `6.18.66-2.qubes.fc41.x86_64`, KSM off)
- Official published Arch Linux template RPM: `qubes-template-archlinux-4.3.0-202608190001.noarch.rpm` (`qubes-vm-core 4.3.47-1`, `pacman 7.1.0.r9.g54d9411-2`, `gnupg 2.4.9-3`)
- Patched package built from PR #712 head `ba4c3a6ed88c`: `qubes-vm-core-4.4.2-99.2-x86_64.pkg.tar.zst` (installed in the R4.3 template with `pacman -U -d --noconfirm` because `main` declares `qubes-vm-qrexec>=4.4.0` while R4.3 ships `4.3.x`)

## Results

| Check | Stock `archlinux` (`4.3.47-1`) | After PR #712 (`4.4.2-99.2`) |
|---|---|---|
| Underlying `/etc/pacman.d/gnupg/private-keys-v1.d` beneath `ramfs` | `0700`, mutable; `88F86644...6331.key` (`3789` B) readable via `mount --bind` in untrusted AppVM | `0000`, immutable (`chattr +i`); `0` key files on disk (`0` `.rev` files in `openpgp-revocs.d`) |
| Template master key `3FF924EEA0351AFC5418560C1EFEB636D53371BA` in pubring / ownertrust | Present with ultimate ownertrust (`:6:`) | Removed from both pubring and ownertrust; new ephemeral key wiped from `ramfs` by ALPM post-transaction hook (`secret_keys_in_ramfs_post_transaction=0`) |
| Detached package signature forged in untrusted AppVM verified in sibling AppVM (`pacman-key -v`) | Accepted (`rc=0`, `Good signature from "Pacman Keyring Master Key <pacman@localhost>" [ultimate]`) | Rejected (`rc=1`, `Can't check signature: No public key`) |
| Trusted Arch + Qubes package signing keys & idempotent `/usr/lib/qubes/fix-pacman-keyring` re-run | `83` trusted keys | `83` trusted keys preserved in template and fresh AppVMs; re-run `rc=0` |

## Scope Not Covered

Live `pacman -Syu` against remote Arch mirrors over `qubes.UpdatesProxy` was not run during this offline test; `qubes-vm-core` was installed with `-d` (`--nodeps`) on the R4.3 template because the PR targets `main` (`qubes-vm-qrexec>=4.4.0`).

## Raw Logs

- `e2e-live-arch-keyring.log`
- `e2e-live-arch-keyring-gpg-stderr.log`

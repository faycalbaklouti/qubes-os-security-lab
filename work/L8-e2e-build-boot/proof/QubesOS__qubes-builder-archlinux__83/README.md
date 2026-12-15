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

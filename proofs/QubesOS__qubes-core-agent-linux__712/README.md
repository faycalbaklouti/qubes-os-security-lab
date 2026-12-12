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

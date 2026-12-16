# Proof: QubesOS/qubes-builder-archlinux#83, pacman secret key in the Arch Linux template image

The Arch Linux template built from `main` ships the pacman master secret key on its root volume. With this pull request the key exists only in memory during the build, and the finished template still trusts the same Arch and Qubes keys.

Everything on this page was run on 16 Dec 2026. It replaces the 12 Dec record, which tested an earlier, larger version of the change.

## What was built

| Build | Commit (tree) | How |
|---|---|---|
| stock | `02f6d3b` (`d433f3e0`) | builderv2 template make targets in the Qubes CI container |
| fix | `9cb25ab9` (`f1f204bf`), the final code with older comments | same |
| reverted | `6579961`: the fix reverted (`d433f3e0`, the same tree as stock) | same, as its own build |
| reuse | `9cb25ab9` on a cache that already holds a stock bootstrap with its key on disk | same |
| final | `dcc84e55` (`bccb8e26`), the commit in the pull request | `./qb -t archlinux-pr83qb template prep build` (builderv2 `12fc331`) |
| first candidate | `f20e73b3`, the fix without the populate step after pacstrap | make targets, superseded |

Every build used the configuration of the community template build: use-qubes-repo 4.3 with testing, the default package list, and a partitioned root image. The bootstrap was `archlinux-bootstrap-2026.12.01` (archlinux-keyring `20260909-1`), and pacstrap installed archlinux-keyring `20261204-1`. Container: `registry.gitlab.com/qubesos/docker-images/qubesos-ci:latest` (Fedora 45) with `bsdtar`, `dosfstools` and `lsof` added (`scripts/Containerfile`), privileged, on a KVM host with KSM on (no timing is claimed here).

## Results in the built image

| Build | Secret key files in `private-keys-v1.d` on disk | Immutable flag | Keys other than the local master keys, compared with stock |
|---|---|---|---|
| stock | 1 (3787 bytes) | no | - |
| reverted | 1 | no | identical |
| fix | 0 (README only) | yes | identical |
| reuse | 0 (the stale key stays in the cached bootstrap) | yes | identical |
| final (`./qb`) | 0 (README only) | yes | identical |
| first candidate | 0 | yes | 3 Arch packager keys expire on 2026-12-31 instead of 2027-11-26, 2027-12-31 and 2028-12-31 |

"Identical" means the same 182 keys with the same validity, expiry, capabilities (disabled flag included) and owner trust (`keyrings/*.keys`, `keyrings/*.ownertrust`, from `scripts/keyring-dump.sh`). All images trust the 5 Arch master keys and the Qubes 4.3 repository key (`F3DFBD70558A3F45F01A7BA3AB187C9F85BDFCC0`) with full validity. In stock, the secret key in the image has the same fingerprint as the bootstrap's key: pacstrap copied it in.

The fixed images hold 3 local master public keys, with no secret part, and their revocation certificates; stock holds 1. In the fix build, the install script of archlinux-keyring reports `There is no secret key available to sign with` during pacstrap. The next step, `Initializing pacman keychain of INSTALL_DIR`, populates the keyring (`Locally signed 5 keys.`).

In each build, pacman in a copy of the image, with a ramfs mounted on `private-keys-v1.d` as the template's fstab does at boot, ran `pacman -Sy`, installed `tree` from the Arch repositories and downloaded `qubes-vm-core` from the Qubes repository, all with exit code 0.

## Installed and booted on Qubes OS 4.3.2

Both RPMs went through `scripts/lab-check.sh` on a nested Qubes OS 4.3.2 test system (KSM on, R4.3 dom0 kernel 6.18.64). It runs `qvm-template install --nogpgcheck`, boots the template, checks the disk beneath the runtime ramfs through a bind mount of `/`, and then removes the template. The test system has no network for templates, so pacman checked copied-in packages with `LocalFileSigLevel = Required`. The packages were the signed `tree-2.3.2-1` from the Arch repositories, the signed `qubes-vm-passwordless-root-4.3.48-1` from the Qubes R4.3 repository, and the same `tree` package signed with a throwaway key that pacman must refuse.

| Template | Secret key files on disk beneath the ramfs | Ramfs on `private-keys-v1.d` at runtime | Arch package | Qubes package | Package signed by an unknown key |
|---|---|---|---|---|---|
| stock (`02f6d3b`) | 1 (3787 bytes) | yes | installed (rc 0) | reinstalled (rc 0) | refused (rc 1) |
| final (`dcc84e55`, from `./qb`) | 0 (README only, immutable directory) | yes | installed (rc 0) | reinstalled (rc 0) | refused (rc 1) |

For the stock template, qvm-template's own first start timed out after its 120 s qrexec timeout, because the nested test system boots slowly. That first pass of the script stopped there (the first part of `logs/lab-stock.log`). The script now records the `qrexec` feature and sets `qrexec_timeout` to 600 s on the test template before it starts the template, and the second pass ran the checks. The final template's first start finished within 120 s. Both templates booted to systemd state `degraded`. In the stock template the failed unit was `qubes-sync-time.service`, because the test system has no reachable clock qube. The script did not record the failed unit for the final template.

## Decisive lines

From the booted templates (`logs/lab-stock.log`, `logs/lab-final.log`; the disk beneath the ramfs is seen through `mount --bind / /mnt/r`):

```text
# stock 02f6d3b
on-disk private-keys-v1.d: mode=700 --------------e-------
  3787 /mnt/r/etc/pacman.d/gnupg/private-keys-v1.d/8CB79A91ED6744F0B92DA0D027679D196B5CC24A.key
on-disk secret key file count: 1
# final dcc84e55, built with ./qb
on-disk private-keys-v1.d: mode=700 ----i---------e-------
on-disk secret key file count: 0
mount: ramfs rw,nosuid,nodev,noexec,relatime,mode=600
rc pacman -U tree-2.3.2-1-x86_64.pkg.tar.zst with LocalFileSigLevel=Required: 0
rc pacman -U qubes-vm-passwordless-root-4.3.48-1-x86_64.pkg.tar.zst with LocalFileSigLevel=Required: 0
rc pacman -U zz-untrusted-tree-2.3.2-1-x86_64.pkg.tar.zst with LocalFileSigLevel=Required: 1
```

## How to run it again

- Template builds: put `builder-archlinux-<arm>.tar` (a `git archive` of the commit) and `builderv2-template.tar` (builderv2's `qubesbuilder/plugins/template`) in `src/`, then run `scripts/start.sh stock fix reverted reuse`. Each arm runs `scripts/run-arm.sh` in its own container: `make -C plugins/template prepare build-rootimg` and `build-rpm`, with the environment builderv2 sets for archlinux. The script then inspects the image.
- `./qb`: `scripts/builder.yml`, then `./qb --builder-conf builder.yml -c builder-archlinux package fetch` and `./qb --builder-conf builder.yml -t archlinux-pr83qb template prep build` in the same container. `scripts/qb-inspect.sh` checks the result.
- Keyrings: `scripts/keyring-dump.sh <rpm or root.img> <out>`.
- Boot test: `scripts/lab-check.sh <rpm> <template name>` as root in dom0. It installs the template with `qvm-template install --nogpgcheck` (the test RPMs are unsigned), boots it, runs the checks and removes it again.

## Logs

`logs/build-*.log` (make-target builds), `logs/qb-template.log` (the `./qb` run), `logs/lab-*.log` (boot tests), and `pr83-final.patch` (the commit as tested).

## Models used

| Step | Model |
|---|---|
| Finding (9 Dec, audit of the builder repositories) | an AI audit lane; its findings were reviewed by Claude Fable 5.2 and Gemini 4 Carbon |
| Live check of the published template (12 Dec, QubesOS/qubes-issues#11350) | tests by Claude Opus 5.5; text by Claude Fable 5.2 and Claude Opus 5.5; review by GPT 6.3 Astra, Gemini 4 Neon and Gemini 4 Carbon |
| This revision: decision, plan, patch and commit message | Claude Opus 5.5 |
| Plan and patch review | GPT 6.3 Astra (rounds 1 to PATCH-ROUNDS) |
| Shape review of the final tree | SHAPE-MODEL |
| Builds, keyring comparison, `./qb` run, boot tests and this page | Claude Opus 5.5, running the scripts in this folder |
| Pull request text | WRITER-MODEL; cut-only review by PROSE-CRITIC |

No step was done by a person.

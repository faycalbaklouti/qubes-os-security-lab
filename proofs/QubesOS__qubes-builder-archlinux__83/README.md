# Proof: QubesOS/qubes-builder-archlinux#83, pacman secret key in the Arch Linux template image

Every Arch Linux template built from the current builder ships the pacman master secret key on its root volume. With this pull request the key exists only in memory during the build, and the finished template still trusts the same Arch and Qubes keys.

Anyone can copy that key out of the public template RPM. So an attacker who controls an update mirror of the template can offer packages that pacman accepts as signed. A system is affected only if it has the community Arch Linux template, or a qube made from it. The [record of QubesOS/qubes-issues#11350](../QubesOS__qubes-issues__11350/README.md) shows pacman in the published template installing a package signed with the copied key.

The 16 Dec 2026 runs on this page replace the 12 Dec record of an earlier, larger version of the change. The description of [QubesOS/qubes-builder-archlinux#83](https://github.com/QubesOS/qubes-builder-archlinux/pull/83) links this page. The head of the pull request changes the same lines as the final commit tested here, [`pr83-final.patch`](pr83-final.patch).

## What was built

| Build | Commit and tree | How |
|---|---|---|
| stock | `02f6d3b`, tree `d433f3e0` | builderv2 template make targets |
| fix | `9cb25ab9`, tree `f1f204bf` | same; the final code before its last comment edits |
| reverted | `6579961`, tree `d433f3e0` | same; the fix reverted, built on its own |
| reuse | `9cb25ab9` | same, on a cache that holds a stock bootstrap with its key on disk |
| final | `dcc84e55`, tree `bccb8e26` | `./qb template prep build` with builderv2 `12fc331` |
| first candidate | `f20e73b3` | make targets; no keyring populate after pacstrap, superseded |

All builds used the settings of the community template build: use-qubes-repo 4.3 with testing, the default package list and a partitioned root image. The bootstrap tarball was 2026.12.01 with archlinux-keyring 20260909-1. Pacstrap installed archlinux-keyring 20261204-1.

The builds ran in the privileged Qubes CI container (`qubesos-ci:latest`, Fedora 45). `scripts/Containerfile` adds three tools to it. The host was a KVM host with KSM on. This page makes no timing claim.

## Results in the built images

The secret key files sit in `private-keys-v1.d` in the image.

| Build | Secret key files on disk | Immutable flag |
|---|---|---|
| stock | 1, of 3787 bytes | no |
| reverted | 1 | no |
| fix | 0, README only | yes |
| reuse | 0; the stale key stays in the cached bootstrap | yes |
| final | 0, README only | yes |
| first candidate | 0 | yes |

Compared with stock, the other keys were identical in the reverted, fix, reuse and final builds. In the first candidate, 3 Arch packager keys expire on 2026-12-31.

"Identical" means the same 182 keys with the same validity, expiry, owner trust and disabled flag. The comparison excludes local master keys. In stock, the three keys that differ in the first candidate expire on 2027-11-26, 2027-12-31 and 2028-12-31. The dumps are in [`keyrings/`](keyrings/), made with [`scripts/keyring-dump.sh`](scripts/keyring-dump.sh).

All images fully trust the 5 Arch master keys and the Qubes 4.3 repository key. In stock, the secret key in the image has the fingerprint of the bootstrap's key, because pacstrap copied it in.

The fixed images hold 3 local master public keys and their revocation certificates, with no secret part. Stock holds 1. In the fix build, the install script of archlinux-keyring reports "There is no secret key available to sign with" during pacstrap. The next step, "Initializing pacman keychain of INSTALL_DIR", populates the keyring and signs the 5 master keys.

Each build also ran pacman in a copy of its image, with a ramfs over `private-keys-v1.d` as at boot. `pacman -Sy` and the install of `tree` from the Arch repositories both returned 0. Downloading `qubes-vm-core` from the Qubes repository also returned 0.

## Installed and booted on Qubes OS 4.3.2

The stock and final RPMs went through [`scripts/lab-check.sh`](scripts/lab-check.sh) on a nested Qubes OS 4.3.2 test system with KSM on. The script installs the template with qvm-template, boots it, and reads the disk beneath the runtime ramfs through a bind mount of the root. It then removes the template.

The templates had no network, so pacman checked copied-in packages with `LocalFileSigLevel = Required`:

- the signed `tree` package from the Arch repositories;
- the signed `qubes-vm-passwordless-root` package from the Qubes R4.3 repository;
- the same `tree` package signed with a throwaway key.

| Check | Stock template | Final template |
|---|---|---|
| Secret key files beneath the ramfs | 1, of 3787 bytes | 0, README only, immutable |
| Ramfs at runtime | yes | yes |
| Arch package | installed | installed |
| Qubes package | reinstalled | reinstalled |
| Unknown key | refused | refused |

The first start of the stock template by qvm-template timed out after 120 seconds, because the nested system boots slowly. The first pass of the script stopped there, as the first part of `logs/lab-stock.log` shows. The script now records the qrexec feature and a 600 second qrexec timeout before it starts the template. The second pass ran the checks. The first start of the final template finished in time.

Both templates booted to the systemd state "degraded". In the stock template the failed unit was `qubes-sync-time.service`, since the test system has no reachable clock qube. The script didn't record the failed unit for the final template.

## Decisive lines

These lines come from the two boot logs:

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

- Template builds: put a `git archive` of each commit and builderv2's template plugin in `src/`. Then run `scripts/start.sh` with the arm names. Each arm runs `scripts/run-arm.sh` in its own container. It calls the make targets of the template plugin with the environment builderv2 sets for archlinux, then inspects the image.
- builderv2: with `scripts/builder.yml`, fetch the component and run the template prep and build stages with `./qb`. Then `scripts/qb-inspect.sh` checks the image.
- Keyrings: run `scripts/keyring-dump.sh` on an RPM or a root image.
- Boot test: run `scripts/lab-check.sh` as root in dom0 with the RPM and the template name. The test RPMs are unsigned, so it installs with `--nogpgcheck`.

## Logs

The make-target builds are in `logs/build-*.log`, and the boot tests in `logs/lab-*.log`. The builderv2 run is [`logs/qb-template.log`](logs/qb-template.log). The tested commit is [`pr83-final.patch`](pr83-final.patch).

<!-- models: QubesOS/qubes-builder-archlinux#83 -->
## Models used for each step of QubesOS/qubes-builder-archlinux#83

From the lanes' transcripts and records, refusal fallbacks included.

| Step | Model |
|---|---|
| finding (9 Dec) | an AI audit lane (E4); findings reviewed by Claude Fable 5.2 and Gemini 4 Carbon |
| decision, plan, patch, commit message, builds, boot tests, proof page | Claude Opus 5.5 (anthropic/claude-opus-5-5), this lane |
| plan, patch and shape reviews | GPT 6.3 Astra (openai/gpt-6.3-astra) |
| PR body | Claude Opus 5.5 in a clean context (prose_writer.py; text taken from the writer session transcript after the tool timed out, see body-writer.source.txt) |
| prose cut and reader review | GPT 6.3 Astra |
| disclosure sentence | added by this lane from its records |
<!-- /models: QubesOS/qubes-builder-archlinux#83 -->

Models used: text of this page by Claude Opus 5.5, review by GPT 6.3 Astra, other steps as in the table above, with nothing checked by hand.

Written with AI assistance.

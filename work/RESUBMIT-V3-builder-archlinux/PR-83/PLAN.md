# PLAN: rework of QubesOS/qubes-builder-archlinux#83 (code)

Problem. Since f077e5e ("extract creating volatile private-keys-v1.d to a function", meant as "No functional change"), `chroot_setup()` calls `setup_volatile_secret_key_dir` without the chroot path. The ramfs therefore covers the build host's `/etc/pacman.d/gnupg/private-keys-v1.d`, `pacman-key --init` in the bootstrap writes the pacman master secret key to disk, pacstrap copies the keyring into the template, and the published image ships the key. Our open PR (+89/-6, no review yet) fixes this but carries 80 lines that do other jobs.

Evidence already gathered (full template builds as builderv2 runs them, community config: use-qubes-repo 4.3 testing, default flavor, 16 Dec):
- stock 02f6d3b: image `private-keys-v1.d` holds one 3787-byte `.key`, no `+i`. The build host keeps an immutable `/etc/pacman.d/gnupg/private-keys-v1.d`.
- candidate (option B): only README, `+i`, 0 secret keys. The bootstrap ends without `+i` and is removable. Nothing is left on the host.
- Both images: Arch master keys 5 of 5 fully valid, Qubes 4.3 key valid. The only new build-log error is archlinux-keyring's install script in the new root ("There is no secret key available to sign with"), which every template already hits at runtime.

## Options

A. Keep the PR as is. It has belt-and-braces checks in 09_cleanup.sh, but it re-checks what the immutable directory already guarantees (C3.7). It also makes mode changes (fstab 600 to 000, chmod 0000) with no security effect on a root-only directory, adds a guard for an argument the only caller passes, scrubs revocation certificates (which can't sign), and clears `+i` a second time in 00_prepare.sh, which is dead code in builderv2.

B. Minimal fix, one commit, +10/-3:
   1. arch-chroot-lite: `setup_volatile_secret_key_dir "$1"`.
   2. 04_install_qubes.sh: `pacman-key --init && pacman-key --add ... && pacman-key --lsign "$1"` in one arch-chroot-lite call. The key now lives for one call only.
   3. prepare-chroot-base exit trap: `chattr -R -i` on the bootstrap's key directory, so the cache stays removable.

C. B without hunk 3 (8 lines). This leaves an immutable directory inside `CACHE_DIR`. `rm -rf` of the bootstrap then fails with EPERM: the refresh in 00_prepare.sh with a persistent cache, and the cleanup of builderv2's local executor (`shutil.rmtree`, then `sudo rm -rf`).

D. Redesign: skip the volatile directory for the bootstrap, run pacstrap with `-G`, then init and populate in the template. This changes which keys the template keyring holds and adds more lines. Nothing asks for it.

Commit layout: one commit (none of B's hunks works alone), or two (the 04 change first, as a no-op on stock).

## Trade-offs

- B against A: 13 changed lines instead of 95. It loses the build-time assertions. The immutable README directory from 3f51a9e is the project's own fail-safe, and the fix makes it effective again.
- B against C: 3 more lines, but no new immutable leftover in build caches.
- One commit against two: two commits would bisect a little more finely, but the 04 change only exists because of the fix.

## What the maintainers would prefer (evidence)

- f077e5e is marmarek's refactor, labelled "No functional change". Passing "$1" restores what he meant.
- a6870e6 (ejose19, merged with #46 on 2020-12-30): "Initialize pacman keychain in a call to arch-chroot-lite". That is the same idiom as hunk 2.
- 50d1c87 (marmarek): "chattr is incompatible with how CI runs (within docker, and using tar archive as cache storage)". Immutable files in caches are a known problem, which supports hunk 3.
- 3575253 (marmarek): the key issue "is relevant for TemplateVM ... only, not the build chroot itself". The bootstrap needn't stay immutable.
- Repository guide: median 12 changed lines and one commit. marmarek on #6: "Can you cleanup this?". qubes-code-quality C3.1, C3.3 and C3.7.

## Left out (tracker notes, not this PR)

The fstab `mode=600` line, revocation certificates in `openpgp-revocs.d`, existing installations (QubesOS/qubes-core-agent-linux#712), the runtime populate failure (QubesOS/qubes-issues#11196), and the legacy builder v1 package chroot (`SKIP_VOLATILE_SECRET_KEY_DIR=true`, unchanged).

## Verification still to do

RPMs from both builds, installed and booted on a Qubes OS 4.3 lab (check the key on disk, the ramfs mount, and pacman signature checks for an Arch and a Qubes package). The reverted tree equals the base tree (same hash), so the stock build is the reverted arm.

## Choice

B, one commit. Title unchanged: `arch-chroot-lite: keep pacman master key out of the image [sec:high]`.

## Decision after council round 1 (GPT 6.3 Astra: B, 3 blocking points, answered in RESPONSES-plan-r1.md)

- B plus one step: prepare-chroot-base now populates the new root's keyring right after pacstrap (`pacman-key --init && pacman-key --populate` in INSTALL_DIR, the idiom it already uses for the bootstrap). Without that step the archlinux-keyring install script fails in the new root, and the image keeps the keyring of the bootstrap tarball (archlinux-keyring 20260909-1 in the 2026.12.01 bootstrap) instead of the installed one (20261204-1). The diff is +16/-3.
- The trap keeps `|| true` but no longer hides `chattr` errors.
- Round 2 ran stock, fix, reverted (its own build) and reuse (fix on a stock-populated cached bootstrap). Next come the lab installs and boots of the stock and fix RPMs.

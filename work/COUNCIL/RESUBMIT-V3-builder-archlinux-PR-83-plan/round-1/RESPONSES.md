# Responses to council RESUBMIT-V3-builder-archlinux-PR-83-plan, round 1 (plan)

Critic: openai/gpt-6.3-astra (actual: gpt-6.3-astra), 3 blocking points. Author: Claude Opus 5.5.

## Blocking

1. The candidate skips the keyring populate that archlinux-keyring's install script does in the new root. Accepted, fixed in the owner. prepare-chroot-base creates the new root with pacstrap, so it now runs `pacman-key --init && pacman-key --populate` in INSTALL_DIR right after pacstrap. This is the same idiom and the same file it already uses for the bootstrap (a6870e6, merged with #46). That step imports the installed archlinux-keyring's keys, signs its trusted keys and disables its revoked keys with an ephemeral master key. Round-2 evidence (same inputs for all arms) compares every key other than the local master keys, with its validity and disabled flag, between the stock and fix images: RESULT-1. Diff against base: before +10/-3, after +16/-3. It grew because the step is needed for the image to end up with the keyring state stock has; the skipped populate was seen in the round-1 build log.

2. An immutable directory doesn't remove a key that is already there, and reuse of a stock-populated bootstrap was untested. Accepted as a test, with no code change unless the test fails. Supported builds don't reuse a bootstrap. builderv2 runs each template prep in a fresh executor, with CACHE_DIR inside it (qubesbuilder/plugins/template/__init__.py:437; executors/__init__.py:79-80). The prep stage copies out only root.img, appmenus and template.conf (lines 796-812). It is skipped when root.img already exists (lines 763-778), and DISCARD_PREPARED_IMAGE=1. Only the legacy builder v1 (unsupported, marmarek on #82) keeps a persistent cache. The round-2 `reuse` arm leaves a stock-populated bootstrap (key on disk) in the cache and then runs the fix build on it: RESULT-2.

3. Source identity was used in place of a reverted run, and boot checks were missing. Accepted. The reverted arm (commit 6579961, tree d433f3e0, the same as base) ran as its own build in round 2, next to stock and fix: RESULT-3. The stock and fix RPMs are installed with `qvm-template install` on a Qubes OS 4.3.2 lab and booted. The checks look at the disk beneath the ramfs (bind mount), the ramfs mount, and pacman installing an Arch package and downloading a Qubes package with signature checks: RESULT-4. Running `./qb` itself is rejected, for this reason: the harness runs builderv2's own template plugin at 12fc331, using the make targets the plugin gives the executor (`prepare build-rootimg`, __init__.py:815; `prepare build-rpm`, :899). It sets the environment that `update_parameters()` and the archlinux branch set (__init__.py:215-262, 416-445) and the community config's use-qubes-repo 4.3 testing. What `./qb` adds is the Python layer that fetches sources and copies files in and out of the executor. The proof page lists the exact commands and environment.

## Non-blocking

- Keep the path fix in `chroot_setup()` and drop the guard. Accepted, as written.
- Keep init, import and lsign together in 04. Accepted, kept with the quoted fingerprint, the stdin redirect and the comment.
- Keep the bootstrap cleanup in `exit_prepare()`, cite the active caller and keep diagnostics. Accepted. The active caller is builderv2's `prepare-image` (line 116), which runs `template_archlinux/01_install_core.sh`, and that runs `prepare-chroot-base` (line 15). There is no second cleanup in 00_prepare.sh. `2>/dev/null` was dropped; `|| true` stays, matching the `umount ... || true` line above it in the same trap.
- Reject option A's mode changes, scrubbing and assertions. Accepted. The image directory is 0700 in both builds, and the text won't claim 0000.
- Explain the extra public key and revocation certificate as observed differences. Accepted, in FACTS.md and the proof page: the fix image has two or three local master public keys with no secret part, plus their revocation certificates.
- Remediation of installed templates and the runtime failure stay out. Accepted (QubesOS/qubes-core-agent-linux#712; QubesOS/qubes-issues#11196).
- One commit, and a bare issue line. Accepted. The commit message ends with the bare `QubesOS/qubes-issues#11350` line, as in the repository's recent commits. The PR body keeps `Related to QubesOS/qubes-issues#11350`, the body format of the 15 Dec standard.
- Plan prose (W4, S1, S6, T1, T7). Accepted. PLAN.md and the code comment no longer say "nothing ships from the bootstrap", "every template already hits at runtime" or "nothing is left on the host". The fix-build log says that /etc/pacman.d/gnupg/private-keys-v1.d is absent on the build host.
- Keep `[sec:high]` with explicit grounds, and put testing info in the bold spoiler. Accepted for FACTS.md and the body.

## Choice

Option B, one commit, plus the populate step from blocking point 1. Next round: `--kind patch` on the final diff and commit message, with this file, the updated PLAN.md and the round-2 evidence as context.

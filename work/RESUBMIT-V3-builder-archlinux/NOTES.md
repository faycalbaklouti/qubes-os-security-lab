# RESUBMIT-V3-builder-archlinux lane notes

Writer and code author in this lane: Claude Opus 5.5 (anthropic/claude-opus-5-5; the session's PI_MODEL), because Fable 5.2 access is constrained.

skills loaded: qubes-code-quality, qubes-description-quality, clear-human-communication, qubes-submission-council, qubes-maintainer-review 2026-12-16T01:01:08Z
guide read: qubes-builder-archlinux 2026-12-16T01:01:08Z (references/repos/qubes-builder-archlinux.md and families/build-ci.md#template-content)

## PR #83 state (read 2026-12-16T01:01:08Z)

- Snapshot taken_at 2026-12-15T23:51:22Z: open, head 620536335c04cfd69aab21931c25321031aadbee on branch fix/pacman-master-key-ramfs, base main 02f6d3b47785f9bb79a0ccab7f2cb507cc016f39 (still the upstream head on 2026-12-16T01:01:08Z).
- One commit, 5 files, 89 insertions and 6 deletions; commit carries a Co-authored-by: sisyphus-dev-ai trailer.
- No comments, no reviews, no labels. Nobody asked for a change, so no reply is owed.
- Body has headings and bullet lists; its Verification paragraph claims full R4.3 template builds, which its proof page (tracker 6f8cdece) says were not run.
- Related issue QubesOS/qubes-issues#11350 (labels security, P: major, community template). marmarek: "community templates are not covered by security support, so there will be no QSB for this one. But (if correct) this definitely want fixing." Antiz96 (Arch maintainer) confirmed the missing chroot argument in f077e5e.
- Companion PR QubesOS/qubes-core-agent-linux#712 (existing installs) also says Related to QubesOS/qubes-issues#11350.

## Duplicate check (2026-12-16T01:01:08Z)

- Our records: tracker docs/submissions.md lists only #83 and core-agent-linux#712 for this topic; JUDGE-QUEUE holds only the done SEC-KIND-SWEEP retitle item for #83; earlier rework lane RESUBMIT-CODE-builder-archlinux-w2 left an empty PR-83 folder.
- GitHub search repo:QubesOS/qubes-builder-archlinux "pacman key": only our #83 is open; #45, #48, #49, #51, #52, #53 are closed 2020-2021 PRs.
- Result: this lane revises our own open PR; no duplicate.

## Owner note (C1.2), written before the rewrite

1. Owner: `setup_volatile_secret_key_dir()` in template_archlinux/arch-chroot-lite holds the volatile key directory for every chroot. Its only caller, `chroot_setup()`, lost the chroot argument in f077e5e.
2. Existing helper and idiom: `chroot_add_mount()` and the existing `pacman-key --init && pacman-key --populate` in one arch-chroot-lite call (prepare-chroot-base, a6870e6). `exit_prepare()` is the existing cleanup trap of the bootstrap.
3. Siblings: prepare-chroot-builder (legacy package builds) sets SKIP_VOLATILE_SECRET_KEY_DIR=true and is unchanged.
4. Places this patch changes: arch-chroot-lite `chroot_setup()` (the argument), 04_install_qubes.sh (the Qubes key block), prepare-chroot-base (the populate after pacstrap, and `exit_prepare()`).

## Duplication counts (C3.7), base 02f6d3b against head dcc84e55

- `pacman-key --init`: 2 places on base, 4 on head. The 2 new ones run in other roots (the template after pacstrap, and 04's Qubes key block). Each needs its own call, because a secret key now lives for one arch-chroot-lite call only (shape review answer 3: "Keep all three").
- `chattr -R`: 1 place on base (the +i in arch-chroot-lite), 2 on head. The new one clears that flag on the bootstrap only, in its existing exit trap.
- `setup_volatile_secret_key_dir` called with an argument: 0 on base, 1 on head.

## Review findings triage (C3.8) and size

- `git diff --shortstat 02f6d3b`: live head 6205363: 5 files, 89 insertions(+), 6 deletions(-). First candidate f20e73b3: 3 files, +10/-3. After plan round 1: 3 files, +16/-3 (9cb25ab9, then dcc84e55). Patch rounds 2 and 3 and the shape round: unchanged, +16/-3.
- Plan round 1, point 1 (populate skipped): (b) fixed with a new step, because the failure was reproduced in the built image. The first candidate had 3 Arch packager keys that expire on 2026-12-31.
- Plan round 1, point 2 (stale bootstrap): (a) no code change. Tested with the reuse arm: the image has no key.
- Plan round 1, point 3, and patch round 2, points 1-2 (evidence): done (reverted arm, `./qb`, boots, expiry comparison).
- Non-blocking wording points: applied to comments and the commit message. That doesn't change behaviour; tree bccb8e26 got the `./qb` build and boot test.

## Full read of the touched functions after the last edit (16 Dec ~02:45 UTC)

`exit_prepare()` and the end of prepare-chroot-base, the USE_QUBES_REPO_VERSION block of 04_install_qubes.sh, and `setup_volatile_secret_key_dir()` plus `chroot_setup()` in arch-chroot-lite were read in full at HEAD. The `|| true` in the trap keeps the original exit code under `set -e`, as the `umount` line above it does. The `&&` chain in 04 stops before signing when init or import fails.

## Labs used and cleanup

- Builds: e2e1 (capacity checks: OK at 6 G and 8 G; WAIT at 12 G and on load above 6, so I waited), containers pr83-* removed after the runs.
- Boot tests: e2e1-lab3-dom0 (lock /root/e2e/LOCK taken for install and remove, SWAP.log lines written, including a correction of one misleading line). Templates archlinux-pr83-stock and archlinux-pr83qb removed, with 0 qubes, 0 LVs and 0 template directories left. /root/pr83 and the logs in /var/tmp were removed. Files staged on e2e1-lab2-dom0 and dom0 were removed unused.
- Speed-test leftovers on perf2bm and perf3bm (partial /var/tmp/pr83-speedtest.bin) removed.

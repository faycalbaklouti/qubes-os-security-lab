# PR #83 decision: rewrite (shrink)

Code author: Claude Opus 5.5 (anthropic/claude-opus-5-5), writing because Fable 5.2 access is constrained.

## Why not keep it

The live head (6205363, +89/-6 in 5 files) fixes the bug, but most of the diff does other jobs. That breaks the rules this rework has to meet: the smallest correct diff (C3.1), no behaviour change beyond the bug (C3.3), and one place per idea (C3.7). A maintainer would have to carry the extra code.

| Hunk in 6205363 | Needed for the fix? | Reason |
|---|---|---|
| `setup_volatile_secret_key_dir "$1"` | yes | The regression from f077e5e (marmarek's "No functional change" refactor). |
| 04: `--init`, `--add` and `--lsign` in one arch-chroot-lite call | yes | The master key now exists only during one call. Without this, the Qubes key lsign fails and the build stops. |
| prepare-chroot-base exit trap: `chattr -R -i` on the bootstrap's key dir | yes, kept in a shorter form | arch-chroot-lite now marks the bootstrap's directory immutable, and `rm -rf` of the cache then fails. The fix build removed its cached bootstrap cleanly with this hunk. |
| 00_prepare.sh: `chattr -R -i` before `rm -rf` | no | A second place clearing the same flag (C3.7). In builderv2 the cache never persists between builds, and the trap above already clears it. |
| `[[ -z "$1" ]]` guard | no | A defensive check for an argument its only caller now passes. |
| README block rework plus `chmod 0000` on existing dirs | no | The directory is root-only and immutable either way. No security effect. |
| fstab ramfs `mode=600` to `mode=000` | no | Cosmetic consistency. Runtime behaviour doesn't change for root. |
| 09_cleanup.sh: 62 lines of scrubbing and fail-closed checks | no | Re-checks what the immutable directory already guarantees. A revocation certificate or a `random_seed` can't sign packages. |
| commit trailer `Co-authored-by: sisyphus-dev-ai` | no | Removed (user, 14 Dec). |

## What the rewrite is

The same title and branch, with one commit and three hunks (+10/-3 in 3 files):

1. arch-chroot-lite: pass the chroot path to `setup_volatile_secret_key_dir`.
2. 04_install_qubes.sh: create the master key in the arch-chroot-lite call that adds and lsigns the Qubes repository key. This is the idiom prepare-chroot-base already uses for the bootstrap (`pacman-key --init && pacman-key --populate`, a6870e6).
3. prepare-chroot-base: clear the immutable flag on the bootstrap's key directory in the existing exit trap, next to the existing `umount ... || true`.

Owner of the state: `setup_volatile_secret_key_dir()` in arch-chroot-lite owns the volatile directory for every chroot. prepare-chroot-base owns the bootstrap's lifecycle (it binds, prepares and unbinds it), so the bootstrap cleanup goes in its exit trap.

Diff size against base `02f6d3b`: before 5 files, 89 insertions(+), 6 deletions(-). After 3 files, 10 insertions(+), 3 deletions(-).

## Evidence that decided it

Full builderv2-style template builds of stock `02f6d3b` and the candidate, on 16 Dec (e2e1, Qubes CI container):

- Stock image: 1 `.key` file (3787 bytes) in `private-keys-v1.d`, no `+i`. The bootstrap keeps its key on disk, and the build host is left with an immutable `/etc/pacman.d/gnupg/private-keys-v1.d`.
- Candidate image: only README in an immutable `private-keys-v1.d`, and 0 secret keys. The bootstrap has no key and no `+i`, and it can be removed. No directory is left on the build host.
- Both images trust 5 of 5 Arch master keys and the Qubes 4.3 key (validity `f`). Both builds pass the same steps.

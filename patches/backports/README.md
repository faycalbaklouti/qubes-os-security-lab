# Backports to the Qubes 4.3 release line

The sole 4.3 backport contains two clipboard fixes for GUI daemon v4.3.19. Qubes has since released its own clipboard fixes in `qubes-gui-daemon` 4.3.20.

## The patch

[`qubes-gui-daemon-v4.3.19.patch`](qubes-gui-daemon-v4.3.19.patch) applies to the `qubes-gui-daemon` tag `v4.3.19` with `git am`. It holds the first two commits of [`../qubes-gui-daemon.patch`](../qubes-gui-daemon.patch):

1. Free discarded clipboard replies.
2. Fix clipboard request lifetime, excluding image support because 4.3 lacks it.

Each commit's test fails before it and passes after it ([maintainer re-run](../../verification/adversarial-review/second-pass/patch-evidence/maintainer-reverify-r4/r4e-reverify.log)).

## The upstream fixes

On 5 December 2026, `QubesOS/qubes-gui-daemon` released `v4.3.20` (`0542143e1b`) with the upstream clipboard fixes and the fix for #11316. That day `qubes-gui-daemon-4.3.20-1.fc41` was in the R4.3 `current-testing` and `security-testing` repositories, while `current` had `4.3.18-1.fc41`. The release is covered by [`../verified/post-saturation/p4-gui-x11/`](../verified/post-saturation/p4-gui-x11/README.md). The Qubes bulletins [QSB-127](https://github.com/QubesOS/qubes-secpack/blob/main/QSBs/qsb-127-2026.txt) and [QSB-128](https://github.com/QubesOS/qubes-secpack/blob/main/QSBs/qsb-128-2026.txt) name 4.3.20 as the fixed version. It reached the stable `current` repositories on 16 December 2026 ([updates-status#7078](https://github.com/QubesOS/updates-status/issues/7078)).

## Patches for other branches

The main [`patches/`](../) folder holds patches for the current upstream branch of each repository. That is the default branch, except for the Xen packaging patch, which targets `release4.3`, the branch Qubes 4.3 ships. More `release4.3` backports from Pass 2, which apply without conflicts next to `verified/`, are in [`../verified/post-saturation/pass2-unified/`](../verified/post-saturation/pass2-unified/README.md).

Models used: text of this page rewritten by Claude Opus 5.5 from the earlier version. Review by GPT 6.3 Astra.

Written with AI assistance.

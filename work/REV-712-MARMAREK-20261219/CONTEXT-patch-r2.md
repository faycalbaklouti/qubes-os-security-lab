# Context for patch round 2 (REV-712-MARMAREK-PLAN)

The artifact is the commit that would replace the PR's single commit 4545eea0 (posted head, tree a65edfa3) on base 573c5c05:
commit 2c5f5e64, tree 04baea47. `range-diff.txt` shows exactly what changed against the posted head.

Round 1 (plan) answers: RESPONSES-plan-r1.md (the plan moved from A to A' after the container cases).
Container cases on four trees (main df0029e4 = base and reverted arm, posted head, A, A'): container-gpgdir-cases.txt. The
committed file is A' plus one comment line ("in the keyring pacman uses"); its behaviour is the tree-new2 runs.
CI's test job and shellcheck line (Fedora 44 image, ShellCheck 0.11.0): main df0029e4 39 tests OK, base 573c5c05 35 OK,
2c5f5e64 35 OK; shellcheck clean over 113 files on all three.
The reviewer's question (marmarek, 4989163700): "Why `--gpgdir`? The intention is to adjust keyring that pacman will use,
regardless of its location, no?"
Live arms on bare-metal Qubes OS 4.3.2 with the published template run after this round.

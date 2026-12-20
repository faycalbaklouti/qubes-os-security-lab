# Context for the shape review (REV-712-MARMAREK-SHAPE round 1)

The artifact is the one commit 1fc4c3eb (tree 04baea4776d2e7c7751889c87981f4621f7ad046) that would replace the single commit of
QubesOS/qubes-core-agent-linux#712 (posted head 4545eea0, tree a65edfa3) on base 573c5c05. It answers marmarek's review comment
4989163700 on archlinux/PKGBUILD.install line 419: "Why `--gpgdir`? The intention is to adjust keyring that pacman will use,
regardless of its location, no?" range-diff.txt shows the change against the posted head: `--gpgdir "$gnupg"` is gone from the
three pacman-key calls, the fingerprint lookup reads the keyring `pacman-conf GPGDir` names, and two comment lines and one
commit-message paragraph changed. The ramfs test and the bind mount stay on /etc/pacman.d/gnupg, where this package's fstab line
(archlinux/PKGBUILD.in:116-119) mounts the ramfs.

Earlier rounds of this item: REV-712-MARMAREK-PLAN round 1 (plan) and round 2 (patch), answers in RESPONSES-plan-r1.md and
RESPONSES-patch-r2.md. Container cases (pacman 7.1.0, gnupg 2.4.9) on main, the posted head, A (only --gpgdir dropped) and this
change (A'): container-gpgdir-cases.txt. CI's test job and shellcheck line pass on main df0029e4, base 573c5c05 and the revision.

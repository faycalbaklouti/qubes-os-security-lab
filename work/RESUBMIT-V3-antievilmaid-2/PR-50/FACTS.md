# FACTS: QubesOS/qubes-antievilmaid#50, "Stop using deprecated GRUB version_find_latest [bug:low]"

Kind: bug, low. Not a security issue: the effect is warning noise in update output, and a future build failure.

## Symptom
- On R4.4 with Anti Evil Maid installed, every `grub2-mkconfig` run prints GRUB deprecation warnings, such as
  "Warning: version_find_latest() is deprecated. Use version_sort() instead." Kernel and Xen updates run
  `grub2-mkconfig`, so they print them too.
- One run on a dom0 with two kernels printed 30 warnings. A kernel reinstall with `qubes-dom0-update` printed 30.
- Reported by ben-grande in QubesOS/qubes-issues#11415. The issue title names linux-pvgrub2, but that package
  isn't involved: a stock R4.4 dom0 without AEM prints none, and the test dom0 had no pvgrub2 package.

## Who and when
- R4.4 users with the anti-evil-maid package (GRUB 2.12). R4.3 has GRUB 2.06, which doesn't warn.
- Consequence: GRUB 2.14 removed the three helpers (GRUB commit 04d2a50f), so with GRUB 2.14 this script will make
  `grub2-mkconfig` fail.

## Cause
- `etc/grub.d/19_linux_xen_tboot` picks each Xen file and each kernel with `version_find_latest`. GRUB 2.12
  deprecated it and the two helpers it calls (`version_test_gt`, `version_test_numeric`); each warns on every call.

## The change
- Sort the Xen list and the kernel list once, newest first, with `version_sort`, and loop over the result, as
  GRUB's own `20_linux_xen` (which this script was copied from) does since GRUB commit 32d97497.
- Two differences from upstream, both explained in a code comment and the commit message:
  - Upstream marks names with ' 1' and ' 2' so that a `.old` file follows its counterpart. A space stops `sort -V`
    from ignoring the `.gz` and `.config` suffixes, which would put the xen-X.Y.gz alias before xen-X.Y.Z.gz. The
    script uses '.~1' and '.~2' instead.
  - Upstream sorts with `version_sort -r`; GRUB 2.06's `version_sort` ignores options, so `tac` reverses.
- One commit, one file, 10 insertions and 8 deletions. No GRUB version bump (ben asked not to bump GRUB).

## Behaviour kept / limits
- For the file names Qubes packages install, the order doesn't change, and the generated grub.cfg is
  byte-identical.
- Known differences, for names no Qubes package installs, the same as GRUB's own 20_linux_xen: an unversioned
  /boot/xen.gz now comes last instead of first, and kernels under several path prefixes at once (for example
  /boot/kernel-* and /boot/vmlinuz-*) are ordered by path first.
- GRUB 2.12 (R4.4) and 2.06 (R4.3) still generate the configuration with the old script; only the warnings are
  visible today.

## Verification (goes in the Testing fold, not visible text)
- Built the RPM from this branch's tree with the repository spec, installed it with dnf on R4.4 and on R4.3, both
  Qubes OS in KVM virtual machines. Three states on one boot each: shipped package, fix, shipped package again.
- R4.4 `grub2-mkconfig` deprecation warnings: shipped 30, fix 0, shipped again 30. A kernel reinstall with
  `qubes-dom0-update`: shipped 30, fix 0.
- R4.3 (GRUB 2.06): 0 warnings with either package.
- R4.4 and R4.3: grub.cfg byte-identical between shipped package and fix for the installed /boot and six test
  layouts.
- R4.4 with the three helpers deleted from a copy of the GRUB 2.12 library (a simulation of 2.14, not a GRUB
  2.14 package): shipped package exits 127 ("version_find_latest: command not found"), fix exits 0 and writes
  the same grub.cfg.
- The test layout without any Xen file is rejected by `grub2-script-check` the same way with both packages (an
  existing behaviour of main; a Qubes dom0 always has Xen).
- Lint: `sh -n` clean; both CI shellcheck commands pass.
- Not tested: an AEM boot on TPM and TXT hardware (none available). The boot only reads grub.cfg, which didn't change.
- Proof: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/2463613b56dfd2e5c796afce4f283867abef7ca1/proofs/QubesOS__qubes-antievilmaid__grub-version-sort/README.md

## Decisive lines (for the plain folds; verbatim from the proof traces)

R4.4, warnings per `grub2-mkconfig` run (traces/r44/shipped-boot.txt, fix-boot.txt, shipped-again-boot.txt):

    $ rpm -q anti-evil-maid
    anti-evil-maid-4.2.1-1.1.fc41.noarch
    $ grep -o 'is deprecated' shipped/grub2-mkconfig.log | wc -l
    30
    $ rpm -q anti-evil-maid
    anti-evil-maid-4.2.1-1.1.fc41.t3.noarch
    $ grep -o 'is deprecated' fix/grub2-mkconfig.log | wc -l
    0
    $ rpm -q anti-evil-maid
    anti-evil-maid-4.2.1-1.1.fc41.noarch
    $ grep -o 'is deprecated' shipped-again/grub2-mkconfig.log | wc -l
    30

R4.4, the three helpers deleted from the library (traces/r44/shipped-sim.txt, fix-sim.txt):

    shipped: /etc/grub.d/19_linux_xen_tboot: line 222: version_find_latest: command not found
             [exit status 127]
    fix:     $ cmp sim/fix.cfg /boot/grub2/grub.cfg && echo identical
             identical

R4.4, grub.cfg of the test layouts, shipped vs fix (traces/r44/compare-shipped-fix.txt; R4.3 has the same result):

    alias.cfg: identical, 26465 bytes
    debug-xen.cfg: identical, 37641 bytes
    five-kernels.cfg: identical, 52926 bytes
    no-xen.cfg.new: identical, 5138 bytes
    old-kernel.cfg: identical, 35411 bytes
    two-xen.cfg: identical, 44467 bytes
    xen-old.cfg: identical, 33747 bytes

## References
- Fixes QubesOS/qubes-issues#11415
- GRUB commits 32d97497 ("templates/linux_xen: Fix quadratic algorithm for sorting menu items") and 04d2a50f.

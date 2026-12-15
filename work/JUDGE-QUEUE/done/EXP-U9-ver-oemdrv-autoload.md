# EXP-U9-ver-oemdrv-autoload: posted (judge JQ15-U9)

- Issue: https://github.com/QubesOS/qubes-issues/issues/11406 (GraphQL createIssue, Bug report template; `P: default`, type Bug)
- PR: https://github.com/QubesOS/qubes-anaconda/pull/43, head f5dbb1bfacf5b547d4efb128df2cd86b8d4a982b, signed C639016166787AC6, `policy/qubesos/code-signing` success, mergeable
- Tree 0a17b2fb6ebc32155d11105fb8f9d8e26e5fc779 = the lane's tested commit 43dcbb9 (only author email fixed to the key UID noreply address, commit message rewritten with `Fixes`).
- Freshness: no OEMDRV/QUBES_OEM issue or PR in QubesOS; main still 388f85b; merge-tree clean with #42; release4.3 ends at Patch0045 (spec context differs, noted).

Maintainer-view checks:
- `QUBES_OEM` GRUB entry passes `inst.ks=hd:LABEL=QUBES_OEM` -> `hd)` case in kickstart-genrules.sh, untouched by the patch; same path exercised by the explicit `inst.ks=hd:LABEL=OEMDRV:/ks.cfg` regression run. openQA `install_oem.pm` uses QUBES_OEM, not OEMDRV.
- Honest note added: the QUBES_OEM entry also becomes GRUB's default when such a volume exists, but it is visible in the menu.
- `ignore_oemdrv_disks()` (stage 2) stays; harmless.
- Screenshot (installer-welcome-gui.png) checked: plain Welcome screen, legible, but shows nothing about the bug, so linked from the regression sentence instead of embedded.

Changes vs planned text: shorter lead with the threat (qube-settable label), 4-row table instead of 5, two folds (before/after/control; regression + build excerpts) instead of four, dropped the 200-line rpmbuild dump and the test-RPM build log (linked via proof), untested list made explicit (no full install, no rebuilt ISO, no QUBES_OEM boot, no bare metal).
Priority: [sec:mid] kept (needs an OEMDRV-labelled volume attached at install time).

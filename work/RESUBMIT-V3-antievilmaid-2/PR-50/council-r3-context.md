Context for the patch round of the rework of QubesOS/qubes-antievilmaid#50.

- The repository has no unit tests (guide: test on hardware; CI runs shellcheck on sbin/ and 90anti-evil-maid/ and RPM builds). So the series is one commit with no test commit.
- Round 1 (plan) points B1 and B3 were rejected with evidence: GRUB's own 20_linux_xen (Fedora 41 copy, util/grub.d/20_linux_xen.in lines 250-251, `set -e` on line 2) has exactly these two inline pipelines; this script is kept rebased on that template (commit c43309d "Rebase 19_linux_xen_tboot against current 20_linux_xen"). The only AEM-specific differences are the '.~1'/'.~2' markers and tac, both explained in the comment.
- End-to-end proof on this exact tree (448417784ed0aec99668919ade69992e9e74c1d7): RPM built with the spec, installed with dnf on R4.4 (GRUB 2.12) and R4.3 (GRUB 2.06) in KVM VMs; R4.4 warnings 30 -> 0 -> 30 (shipped, fix, shipped again); grub.cfg byte-identical for the installed /boot and six layouts on both releases; helpers deleted from a 2.12 library copy: exit 127 shipped vs exit 0 with identical grub.cfg. Order checks: 0 differences over 511+255+127+127 lists of names Qubes installs. Proof: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/2463613b56dfd2e5c796afce4f283867abef7ca1/proofs/QubesOS__qubes-antievilmaid__grub-version-sort/README.md
- Lint on this tree: sh -n exit 0; both CI shellcheck commands exit 0 (shellcheck 0.9.0); shellcheck -s sh on the file 70 findings on main, 62 here.
- Not tested: an AEM boot on TPM and TXT hardware.

- Final commit 162da3673fa9c05ad790074748d9399906a78636, tree 448417784ed0aec99668919ade69992e9e74c1d7 (git rev-parse HEAD^{tree}). Patch round 2 was clean; only commit-message wording changed since.
- style_check --kind shape on this branch: 0 failures, 0 warnings; 18 changed non-test code lines.

# EXP-U13-ver-builderv2-copy-out-isolation-pr: done (JQ21-U13)

Posted: https://github.com/QubesOS/qubes-builderv2/pull/274 `executors: unpack copy-out into a temporary directory [sec:mid]`
Signed commit dc43204f47f6e94535057a897007963252c76d66 (key C639016166787AC6; code-signing: success, GitHub verified).
Branch faycalbaklouti:fix/copy-out-staging on main 12fc331b. PR-only (no qubes-issues ticket, per Ben's steer).
Proof (updated): https://github.com/faycalbaklouti/qubes-os-security-lab/blob/36f19444afacb1ed78b4ba587028726b7fda1f4f/proofs/QubesOS__qubes-builderv2__copy-out-isolation/README.md

Maintainer-view review:
- Checked all copy_out callers (fetch, source/build rpm/deb/arch, chroot_rpm/deb/archlinux, template, installer, windows). QubesExecutor already deleted the destination before copy-out, so no caller relied on merging; ContainerExecutor now matches that. chroot mock/<nva> trees carry no root fs (root_cache tarballs, dnf_cache), so the new absolute-symlink rejection in the container executor doesn't hit them; qfile-unpacker already rejects those for the qubes executor.
- no_fail_copy_out_allowed_patterns still works (ExecutorError raised inside the with block, temp dir removed).
- qfile-unpacker has no option to restrict entries, so staging in a temp dir is the general small fix. Error message prints names via list repr (control chars escaped).
- Nit left as is: `except RuntimeError` around Path.resolve() is dead on Python 3.13+ but needed on 3.11 (Debian 12).
- Gap closed: added a live normal-use regression through the real LinuxQubesExecutor.run() (single file over older copy, missing -debuginfo skipped, dir with internal symlink over older dir, sibling untouched): identical on main and patch. black -l80 clean; mypy output identical on main/patch (15 pre-existing, none in executors); CI pytest targets: same 11 env failures both, 2 new tests fail on main and pass with patch.
- Zero overlap with open PRs #272/#273 (ours), #271, #218 (files list checked).

Prose changes vs the planned text: led with what breaks, stated the emulated compromise and behaviour changes visibly, replaced the dense "Tested" paragraph with a table, 3 folds (attack run, regression run, container+pytest/black/mypy).
Lab: aws4 lab1 dom0 boot_id 67a87fa9-1d40-4abe-a6a0-7488be1aa60a, throwaway e2e-jq21-builder/bdvm + policy removed.

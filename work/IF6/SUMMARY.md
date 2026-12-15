# Lane IF6 Summary: Updates, Templates, Dist-Upgrade, and Installer Bug Fixes

Lane IF6 triaged 28 open user-reported issues across `C: updates`, `C: templates`, `C: dist upgrade`, `C: installer`, `qubes-update-gui`, `qubes-vm-update`, `qubes-dom0-update`, and `qvm-template` (`triage.md`), and delivered 2 end-to-end proven fixes on live Qubes OS 4.3.2 with published proof records and judge-queue PR manifests. No public GitHub, mailing-list, or Matrix posts were made directly by this lane.

## Delivered Fixes

### 1. `QubesOS/qubes-issues#10117` (`QubesOS/qubes-desktop-linux-manager`)
- Problem: `ProgressPage` only connected `GtkTreeView::row-activated` on `progress_list` (which GTK 3 skips when a rapid click releases after slight pointer motion onto another row, leaving `Gtk.TreeSelection` on the new row while the details header and log stay on the previous qube) and indexed `self.vms_to_update` by `TreePath` index instead of reading `model[tree_iter][0]` (showing the wrong qube when returning from a sorted `summary_list`).
- Fix: Connect `GtkTreeSelection::changed` on `self.selection` and read the `RowWrapper` from `model[tree_iter][0]`. Commit `9e98d775911d90cb3c66b3be2bce30f2d5bcace1` on `origin/main` (`364dc8a94d3d`); cherry-picks cleanly (`rc=0`) onto `origin/release4.3` (`abed786495fb`) and merges cleanly (`git merge-tree` `rc=0`) with open PRs `#363`, `#365`, `#350`, and `#325`.
- Artifacts in lane dir:
  - Patch & bundle: `patches/01-qubes-desktop-linux-manager-10117.patch`, `patches/01-qubes-desktop-linux-manager-10117.bundle`
  - Planned PR text: `planned/pr-qubes-desktop-linux-manager-10117.md`
  - Proof logs & QMP whole-screen captures (`1280x800`): `proof/QubesOS__qubes-desktop-linux-manager__updater-selection-details/README.md`, `before-run.log`, `after-run.log`, `regression-run.log`, `unit-ci.log` (`93 passed`, `black -l88`, `pylint 10.00/10`, `mypy`), `01-before-rapid-click-mismatch.png`, `02-before-sorted-summary-mismatch.png`, `03-after-rapid-click-synced.png`, `04-after-sorted-summary-synced.png`
- Published proof permalink: `https://github.com/faycalbaklouti/qubes-os-security-lab/blob/c897057cccb7b9fc0b962b18d05921a908958274/proofs/QubesOS__qubes-desktop-linux-manager__updater-selection-details/README.md`
- Judge-queue manifest: `/srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE/items/IF6-desktop-linux-manager-10117-pr.json`

### 2. `QubesOS/qubes-issues#10392` (`QubesOS/qubes-core-admin-linux`)
- Problem: `qubes-builder-debian` removes `/var/cache/apt/archives` in `09_cleanup.sh`, and `vmupdate`'s `APT.upgrade_internal()` recreated `/var/cache/apt/archives/partial` as `0755 root:root` instead of `0700 _apt:root`. On the first update of a Debian 13 template, `pkgAcquire::Run` failed `_apt` privilege separation (`13: Permission denied`), emitted a permission warning, and downloaded packages unsandboxed as `root`.
- Fix: Add `APT._prepare_archive_dir()` to ensure `Dir::Cache::Archives` is traversable (`0755`) when created and set `partial` to mode `0700` owned by `APT::Sandbox::User` (`_apt:root`) when running as `root`. Commit `97f30ff0e2d582b0e1c17caaa0e90b6d57236db0` on `origin/main` (`f2120f69f8fa`); cherry-picks cleanly (`rc=0`) onto `origin/release4.3` (`261db2ec539d`) and merges cleanly (`git merge-tree` `rc=0`) with open PRs `#250` through `#255` (trivial rebase noted if `#213` merges first).
- Artifacts in lane dir:
  - Patch & bundle: `patches/02-qubes-core-admin-linux-10392.patch`, `patches/02-qubes-core-admin-linux-10392.bundle`
  - Planned PR text: `planned/pr-qubes-core-admin-linux-10392.md`
  - Proof logs: `proof/QubesOS__qubes-core-admin-linux__apt-partial-sandbox-perms/README.md`, `before-run.log` (reproduces `apt/cache.py:410` unsandboxed download warning verbatim on stock `4.3.26-1.fc41`), `after-run.log` (zero warning, `0755 root:root` `archives`, `0700 _apt:root` `partial`, `libunbound8` & `python3-unbound` upgraded to `1.26.3-0+deb13u1` on patched `4.3.26-1.patched.fc41`), `regression-run.log` (`EXIT_CODE=100` on repeat Debian 13 run and Fedora 44 DNF5 update), `unit-ci.log` (`47 passed`, 100% patch coverage, `black -l80`, `pylint 10.00/10`, `mypy`)
- Published proof permalink: `https://github.com/faycalbaklouti/qubes-os-security-lab/blob/b447be018b3de7c9ba76d275d7b499dc92c3f423/proofs/QubesOS__qubes-core-admin-linux__apt-partial-sandbox-perms/README.md`
- Judge-queue manifest: `/srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE/items/IF6-core-admin-linux-10392-pr.json`

## Triage, Cleanup, and Model Provenance

- Full 28-issue triage ledger: `triage.md`; claims recorded under flock in `/srv/qubes-lab/runs/completion-20261212/ISSUE-FIX-CLAIMS.txt`.
- Cleanup verified: private nested lab `aws4:/srv/e2e/if6`, build directory `aws4:/srv/qubes-lab/runs/IF6`, temporary `if6-*` podman images on `aws4`, and local `/tmp/opencode/completion-20261212/IF6` were all removed; shared `aws4:/srv/e2e/lab1` was verified intact.
- Model provenance: all resumed investigation, patching, live verification, proof publication, and drafting steps ran on `google/gemini-4-carbon` with zero policy refusals. Both judge-queue items note that an independent `anthropic/claude-opus-5-5` clarity/priority/maintainer-view review and PGP commit signing (`C639016166787AC6`) remain open for the judge workers before upstream submission.

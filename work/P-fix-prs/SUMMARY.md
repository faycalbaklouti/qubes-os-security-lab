# Lane P: fixes to qubes-core-admin#1016 and qubes-antievilmaid#49

Both PRs: signed commits pushed with `--force-with-lease`, pushed trees equal the tested trees, tested end to end, descriptions edited in place (short summary + result table + verbatim traces in `<details>`), marked ready for review again. No comments were posted. No maintainer had commented or reviewed either PR (only codecov's bot comment on #1016).

## QubesOS/qubes-core-admin#1016 "qubes.GetDate, qvm-sync-clock: add lock and timeout"

Old head `09163b4f` -> new head **`d70e16bf`** (two signed commits on upstream `main` `d6f47cb4`):
`b70dffeb` "qubes.GetDate: detect dom0 as clockvm by name" and `d70e16bf` "qubes.GetDate, qvm-sync-clock: add lock and timeout". Diff vs main: +184/-5 (was +596/-58), no quote churn.

Defects confirmed:
- dom0 as clockvm: confirmed with the real qubesadmin (core-admin-client `9bd168a0`, harness: `AssertionError at __init__.py:510`) and live on bare-metal Qubes 4.3.2: stock and old head crash, new works. Note: stock `main` qubes.GetDate already had this bug (`clockvm.klass`), the old head added it to qvm-sync-clock too. Fixed by `clockvm.name == 'dom0'` (as qubesadmin's run_service does).
- shared 10 s budget (second reviewer): confirmed; new code has a 60 s lock wait and a 10 s per-call limit.
- quote churn: removed; the rewrite is a minimal patch on upstream style (CI's black only covers `qubes/`).

Tests: new `qubes/tests/rpc_getdate.py` (4 tests; mock clockvm with `spec=[name,is_running,run_service]`, real child processes). main: 4 failed; commit 1: its test passes, the 3 others fail; commit 2: 4 passed (x5 runs). black -l80 and pylint clean. GitLab CI: all green (`checks:tests`, `checks:pylint`, `lint`, `mypy`, builds); code-signing success.

End to end (bare-metal `perf2bm`, Qubes 4.3.2, qubes-core-dom0-4.3.53, KSM off), proof in `proof/1016/`:

| Case | main | old head | new |
|---|---|---|---|
| 60 callers, clock qube normal | 60/60 | 60/60 | 60/60 |
| 60 callers, clock qube 0.6 s | 31/60 | 14/60 | 60/60 (41 s) |
| 30 callers, clock qube never answers: qrexec-clients in dom0 | 24 (stay) | max 1 | max 1 |
| clockvm=dom0: qube call / qvm-sync-clock | AssertionError / rc 1 | fails / AssertionError | works / rc 0 |
| qvm-sync-clock, healthy / stalled clock qube | rc 0 / hangs >40 s | rc 0 / - | rc 0 / rc 1 after 10 s |

Harness rerun of the second reviewer's `ca1016-test.sh` (`logs/core-admin-1016-concurrency.log`): healthy 60 callers at 0.6 s: main 60/60, old head 16/60, new 60/60; hung clock qube: max stalled 40 / 1 / 1.
Restored on perf2bm: files back (rpm -V clean incl. mtime), clockvm back to default (none), all `e2e-p-*` qubes removed, lock files removed.

## QubesOS/qubes-antievilmaid#49 "aem: validate label, refuse symlinks, harden mounts"

Old head `934af7ec` -> new head **`bb057f93`** (one signed commit, amended): `validlabel "$OLD_LABEL"` in `sbin/anti-evil-maid-install`, `find` added to `90anti-evil-maid/module-setup.sh` (+2/-1 vs old head). Commit message rewritten to cover install. Both defects confirmed (harness `logs/aem-49-harness.log`, then end to end). shellcheck (CI commands) passes; GitLab CI green; code-signing success.

End to end: throwaway Fedora 41 KVM VM on AWS with LUKS2 root, swtpm TPM 2.0, two USB sticks; signed stock `anti-evil-maid-4.2.1` (identical to main) vs RPM built from `bb057f93`; real tpm-setup, install, seal (service and manual), initramfs unseal at boot. Proof in `proof/49/` (README, per-boot logs, full serial consoles, whole-screen screendumps).

| Step | stock | pr |
|---|---|---|
| install on stick labelled `../qubes` | `/var/lib/qubes` moved to `/var/lib/anti-evil-maid/aem` | kept |
| second stick slot | 0 (dup) | 1 |
| boot, label `aem/../../../lib` | accepted; seal writes `/var/lib/secret.fre`, mounts stick over `/usr/lib` (`usr-lib.mount`) | `has wrong label`, seal skipped |
| boot, `aem/tpms` symlink | copied | `contains symlinks` |
| manual seal, `aem` -> /root/victim | victim files deleted/rewritten | `Refusing to sync` |
| normal boot | secret shown, reseal ok | same |

Stand-ins / untested (stated in the PR): no DRTM (no TXT/tboot/Xen boot; sealed to PCR 0+13 instead of 13,17,18,19), no hardware TPM, no boot from the stick. PR left ready (not draft) because the PR's code paths all ran for real; the orchestrator may decide otherwise.

## Open items for the orchestrator

- Publish `proof/1016/` and `proof/49/` and add the permalinks (and the screenshot `proof/49/pr/boot2-screen.png`) to both PR bodies.
- The new rule 6b (independent clarity review by a separate subagent) was not applied: this lane cannot spawn subagents. Both bodies should get that review.
- Nested lab dom0: a queued read/modify check (`live-1016.cmd`, would set clockvm=dom0 temporarily with a restoring trap) timed out without the dom0 ever echoing its start marker, so it most likely never ran; the lab dom0 was unreachable afterwards over both hvc1 and `dom0-raw`, so `qubes-prefs clockvm` there (expected `sys-net`) is unverified.
- AWS: VM images deleted; podman images `p-fix-prs:f44` and `p-aemvm:f44` remain (about 1 GB).

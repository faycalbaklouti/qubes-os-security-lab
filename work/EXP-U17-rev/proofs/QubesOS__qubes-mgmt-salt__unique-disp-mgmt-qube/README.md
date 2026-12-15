# End-to-End Proof: `QubesOS/qubes-mgmt-salt` fresh unique management DispVM (revised)

- **Upstream base (`main`)**: `f3619c8a669cc76961f551fae64ed618b0d6e4bb`
- **Revised patch commit (unsigned, ready to sign)**: `b3e0430f5e378bb9336c1ba5b0d37a60cb2fb22e` (tree `25525ef8b3b92687b82fae80f6083d873dc8308a`)
- **R4.3.2 release base tested live**: `release4.3` `1dbe07847051` (`qubes-mgmt-salt-admin-tools-4.2.4-1.fc41.noarch` stock vs `qubes-mgmt-salt-admin-tools-4.2.4-2.u17rev.fc41.noarch` built from `1dbe07847051` + this fix)
- **Environment**: Nested Qubes OS 4.3.2 lab (`KSM on at L0`; `hostname=dom0`, `boot_id=501e4570-4dcf-4fbd-89b4-dc52cd64d32c`, dom0 kernel `6.18.64-1.qubes.fc41.x86_64`, Xen `4.19.6`, `qubes-core-admin-client-4.3.36-1.fc41.noarch`, template `fedora-44-xfce`).

## Summary of Results

| Check | Stock (`4.2.4-1.fc41`) | Patched (`4.2.4-2.u17rev.fc41`) | Raw Log |
|---|---|---|---|
| Untrusted `--paranoid-mode` backup restores hidden `AppVM` `disp-mgmt-e2e-u17-victim` (`internal=1`), then `qubesctl --skip-dom0 --targets=e2e-u17-victim --show-output test.ping` runs | Reused restored `AppVM`, returned `hi-from-restored-appvm`, wrote `/tmp/u17_01_root_proof` as `uid=0(root)` in `e2e-u17-victim`, and captured `/home/user/QubesIncoming/dom0/srv/pillar/combined.sls` | Created fresh `DispVM` `disp-mgmt-e2e-u17-vict-96a9a6e0`, returned `True` (`QUBESCTL_AFTER_RC=0`), auto-cleaned it, never started restored `AppVM` (`0` qubesd events), `CONFIRMED_NO_HIJACK` | [before-stock-4.2.4-1.txt](before-stock-4.2.4-1.txt), [after-patched-4.2.4-2.u17rev.txt](after-patched-4.2.4-2.u17rev.txt) |
| Regression 1a: parallel `qubesctl --max-concurrency=2` on two VMs sharing a 21-char prefix (`e2e-u17-sharedprefix-vm1`, `e2e-u17-sharedprefix-vm2`) | Both truncate to `disp-mgmt-e2e-u17-sharedprefix-` | Both returned `True` (`PARALLEL_RC=0`), created distinct disposables `disp-mgmt-e2e-u17-shar-4b501289` and `disp-mgmt-e2e-u17-shar-7faf1d7a`, `0` leftovers | [regressions-live-4.2.4-2.u17rev.txt](regressions-live-4.2.4-2.u17rev.txt) |
| Regression 1b: misconfigured management template (`fedora-44-xfce`) | Propagated `QubesValueError` immediately | Propagated real `QubesValueError` (`template_for_dispvms=True`) on attempt `1` without retrying | [regressions-live-4.2.4-2.u17rev.txt](regressions-live-4.2.4-2.u17rev.txt) |
| Regression 1c: live R4.3.2 candidate name collision (`disp-mgmt-e2e-u17-vict-deadbeef` pre-exists) | Fixed name lookup reused existing domain | Retried cleanly to `disp-mgmt-e2e-u17-vict-feedface`, `RC=0`, `True`, auto-cleaned | [regressions-live-4.2.4-2.u17rev.txt](regressions-live-4.2.4-2.u17rev.txt) |
| Regression 1d: live pre-start failure inside `try:` (setting `features['gui']`) | Pre-start property writes sat outside `try:`, leaking unstarted `DispVM` | Caught error and removed unstarted `disp-mgmt-e2e-u17-vict-a366c65d` from `qubesd` (`CONFIRMED_PRE_START_CLEANUP_NO_LEAK`) | [regressions-live-4.2.4-2.u17rev.txt](regressions-live-4.2.4-2.u17rev.txt) |
| Unit tests & pylint | Fails on parent `f3619c8` | `8/8` unit tests pass (`F01_UNIT_ALL_8_PASS`, including R4.4 `QubesException` collision and `QubesDaemonNoResponseError`); 0 pylint messages on changed lines | [unit-tests.txt](unit-tests.txt), [pylint.txt](pylint.txt) |

## Untested Scope

- Not tested on bare-metal hardware or on a live R4.4 `dom0` host (the R4.4 `QubesVMAlreadyExistsError` -> `QubesException` collision retry path is covered by unit test 4).
- Not tested alongside `main`'s `/run/qubes/policy.d/` signal-blocking changes (`d8a2787`), which are orthogonal to `DispVM` allocation and cleanup.

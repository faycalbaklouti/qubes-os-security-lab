# End-to-End Proof: `QubesOS/qubes-mgmt-salt` fresh unique management DispVM

- **Upstream base (`main`)**: `f3619c8a669cc76961f551fae64ed618b0d6e4bb`
- **Patch commit (unsigned, ready to sign)**: `9748b2fd647a0b65e5280b2ce6cd4ae8446312e3` (tree `c659793ca2db31a226fd5e52ffdae2a6d229af52`)
- **R4.3.2 release base tested live**: `release4.3` `1dbe07847051` (`qubes-mgmt-salt-admin-tools-4.2.4-1.fc41.noarch` stock vs `qubes-mgmt-salt-admin-tools-4.2.4-2.u17.fc41.noarch` built from `1dbe07847051` + this fix)
- **Environment**: Nested Qubes OS 4.3.2 lab (`KSM on at L0`; `hostname=dom0`, `boot_id=24496f04-737e-4e14-9bc8-e8e71ace04e5`, dom0 kernel `6.18.64-1.qubes.fc41.x86_64`, Xen `4.19.6`, `qubes-core-admin-client-4.3.36-1.fc41.noarch`, template `fedora-44-xfce` with `qubes-mgmt-salt-vm-connector-4.2.4-1.fc44.noarch`).

## Summary of Results

| Check | Stock (`4.2.4-1.fc41`) | Patched (`4.2.4-2.u17.fc41`) | Raw Log |
|---|---|---|---|
| Untrusted `--paranoid-mode` backup restores hidden `AppVM` `disp-mgmt-e2e-u17-victim` (`internal=1`), then `qubesctl --skip-dom0 --targets=e2e-u17-victim --show-output test.ping` runs | Reused restored `AppVM`, printed `hi-from-restored-appvm`, executed `uid=0(root)` in `e2e-u17-victim` (`/tmp/u17_01_root_proof`), kept persistent `AppVM` | Created fresh `DispVM` `disp-mgmt-e2e-u17-vict-22b7dc28` from `default-mgmt-dvm`, returned `e2e-u17-victim: True`, auto-cleaned `DispVM`, `CONFIRMED_NO_HIJACK` | [before-stock-4.2.4-1.txt](before-stock-4.2.4-1.txt), [after-patched-4.2.4-2.u17.txt](after-patched-4.2.4-2.u17.txt) |
| Parallel `qubesctl` on two targets sharing a 21-char prefix (`e2e-u17-sharedprefix-vm1`, `e2e-u17-sharedprefix-vm2`) | Both truncate to `disp-mgmt-e2e-u17-sharedprefix-` | Both succeeded (`True`, `RC=0`) using distinct auto-cleaned disposables (`disp-mgmt-e2e-u17-shar-cdb90c34`, `disp-mgmt-e2e-u17-shar-0aa76493`), zero leftovers | [regression-parallel-shared-prefix.txt](regression-parallel-shared-prefix.txt) |
| Unit tests (pre-planted rogue `AppVM`, shared 21-char prefix, failed-start cleanup) | Reuses rogue `AppVM`, leaks unstarted `DispVM` | `3/3` pass (`F01_UNIT_ALL_3_PASS`) | [unit-tests.txt](unit-tests.txt) |

Note on the parallel test in `after-patched-4.2.4-2.u17.txt`: the first parallel run booted two halted targets simultaneously under heavy nested load alongside extra VMs and hit the 120 s nested `qrexec_timeout` (`qubesd` still created and auto-cleaned two distinct disposables `disp-mgmt-e2e-u17-shar-4a546519` and `disp-mgmt-e2e-u17-shar-1adc313e`). Re-running with the two targets already started (`regression-parallel-shared-prefix.txt`) succeeded on both (`True`, `RC=0`) with strict per-VM policy separation.

## Untested Scope

- Not tested on bare-metal hardware or with `qubes-mgmt-salt` `main`'s `/run/qubes/policy.d/` signal-blocking changes (`d8a2787`), which are orthogonal to the DispVM creation and cleanup hunks.
- The `finally:` cleanup path on `QubesVMNotStartedError` was verified in unit tests (`unit-tests.txt`) rather than by forcing an OOM failure in dom0.

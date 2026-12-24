# Unpausing a qube with a stopped qrexec agent skips its deferred NetVM change

On Qubes OS 4.3.2, a qube keeps its old NetVM after being unpaused if its qrexec agent was not running. `qvm-prefs` shows no NetVM, but the deferred value is still set, the Xen vif stays attached, and packets keep arriving at the old NetVM.

The function `on_domain_unpaused_net()` is in `qubes/vm/mix/net.py`. It returns at `if not self.is_fully_usable(): return` before applying the deferred NetVM change. That skips the deferred change whenever `is_qrexec_running()` is false. The line is 407 on release4.3 at `d092db8bd99f77b08eefa6e63e39b3313c26db34`, and 403 on main at `8e45f31d198d5e70a991e77ab38395ea60424ada`.

## Environment

Qubes OS 4.3.2, dom0 `qubes-core-dom0-4.3.51-1.fc41.noarch`, Xen 4.19.5. Memory deduplication (KSM) was off. `test-nvm` is the old NetVM and `test-nvm2` is the new NetVM. InEchos is the Icmp: InEchos counter in /proc/net/snmp at `test-nvm`. The vif_rx value is the rx_bytes:rx_errs counter in /proc/net/dev on the guest vif in `test-nvm`.

## Scope

All runs shown here are pre-fix. No patched run is included. R4.4 (main) was verified by code inspection only.

## Live result

The trace contains three pre-fix runs:

1. Run 1 (control): `qubes-qrexec-agent` was running, the qube was paused, reassigned to `netvm=""` while paused, and then unpaused.
2. Run 2: `qubes-qrexec-agent` was stopped before pause, the qube was paused, reassigned to `netvm=""` while paused, and then unpaused.
3. Run 3: `qubes-qrexec-agent` ran, the qube was paused, reassigned to running `test-nvm2` while paused, and then test-nvm2 was stopped before unpause.

| Run | Setup | State after unpause | Traffic over 6 s |
|---|---|---|---|
| Run 1 (control) | agent running, reassigned to `netvm=""` | `netvm=[] deferred=[] vifs=[]` | `InEchos 20 -> 20` |
| Run 2 | agent stopped before pause, reassigned to `netvm=""` | `netvm=[] deferred=[test-nvm]`, vif stays attached | `InEchos 39 -> 53`, `vif_rx 3960 -> 5136` |
| Run 3 | agent running, reassigned to `test-nvm2`, then `test-nvm2` stopped | `netvm=[test-nvm2] deferred=[test-nvm]`, vif stays attached | `InEchos 35 -> 51`, `vif_rx 3624 -> 4968` |

Run 3 returns early in `apply_deferred_netvm()`, at `if self.netvm and not self.netvm.is_running(): return`. That check is in `qubes/vm/mix/net.py` at line 373 on release4.3 and line 369 on main, at the commits above.

## Files

`live-qubes432-deferred-netvm.log` contains the trace from the live Qubes OS 4.3.2 system.

Written with AI assistance: this proof README was written by Claude Sonnet 5.6 from the recorded live output and reviewed by `ai-gateway/gemini/gemini-4-neon`.

# Unpausing a qube with a stopped qrexec agent or stopped NetVM skips its deferred NetVM change

A qube can keep its old network connection after being unpaused when its `netvm` was changed while it was paused. `qvm-prefs` shows the new `netvm`, but the old Xen vif stays attached and packets keep reaching the previous NetVM. This happens in two cases: when the qube's qrexec agent is not running, and when the replacement NetVM is stopped before the unpause.

The unpause handler returned at `if not self.is_fully_usable(): return`, which skips a pending change whenever qrexec is not running. `apply_deferred_netvm()` returned at `if self.netvm and not self.netvm.is_running(): return`, leaving the old interface attached when the old NetVM was still running.

The fix removes the usability gate from the unpause handler. It skips only the uplink wait when qrexec is not running, and detaches the old interface when the replacement NetVM is stopped. The attachment stays pending in an empty `deferred-netvm-original` until the new NetVM starts or the qube unpauses again. The changes target `main` and affect `release4.3`.

## Environment

Qubes OS 4.3.2, dom0 `qubes-core-dom0-4.3.51-1.fc41.noarch`, `qubes-core-qrexec-dom0-4.3.15-1.fc41.x86_64`, Xen `4.19.5-2.fc41.x86_64`. Memory deduplication (KSM) was off. The scratch qubes are referred to by role as `app`, `net1` (the old NetVM) and `net2` (the new NetVM). Each NetVM had a dummy `test0` interface reached from `app`. Traffic was measured with ICMP echo counters in `/proc/net/snmp` and vif receive counts in `/proc/net/dev` at `net1`.

The patched run used the same three hunks as the submitted diff, applied to `/usr/lib/python3.13/site-packages/qubes/vm/mix/net.py`, with `qubesd` restarted. After the run, the original file was restored, `qubesd` was restarted, and all scratch qubes were removed.

## Live result

| Arm | Run | State after unpause | Traffic |
|---|---|---|---|
| Before (unpatched 4.3.2) | agent stopped, `netvm` to none | `netvm=[] deferred=[net1] vifs=[/local/domain/98/backend/vif/110/0]` | `InEchos_net1 29 -> 36`, `vif_rx_net1 1076 -> 1720` |
| Before (unpatched 4.3.2) | replacement `net2` killed while paused | `netvm=[net2] deferred=[net1] vifs=[/local/domain/98/backend/vif/111/0]` | `InEchos_net1 68 -> 75`, `vif_rx_net1 3372 -> 3960` |
| After (patched) | agent stopped, `netvm` to none | `netvm=[] deferred=[not set] vifs=[]` | `InEchos_net1 81 -> 81`, `vif_rx_net1 [] -> []` |
| After (patched) | replacement `net2` killed while paused | `netvm=[net2] deferred=[] vifs=[]` | `InEchos_net1 108 -> 108`, `vif_rx_net1 [] -> []` |
| After (patched) | second pause, then start `net2`, then unpause | `netvm=[net2] deferred=[not set] vifs=[.../vif/115/0]` | `ping net2: 0` |

After the patch, `qvm-unpause` returned 0 in both reported cases and the qubesd journal had no errors. Starting `net2` after the second pause attached the interface on unpause, and `app` could ping `net2`. Normal-use checks also passed: a pause and switch to a running NetVM attached to the new NetVM, a cold boot attached to its NetVM without journal errors, and a NetVM restart under a running client reattached. Requesting a preloaded disposable ran a command and used the preload path. A cold boot with a pending deferred change in `qubes.xml` across a qubesd restart completed with no error and cleared the pending state.

The reverted arm restored the original file (sha256 `9ab6c00948a2b180744fc4ab1ffae5fad526e03e3db43537d11aaec3168374e5`) and restarted `qubesd`. Both old behaviors returned: `netvm=[] deferred=[net1]` with `InEchos_net1 8 -> 15`, and `netvm=[net2] deferred=[net1]` with `InEchos_net1 23 -> 30`. All scratch qubes were then removed and `qubesd` was active with the original file restored. An empty `deferred=[]` in the logs is the empty-string pending marker. `[not set]` or `QubesFeatureNotFoundError` means the feature is absent. The log files are listed below.

## Unit tests

`qubes/tests/vm/mix/net.py` covers all four combinations of `qrexec_running` and a running or unset NetVM on unpause. It asserts attachment and the uplink wait separately, and covers both orders of a stopped replacement NetVM. On the base tree the new tests fail. With only the first fix, the two stopped-NetVM cases still fail. With both fixes the result is `13 passed, 1 skipped`, and the qubesvm and net modules pass `117 passed, 8 skipped`.

## Files

- `live-before-4.3.2.log`: unpatched live trace (agent stopped and replacement NetVM stopped).
- `live-after-4.3.2.log`: patched live trace, including second pause and normal-use regressions.
- `live-boot-pending-4.3.2.log`: cold boot with a pending deferred change across a qubesd restart.
- `live-preload-4.3.2.log`: preloaded disposable request and use.
- `live-reverted-4.3.2.log`: restored original file, old behavior, cleanup.
- `unit-tests.log`: base, fix-1-only, fixed and neighbouring unit results.

## Steps and models

<details>
<summary>Models by step</summary>

| Step | Model |
|---|---|
| Plan phase | Claude Fable 5.2 |
| Code, tests, PR text, reply and proof README | Claude Sonnet 5.6 |
| Council reviews (plan, patch, final shape) | GPT 6.3 Astra (`openai/gpt-6.3-astra`) |
| Live Qubes OS 4.3.2 before/after/reverted runs | run by the assistant on Qubes OS 4.3.2, recorded above |

</details>

Written with AI assistance: the plan was written by Claude Fable 5.2, the code, tests, text and proof were written by Claude Sonnet 5.6, GPT 6.3 Astra reviewed the plan, patch and final tree, and the live runs were executed on Qubes OS 4.3.2 as recorded above, with no manual edits.

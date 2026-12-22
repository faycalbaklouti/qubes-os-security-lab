Yes, I reproduced the freeze on R4.4 with 306 qubes (15 running, KSM off) once event dispatch was working. Next stayed enabled with no spinner. A second click reached the restart phase before the confirmation page drew; the test intercepted it without restarting any qubes.

On the tested `qubes-desktop-linux-manager-4.4.0-1.47` build with `gbulb` 0.6.6, the updater schedules its event listener. The listener fails with `RuntimeError: no running event loop`. Without `connection-established`, the startup cache stays in place. Next took about 23 ms, but `is_running()` still reported a qube as halted after I started it with the updater open.

Starting the listener inside the running loop exposes the stall. When the connection clears the cache, `populate_restart_list()` makes 637 synchronous RPCs on the GTK thread. Those include 305 `admin.vm.property.GetAll` calls to find derived qubes and 303 `admin.vm.CurrentState` calls.

| With a working listener and warm `qubesd` | Next median (range), ms | Runs | RPCs |
|---|---:|---:|---:|
| Stock | 1,275 (1,266 to 1,364) | 3 | 637 |
| QubesOS/qubes-core-admin-client#541 | 811 (776 to 845) | 2 | 334 |
| Five qubes-core-admin PRs | 838 (809 to 907) | 3 | 637 |
| Client and server PRs together | 507 (475 to 596) | 3 | 334 |

These are nested-VM measurements, not bare-metal timings. Stock was slower just after provisioning: 1,841 ms (1,709 to 1,895; 3 runs). The first client-only run took 1,481 ms. 

The client PR removes all 303 `CurrentState` calls.  With both stacks, Next still fetches properties for 305 qubes, including halted ones. A separate read-only walk of 14 running candidates took 84.4 ms in one sample on stock `qubesd`.

<details><summary>double-click trace</summary>

```text
RuntimeError: no running event loop
```

Mouse double-click trace excerpt (timestamps in ms):

```text
      "t1_ms": 4661.37,
      "dur_ms": 1303.34,
[...]
      "t0_ms": 4662.18,
[...]
  "restart_phase_calls": [
    {
      "t_ms": 4662.3,
```

</details>

[Benchmark data, traces, and screenshots](PROOF_URL)

Written with AI assistance (R4.4 reproduction, profiling, and X11 verification by Gemini 4 Neon with Gemini 4 Carbon fallback; reply and proof page by GPT 6.2 Sol; reviewed by Gemini 4 Neon).

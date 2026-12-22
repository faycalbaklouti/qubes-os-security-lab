Yes, I reproduced the freeze on nested R4.4 with 306 qubes (15 running, KSM off) once event dispatch was working. Next stayed enabled with no spinner. A double-click, click plus Return, and click plus Space all reached the restart phase before confirmation appeared. The test intercepted the restart.

On `qubes-desktop-linux-manager-4.4.0-1.47` with `gbulb` 0.6.6, the listener starts too early and fails. Without `connection-established`, the startup cache stays in place. Next took about 23 ms, but the updater still saw a newly started qube as halted.

Starting the listener inside the running loop clears the startup cache on connect. Next then makes 637 synchronous RPCs on the GTK thread, including 305 `GetAll` and 303 `CurrentState` calls.

| With a working listener and warm `qubesd` | Next median (range), ms | Runs | RPCs |
|---|---:|---:|---:|
| Stock | 1,275 (1,266 to 1,364) | 3 | 637 |
| QubesOS/qubes-core-admin-client#541 | 811 (776 to 845) | 2 | 334 |
| Five qubes-core-admin PRs | 838 (809 to 907) | 3 | 637 |
| Client and server PRs together | 507 (475 to 596) | 3 | 334 |

Stock took 1,841 ms just after provisioning (1,709 to 1,895 across three runs). The first client-only run took 1,481 ms. The client PR removes all 303 `CurrentState` calls, but the combined stack still fetches properties for 305 qubes on the GTK thread. A separate read-only walk of 14 running candidates took 84.4 ms on stock `qubesd`.

<details><summary>Cold timings, startup, and X11 trace</summary>

Cold, stock took 2,440 ms (2,217 to 2,502 across three runs), and the combined stack took 1,059 ms in one run. The runs were not paired. Median warm startup was 1.1 s with the server PRs, versus 1.7 and 2.4 s in the two stock sets.

The second X11 activation entered the handler 0.81 ms after the first returned for the double-click, 2.66 ms for click plus Return, and 1.88 ms for click plus Space.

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

[Benchmark data, traces, and screenshots](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/f0734490ba85881709a5b7aa8ce2508b7d96ebf5/proofs/QubesOS__qubes-issues__9849-r44-300-qubes/README.md)

Written with AI assistance (R4.4 reproduction, profiling, and X11 verification by Gemini 4 Neon with Gemini 4 Carbon fallback; reply and proof page by GPT 6.2 Sol; reviewed by Gemini 4 Neon).

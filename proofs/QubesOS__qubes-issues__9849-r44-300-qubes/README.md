# Qubes Updater: Next stalls on R4.4 with 306 qubes

The updater freezes while it builds the restart list if its event listener is working. Next stays enabled and no spinner appears. In the X11 test, a second activation reached the restart phase before the confirmation page drew. This is the evidence for [Ben's R4.4 retest request](https://github.com/QubesOS/qubes-issues/issues/9849#issuecomment-7930035093).

## Setup

The December 22, 2026 test used a fresh nested Qubes OS 4.4.1 (Rdevel) install, with 12 vCPUs, 32 GiB assigned and Xorg `:0`. Host and dom0 KSM were off, and QEMU memory merging was disabled. The largest run had 306 qubes, 15 counted as running, including two paused preloaded disposables. There was no bare-metal Qubes comparison. See the [host KSM and CPU record](environment/host-env-record.txt) and [dom0 package and workload record](environment/dom0-env-record.txt).

The test set the real updater UI to the state it reaches after a successful template update. It ran the production Next handler against live `qubesd`, with a 10 ms GTK heartbeat to measure the stall. It didn't install updates. The [client profiler](scripts/profile_updater_gui.py) intercepts the restart phase for the click tests. The [qube setup script](scripts/create_qubes_pool.py), [PR stack runner](scripts/run_pr_arms_n306.sh), and [server profiler](scripts/profile_qubesd_server.py) record the setup and instrumentation. The stack runner needs separate PR diffs and a local diff applicator.

## Why stock can look fast

The tested build is `qubes-desktop-linux-manager-4.4.0-1.47.fc41`, with PyGObject 3.48.2 and `gbulb` 0.6.6. The updater schedules `EventsDispatcher.listen_for_events()` before `app.run()`. GTK dispatches the task before asyncio marks the loop as running. The task fails, leaving the startup cache enabled but without event updates.

```text
RuntimeError: no running event loop
AFTER qvm-start: REAL state = Running | QubesUpdater thinks is_running() = False cache = Halted
```

Next took a median of 22.6 ms at 306 qubes on the shipped setup, but [the updater used stale power state](diagnostic-output.txt).

The profiler's `--fix-events-loop` starts the listener again inside the running loop and waits for `connection-established`. This restores the event handling intended by the [updater's asyncio migration](https://github.com/QubesOS/qubes-desktop-linux-manager/commit/5bcf944) without changing the package. The test did not use PyGObject 3.50 or `gi.events`. Once the event clears the startup cache, `SummaryPage.populate_restart_list()` walks `template.derived_vms` on the GTK thread. It then checks `is_running()` for each derived qube.

## Scaling and PR comparisons

The scaling runs used stock server `qubes-core-dom0-4.4.1-1.101` and client `python3-qubesadmin-4.4.3-1.69`. Times are Next-handler wall times, not the heartbeat gap. The [client samples](profiles/) include both.

| Qubes (running) | Listener | Runs | Next median (min to max), ms | RPCs |
|---|---|---:|---:|---:|
| 12 (5) | As shipped | 3 | 14.1 (13.9 to 15.7) | 6 |
| 50 (10) | As shipped | 3 | 20.6 (12.8 to 20.8) | 11 |
| 150 (15) | As shipped | 3 | 16.1 (15.5 to 25.4) | 16 |
| 306 (15) | As shipped | 3 | 22.6 (21.9 to 34.5) | 16 |
| 50 (10) | Working | 1 | 194.5 | 116 |
| 150 (15) | Working | 3 | 672.0 (640.5 to 690.6) | 326 |
| 306 (15) | Working, steady-state stock | 3 | 1,274.8 (1,266.5 to 1,363.7) | 637 |

At 306 qubes and one successful template result:

| Stack | Warm runs | Warm Next median (min to max), ms | Warm startup median (min to max), ms | Next RPCs | `GetAll` | `CurrentState` |
|---|---:|---:|---:|---:|---:|---:|
| A: stock, steady state | 3 | 1,274.8 (1,266.5 to 1,363.7) | 1,721.6 (1,679.5 to 3,280.2) | 637 | 305 | 303 |
| A: stock, just after provisioning | 3 | 1,840.9 (1,709.4 to 1,895.2) | 2,409.5 (2,382.8 to 2,533.6) | 637 | 305 | 303 |
| B: client PR only | 2 | 810.8 (776.1 to 845.5) | 2,228.0 (1,744.3 to 2,711.7) | 334 | 305 | 0 |
| C: five server PRs only | 3 | 838.0 (809.4 to 907.4) | 1,126.0 (1,099.3 to 2,036.2) | 637 | 305 | 303 |
| D: B and C | 3 | 507.2 (474.5 to 596.1) | 1,138.8 (1,066.0 to 1,270.4) | 334 | 305 | 0 |

Arm B applies [qubes-core-admin-client#541](https://github.com/QubesOS/qubes-core-admin-client/pull/541). The first run took 1,480.5 ms. The table uses the subsequent two warm samples. Arm C applies qubes-core-admin [#1046](https://github.com/QubesOS/qubes-core-admin/pull/1046), [#1047](https://github.com/QubesOS/qubes-core-admin/pull/1047), [#1049](https://github.com/QubesOS/qubes-core-admin/pull/1049), [#1050](https://github.com/QubesOS/qubes-core-admin/pull/1050) and [#1051](https://github.com/QubesOS/qubes-core-admin/pull/1051). The stack results do not isolate each server PR. The slower stock set ran after the qube pool grew.

Stock took a median of 2,439.6 ms cold (2,217.3 to 2,501.7 ms across three runs), including two runs with server tracing. The combined stack took 1,058.6 ms in one cold run with tracing. These were not paired cold trials. All samples are in the [PR stack profiles](arms/).

The client PR fills missing power states from `admin.vm.List`, eliminating 303 `CurrentState` RPCs in the updater path. Median `decode_vm()` time was 0.1508 ms across 18,834 calls in the [stock server trace](server/qubesd_armA_stock_fixev.jsonl). It fell to 0.0100 ms across 17,622 calls in the [combined server trace](server/qubesd_armD_all_fixev.jsonl). The combined stack still queries properties for 305 qubes, including halted ones, on the GTK thread.

A separate read-only check on stock `qubesd` listed the qubes and walked the template ancestry of 14 non-halted AppVM and DispVM candidates. It found the same 12 restart candidates as the updater in 84.4 ms in one sample. That was not a timing of a modified updater. The [diagnostic output](diagnostic-output.txt) records the two steps.

## What a second activation does

The X11 tests used stock packages with the listener started by the profiler. The largest GTK heartbeat gap in the mouse double-click run was 1,305.38 ms. All three inputs reached the restart phase. The timestamps measure the gap between the first handler returning and the second invocation:

| Input | Gap (ms) | Trace |
|---|---:|---|
| Mouse double-click | 0.81 | [Mouse trace](shots/prof_mouse_dc.json) |
| Click, then Return | 2.66 | [Return trace](shots/prof_key_ret.json) |
| Click, then Space | 1.88 | [Space trace](shots/prof_key_spc.json) |

Full-screen dom0 captures, 1280 × 800:

![Update finished page with the enabled Next button and no spinner](shots/02-mid-freeze-no-spinner-n306.png)

Next stays visible and [enabled during the stall](shots/prof_doubleclick_n306.json), with no busy indicator.

![Restart confirmation after a single click, with Back where Next was](shots/04-summary-after-singleclick-n306.png)

A [single click](shots/prof_singleclick_n306.json) brings up the confirmation page. Back moves into the position where Next was.

![Desktop after two clicks, with the updater window hidden](shots/05-after-mouse-doubleclick-n306.png)

After a double-click the confirmation never draws. The profiler hides the window when it intercepts the restart phase. The mouse trace confirms entry to that phase, not an actual qube restart.

## Models used

| Step | Model |
|---|---|
| Source tracing, R4.4 setup, profiling and X11 verification | 1, with seven turns on fallback 2 during the early scaling runs |
| Evidence and screenshot checks, reply and proof README | 3 |
| Plan, reply and proof review | 1 |

Models used: (1) `ai-gateway/gemini/gemini-4-neon`, (2) `ai-gateway/gemini/gemini-4-carbon`, (3) `openai/gpt-6.2-sol`.

Written with AI assistance: AI ran the benchmark, checked the screenshots, and wrote and reviewed this page without human verification.

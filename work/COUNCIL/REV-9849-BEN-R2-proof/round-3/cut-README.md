# Updater Next delay with bulk property fetching on Qubes OS R4.4

The two bulk-fetch PRs made no bulk calls from the updater as submitted. With the benchmark calling the new API from Next and all eight PRs applied, the median wait was 395.6 ms, down from 482.9 ms with the earlier six alone. With the bulk call denied in dom0, the combined stack fell back to individual property calls and took 505.8 or 524.9 ms, depending on the error injected.

This run answers [Ben Grande's follow-up](https://github.com/QubesOS/qubes-issues/issues/9849#issuecomment-7957866812). The [earlier R4.4 run](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/f0734490ba85881709a5b7aa8ce2508b7d96ebf5/proofs/QubesOS__qubes-issues__9849-r44-300-qubes/README.md) measured the first six PRs.

## PRs tested

| Set | Pull request | PR head used |
|---|---|---|
| Earlier six | [QubesOS/qubes-core-admin#1046][ca1046] | `f191e17f304bcb18e9dd80d31a338938b06d11e4` |
| Earlier six | [QubesOS/qubes-core-admin#1047][ca1047] | `6685ba96df75cace62985e5423e9776afae5fb75` |
| Earlier six | [QubesOS/qubes-core-admin#1049][ca1049] | `0056e867ac50e7d2eec6ba81f5a6f47fed104455` |
| Earlier six | [QubesOS/qubes-core-admin#1050][ca1050] | `0c4f844373459615b584fcb4aa87de0a81d5d185` |
| Earlier six | [QubesOS/qubes-core-admin#1051][ca1051] | `2acbbdfb866d2ec8d322100217bc3f74f3ddf635` |
| Earlier six | [QubesOS/qubes-core-admin-client#541][client541] | `94172ed20fee42a4fb9a259cd33b3318a4d65013` |
| Bulk pair | [QubesOS/qubes-core-admin#1052][ca1052] | `c93b0eea715af4ebf35ef2b1cd144c5f70440b44` |
| Bulk pair | [QubesOS/qubes-core-admin-client#561][client561] | `c7df027c6f47a348bda87e67b896adba3c76372b` |

The combined stack resolved two conflicts. It kept the bulk endpoint from [QubesOS/qubes-core-admin#1052][ca1052] and removed the extra `vm.List` sort as in [QubesOS/qubes-core-admin#1051][ca1051]. It moved the power-state cache refill from [QubesOS/qubes-core-admin-client#541][client541] into the shared helper in [QubesOS/qubes-core-admin-client#561][client561].

[ca1046]: https://github.com/QubesOS/qubes-core-admin/pull/1046
[ca1047]: https://github.com/QubesOS/qubes-core-admin/pull/1047
[ca1049]: https://github.com/QubesOS/qubes-core-admin/pull/1049
[ca1050]: https://github.com/QubesOS/qubes-core-admin/pull/1050
[ca1051]: https://github.com/QubesOS/qubes-core-admin/pull/1051
[ca1052]: https://github.com/QubesOS/qubes-core-admin/pull/1052
[client541]: https://github.com/QubesOS/qubes-core-admin-client/pull/541
[client561]: https://github.com/QubesOS/qubes-core-admin-client/pull/561

## What the benchmark measures

The runs used one nested Qubes OS R4.4 boot on an Intel Xeon 6527P host. There were 306 qubes: 15 running and 291 halted. Host and dom0 both had `ksm/run=0`, and QEMU ran with `mem-merge=off`. The [host record](logs/host-env-record.txt), [dom0 package and qube inventory](logs/dom0-env-record.txt), and [setup log](logs/start_rest.log) record the environment. The installer was the weekly `Qubes-devel.202612182300-x86_64.iso`. The test cleared `netvm` on 133 halted qubes so the firewall qube's connected-IP list would fit in QubesDB.

The benchmark supplied the updater with a successful-update screen for one template and timed the live GTK Next handler through the switch to Summary. It started the event listener inside the running loop to work around the `gbulb` startup failure, then let `connection-established` invalidate the startup cache. All runs used that same listener workaround. The benchmark did not perform an update or restart a qube.

[QubesOS/qubes-core-admin-client#561][client561] calls the new bulk API from `qvm-ls`, not the updater. “Unchanged” means the Next handler never called the bulk API. “Wired” means the harness called `domains.prefetch_properties()` before building the restart list.

## Next with the bulk service available

The cold column is one run per row, taken first after restarting `qubesd`. The benchmark ran each group in sequence in nested dom0, not interleaved on bare metal.

| Arm and configuration | Warm median (min to max), ms | Warm runs | Cold, ms | Next calls |
|---|---:|---:|---:|---:|
| A: stock | 1,126.6 (1,090.1 to 1,152.0) | 3 | 1,993.7 | 637 |
| D: earlier six only | 482.9 (478.9 to 510.8) | 3 | 816.0 | 334 |
| E: bulk pair only, updater unchanged | 1,247.6 (1,150.6 to 1,275.5) | 3 | 2,058.0 | 637 |
| E: bulk pair only, wired | 1,197.1 (1,127.9 to 1,317.6) | 5 | 1,324.2 | 332 |
| F: all eight, updater unchanged | 480.5 (479.4 to 481.6) | 2 | 1,020.8 | 334 |
| F: all eight, wired | 395.6 (361.2 to 410.5) | 5 | 756.6 | 29 |

The F trial named [`warm_t1`](logs/results/prof_armF_verbatim_warm_t1.json) is the first run after restarting `qubesd`. Its 1,020.8 ms measurement is in the cold column.

The differences between groups are observations from this run, not isolated effects of the PRs. In particular, the stock and E-unchanged runs made the same calls and their timing ranges overlap.

| Next call breakdown | Bulk fetch | Qube list | Per-qube properties | Power state | Features |
|---|---:|---:|---:|---:|---:|
| A and E unchanged | 0 | 1 | 305 | 303 | 28 |
| D and F unchanged | 0 | 1 | 305 | 0 | 28 |
| E-wired | 1 | 0 | 0 | 303 | 28 |
| F-wired | 1 | 0 | 0 | 0 | 28 |

Without [QubesOS/qubes-core-admin-client#541][client541], the bulk fetch leaves empty power-state caches on existing qube objects after the event listener connects. The updater still makes 303 `CurrentState` calls. In F-wired, the shared refill removes those calls, but `qubesd` still serializes properties for all 306 qubes and the client parses them.

In a separate server profile, the bulk RPC took 578.7 ms with the [bulk pair alone](logs/results/qubesd_armE_wired.jsonl) (533.6 to 623.7, two calls). With the [combined stack](logs/results/qubesd_armF_wired.jsonl) it took 326.4 ms (308.7 to 344.1, two calls). Even 395.6 ms with the wired updater is well above the 100 ms threshold in the follow-up. An intermediate loading indicator would still be useful.

<details><summary>Additional timing runs</summary>

| Variant | Bulk pair only: median (min to max), ms | All eight: median (min to max), ms | Runs per stack |
|---|---:|---:|---:|
| Wired, two templates | 1,215.4 (1,024.9 to 1,406.0) | 404.6 (401.8 to 407.3) | 2 |
| Wired, also requesting prefetch at startup | 1,428.2 (1,263.8 to 1,640.7) | 467.9 (398.7 to 482.2) | 3 |

Startup prefetch did nothing in these runs because argument parsing had already initialized the qube collection.

</details>

## Next when bulk fetching is denied

The [real policy check](logs/real_policy_eval.log) used the R4.4 qrexec policy parser. The rule added by [QubesOS/qubes-core-admin#1052][ca1052] denied the tested non-dom0 request for `admin.vm.GetAllData`.

For timing, the harness injected the relevant errors at the bulk call in dom0. These measurements show client fallback after denial, not transport or updater latency in an interface qube.

| Arm and injected error | Warm median (min to max), ms | Warm runs | Cold, ms | Next call attempts |
|---|---:|---:|---:|---:|
| G-E: bulk pair only, `PermissionDenied` | 1,540.8 (1,308.9 to 1,700.0) | 3 | 2,495.2 | 638 |
| G-F: all eight, `PermissionDenied` | 524.9 (519.0 to 534.3) | 3 | 951.1 | 335 |
| G-F: all eight, `QubesDaemonAccessError` | 505.8 (499.1 to 508.4) | 3 | Not run | 335 |

Each count includes one denied bulk call. The next step fell back to the qube list and individual property calls and still showed 12 restart rows, as did the allowed runs. The `QubesDaemonAccessError` variant ran only with the combined stack.

## Normal-use check

The check ran `qvm-ls` with the default columns against the same 306-qube system. All five configurations produced identical 307-line output across three trials each. The original digests are in the linked JSON logs. The [saved stdout](logs/results/qvmls_armA_stock.txt) uses role names, so its digest differs from the original.

| Configuration | Median (min to max), ms | Call attempts |
|---|---:|---:|
| [Stock](logs/results/qvmls_armA_stock.json) | 722.4 (715.1 to 756.2) | 307 |
| [Bulk pair only, allowed](logs/results/qvmls_armE_allowed.json) | 617.9 (579.2 to 628.6) | 1 |
| [Bulk pair only, denied](logs/results/qvmls_armE_denied.json) | 759.7 (737.0 to 762.7) | 308 |
| [All eight, allowed](logs/results/qvmls_armF_allowed.json) | 452.3 (383.4 to 478.5) | 1 |
| [All eight, denied](logs/results/qvmls_armF_denied.json) | 523.2 (518.8 to 543.9) | 308 |

## Logs

- [Per-run results](logs/results): Next timings, RPC counts, server profiles and `qvm-ls` output.
- [Benchmark transcript](logs/r2_bench.log): run order, trace output and comparison of `qvm-ls` results.
- [Measurement scripts](scripts): the GUI harness, `qvm-ls` check and run sequence.

<details><summary>Models used</summary>

| Step | Model |
|---|---|
| PR inspection, nested R4.4 benchmark, daemon profiling, policy and normal-use checks | Gemini 4 Neon |
| Evidence cross-checks, log scrubbing, reply and proof page | GPT 6.2 Sol |
| Independent plan and prose review | Gemini 4 Neon |

</details>

Written with AI assistance: AI ran the benchmarks, checked the logs, drafted the reply and proof, and reviewed both texts without a manual run.

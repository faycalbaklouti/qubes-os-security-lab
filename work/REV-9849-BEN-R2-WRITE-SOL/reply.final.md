The earlier run used [QubesOS/qubes-core-admin#1046](https://github.com/QubesOS/qubes-core-admin/pull/1046), [#1047](https://github.com/QubesOS/qubes-core-admin/pull/1047), [#1049](https://github.com/QubesOS/qubes-core-admin/pull/1049), [#1050](https://github.com/QubesOS/qubes-core-admin/pull/1050), [#1051](https://github.com/QubesOS/qubes-core-admin/pull/1051), and [QubesOS/qubes-core-admin-client#541](https://github.com/QubesOS/qubes-core-admin-client/pull/541). It didn't include the bulk-fetch pair, [QubesOS/qubes-core-admin#1052](https://github.com/QubesOS/qubes-core-admin/pull/1052) and [QubesOS/qubes-core-admin-client#561](https://github.com/QubesOS/qubes-core-admin-client/pull/561).

[QubesOS/qubes-core-admin-client#561](https://github.com/QubesOS/qubes-core-admin-client/pull/561) uses the bulk API in `qvm-ls`, but Next doesn't call it. In the “wired” runs, the benchmark called it before building the restart list. The combined stack needed two merge conflicts resolved.

| Warm Next delay, nested R4.4, 306 qubes, KSM off | Updater unchanged, ms | Benchmark wired to bulk fetch, ms | Wired, bulk fetch denied in dom0, ms |
|---|---:|---:|---:|
| Stock | 1,126.6 | N/A | N/A |
| Earlier six only | 482.9 | N/A | N/A |
| Bulk pair only | 1,247.6 | 1,197.1 | 1,540.8 |
| Both sets | 479.4 and 481.6 | 395.6 | 524.9 or 505.8 |

The unchanged run with both sets had two warm trials, shown individually. The other values are medians. The benchmark injected `PermissionDenied` in dom0 for the fallback timings, then also tried `QubesDaemonAccessError` with both sets (505.8 ms). A separate policy check denied a non-dom0 request, but I didn't time the updater in an interface qube.

Without the earlier client change, bulk fetch still leaves 303 power-state calls. Even with those gone, Next fetches properties for all 306 qubes. About 396 ms wired or 482 ms unchanged is still well above 100 ms, so a loading indicator would help.

[PR heads, merge details, and benchmark logs](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/e081d8faa87f2fd83de7e02c83e1bd84e83bb1fd/proofs/QubesOS__qubes-issues__9849-r44-1052-561/README.md)

Written with AI assistance (R4.4 #1052/#561 benchmarking by Gemini 4 Neon; reply and proof page by GPT 6.2 Sol; reviewed by Gemini 4 Neon).

# FORUM-TB-FREEZE-20261218-ver: Cross-family verification summary

## Verdict

`VERDICT: changes` — the finder's negative result (0 freezes reproduced on bare-metal Qubes OS 4.3.2) is confirmed by raw-log audit and independently corroborated on bare-metal AMD Zen 5 (`amd1bm`: 0/20 preloaded launches frozen). Five blocking issues and six non-blocking issues require a Claude revision lane before publishing the proof folder or sending the forum reply and capture kit to the reporter (see `VERDICT.md`).

## What was checked

1. **Transcript & model independence:** Audited `/srv/lanes/FORUM-TB-FREEZE-20261218/out.jsonl` (604 assistant turns, 100% `anthropic/claude-opus-5-5`, zero fallback models) and council records (`round-1` through `round-3`, critic `openai/gpt-6.3-astra`; noted `RESPONSES.md` files were only on `aws2`, not `aws`).
2. **Check 1 — Records:** Audited all 31 counted batch JSONL files (116 launches: 77 preloaded, 39 normal), `sanity*.jsonl` (3 runs), `logs/superseded/` (3 runs), `logs/superseded-empty-layout/` (28 runs), `rates.md`, `tbf_table.py`, `SUMMARY.md`, `README.md`, `drafts/forum-reply.md`, `drafts/forum-facts.md`, `notes/NOTES.md`, and `capture-kit-validation/`. Found conflation of `C1-firefox-esr` (4) and `C2-debian-tb` (4) into Tor Browser / Whonix totals, 95% bound, and `sdwdate` 19/34 count; wrong `privleapd` denominator (`2/77` vs `2/53`); `sanity.jsonl` misreported as responsive (`detect-failed`); stale `bootclock` count (`14/15` vs `58/92`); and broken published `scripts/tbf_table.py` (`"deb" in dvm` matching `ws-dvm-debug-*`).
3. **Check 2 — Detection:** Read `scripts/tbf_detect.py` and `tbf_run.py` line-by-line against the reporter's verbatim Whonix forum description (`work/tmp/fetch1.txt`), verified per-launch detector timing across all 116 runs (`detect_attempts == 1`, `ping.answered == true`, `colours >= 104`), and documented every escape mode (sleeping hangs, `vol_cs_delta > 2`, `--cpu-cap 25` sitting below the 30% spin threshold, `repaint` unused in verdict, `no-window`, and post-detector freezes including `N1` finishing before `sdwdate`).
4. **Check 3 — Capture kit:** Audited `capture-kit/tb-freeze-capture.sh` and `tbf_symbolize.py` against all five criteria (a)–(e). Live-tested (c) on a synthetic profile containing sensitive strings, uncovering multiple privacy-filter leaks (case sensitivity, spaces/parens in URLs, single-slash `file:`, `about:` query params, bare `/home/...` paths, page titles, hostnames/IPs) plus missing `EXIT`/`INT`/`TERM` trap and failure-handling gaps. Live-tested (e) as `user` in stock Whonix-Workstation 18 disposables on `amd1bm` with `kernel.yama.ptrace_scope=3` (healthy launch + Marionette synthetic spin), confirming `tb-freeze-capture.sh` exits 0, deletes `profile_0_<pid>.json`, and when symbolized on `aws` via `tbf_symbolize.py` against `dbgsym/tor-browser/Browser/.debug`, resolves `9,238/9,487` samples to `[System Principal]:1:10[3]` under `js::Interpret` (`js/src/vm/Interpreter.cpp:2044`).
5. **Check 4 — AMD hardware (`amd1bm`):** Verified host idle, streamed and signature-checked both Whonix 18 template RPMs and Tor Browser 16.0.4 from `dl/`, verified `DP-1` rejects `1920x1080` (both RB and GTF modelines failed `Configure crtc 0 failed`), and ran 20 preloaded launches through the menu path at `1920x1200` (`KSM=0`, `pause=30s`, `settle=15s`, offline gateway, temporary in-memory `qvm-start-daemon` wrapper with `app._local_name='dom0'` and `XAUTHORITY=/run/lightdm/user/xauthority`). Result: **0/20 frozen** (all 20 `ok`, `cpu_pct <= 0.2%`, `ping.answered=true`, `colours=204`, `privleapd` watchdog killed in 5/20). Verified full cleanup (`qvm-ls`, `xl list`, 0 LVs, 0 policy files, `1024x768` restored, `rpm -V` clean, `SWAP.log` START/END entries). Logs saved in `amd1bm-logs/`.
6. **Check 5 — Side findings:** Checked all three against upstream sources on `aws` (`qubes-core-admin-client v4.3.36` + `HEAD`, `qubes-gui-agent-linux v4.3.21`, `tb-updater 48.5-1` + commit `11f6c91`, and `QubesOS/qubes-issues#11264` + live template packages). All three are substantively confirmed (with the `2/53` and 3-minute watchdog caveats on #3) and correctly framed as tracker notes only.
7. **Check 6 — Reply draft & proof README:** Audited line-by-line, ran `style-check`, verified `qubes-core-admin v4.3.53` `get_feat_preload_max()` for the unproven `preload-dispvm-max 0` workaround, and itemized every overclaiming sentence in `VERDICT.md`.

## Models used

Every step of this verification lane ran on **Gemini 4 Neon** (`ai-gateway/gemini/gemini-4-neon`, reasoning `xhigh`), with zero refusal fallbacks and zero subagents.

| Step | Model |
|---|---|
| Raw log, transcript, council, and count audit (Check 1) | Gemini 4 Neon (`ai-gateway/gemini/gemini-4-neon`, xhigh) |
| Detector code and timing analysis (Check 2) | Gemini 4 Neon (`ai-gateway/gemini/gemini-4-neon`, xhigh) |
| Capture kit code review, synthetic privacy test, and live `amd1bm` + `aws` symbolization rerun (Check 3) | Gemini 4 Neon (`ai-gateway/gemini/gemini-4-neon`, xhigh) |
| `amd1bm` 20-launch bare-metal test and cleanup (Check 4) | Gemini 4 Neon (`ai-gateway/gemini/gemini-4-neon`, xhigh) |
| Upstream source and issue verification of side findings (Check 5) | Gemini 4 Neon (`ai-gateway/gemini/gemini-4-neon`, xhigh) |
| Reply draft and proof README audit (Check 6) | Gemini 4 Neon (`ai-gateway/gemini/gemini-4-neon`, xhigh) |
| Writing `VERDICT.md`, `SUMMARY.md`, and `STATUS` | Gemini 4 Neon (`ai-gateway/gemini/gemini-4-neon`, xhigh) |

## Files in this lane dir (lab host `aws`)

- `VERDICT.md`: full verdict, numbered blocking and non-blocking changes with exact files/lines, and all six check results.
- `SUMMARY.md`: this summary and model table.
- `STATUS`: `done`.
- `amd1bm-logs/`: raw logs from `amd1bm` (`amd1bm-preload-p30-1200.{jsonl,out}`, `screen-batch.log`, `ver-spin-detect.json`, `ver-{healthy,spin}-report{,-symbolized}.txt`).

Finder files (including `dl/` and `dbgsym/`) were not modified. Local scratch on `aws2` was deleted after copying deliverables to `aws`.

Model: ai-gateway/gemini/gemini-4-neon (reasoning: xhigh)
Finder lane verified: FORUM-TB-FREEZE-20261218 (transcript verified 100% anthropic/claude-opus-5-5 across 604 assistant turns; zero fallback models)

VERDICT: changes

Summary judgment:
- The finder's core negative result (0 freezes reproduced across the tested bare-metal Qubes OS 4.3.2 runs) is confirmed by raw-log inspection (all 116 counted runs answered `_NET_WM_PING` and repainted `>= 104` colours) and independently corroborated on bare-metal AMD Zen 5 hardware (`amd1bm`: 0/20 preloaded launches frozen).
- However, the records, capture kit (`tb-freeze-capture.sh`), published table script (`tbf_table.py`), proof README, `SUMMARY.md`, and forum reply draft contain concrete blocking defects (miscounted Tor Browser vs Firefox ESR / Debian denominators, privacy-filter leaks and missing raw-profile cleanup trap in the user-facing capture kit, wrong `privleapd` denominator, broken sanitized `tbf_table.py`, and inaccurate launch-path/detector/sanity statements) that must be fixed by a Claude lane before publishing the proof folder or giving the reply and capture kit to the reporter.

---

## Required changes

### Blocking

1. **Conflation of Firefox ESR (`C1-firefox-esr`, 4 launches) and Debian 13 (`C2-debian-tb`, 4 launches) into Tor Browser / Whonix totals, 95% bound, and `sdwdate` backward-step counts**
   - Files and lines:
     - `SUMMARY.md`: line 5 (`116 launches of Tor Browser 16.0.4 ... (77 from preloaded disposables, 39 from normal ones) ... 3.9 % ... 3/77`), line 77 (`in 19 of 34 launches`).
     - `proof-for-publish/whonix__tor-browser__preloaded-disposable-freeze/README.md`: line 3 (`116 launches`), line 39 (`in 19 of 34 preloaded launches`), line 47 (`77 launches from preloaded disposables and 39 from normal ones`).
     - `drafts/forum-reply.md`: line 3 (`It ran your Tor Browser 16.0.4 on the November 2026 Whonix 18 templates ... The Whonix-Gateway had working Tor, so sdwdate ran as on a real system. I used the app menu's launch method 77 times in preloaded disposables and 39 times in normal ones ... fewer than about 4 % of preloaded launches (95 % bound)`), line 5 (`In 19 of 34 preloaded launches, sdwdate set the clock back by 15 to 172 seconds shortly after the browser started, and Tor Browser kept running.`).
     - `drafts/forum-facts.md`: lines 6, 7, 11.
   - What is wrong:
     - Raw JSONL logs show 116 total browser launches (77 preloaded, 39 normal), of which only **112** ran Tor Browser 16.0.4 (**73** preloaded + **39** normal). Four preloaded launches (`C1-firefox-esr`) ran Firefox ESR 153 (`window.class = "Navigator firefox-esr"`, `--app qubes.StartApp+firefox-esr`).
     - Of the 73 preloaded Tor Browser launches, 4 (`C2-debian-tb`) ran in plain Debian 13 (`debian-dvm`, no Whonix, no Tor), leaving **69** preloaded Tor Browser launches in Whonix 18 (61 with stock letterboxing and software rendering, 8 with `C3`/`C4` overrides).
     - Only **34** of 77 preloaded launches (**30** Tor Browser + **4** Firefox ESR) — and **0** of 39 normal launches — had working Tor. In `N1-net-preload-p60-1200` (4 of those 30), `WAIT_SDWDATE` was `0`, so 3 of 4 runs finished before `sdwdate` stepped (`sdwdate: []`).
     - Of the 19 preloaded launches with a backward `sdwdate` step after browser start, **2 were Firefox ESR (`C1-firefox-esr`), not Tor Browser**. For Tor Browser specifically, it is **17 of 30** preloaded Whonix launches (15.4–171.6 s back, 1.1–49.0 s after start; 1.1–6.4 s without `E3-cap25-net`). `drafts/forum-reply.md` line 5 attributes all 19 to Tor Browser.
     - The rule-of-three 95% bound `3/77 = 3.90%` (exact Clopper-Pearson `1 - 0.05^(1/77) = 3.82%`) includes Firefox ESR and Debian 13. On preloaded Tor Browser launches (`n=73`), rule-of-three is `4.11%` (exact `4.02%`); on preloaded Whonix 18 Tor Browser launches (`n=69`), `4.35%` (exact `4.25%`); on preloaded Whonix 18 Tor Browser launches with working Tor (`n=30`), `10.0%` (exact `9.50%`).
   - What it must say / do:
     - Separate the browser and template counts wherever totals appear (116 total launches: 73 preloaded Tor Browser [69 in Whonix 18, 4 in Debian 13], 4 preloaded Firefox ESR 153, and 39 normal Whonix 18 Tor Browser).
     - Compute the 95% upper bound on the actual preloaded Tor Browser count (or Whonix 18 preloaded Tor Browser count, `n=69` -> ~4.3%, or `n=73` -> ~4.1%) rather than `n=77`.
     - State in `drafts/forum-reply.md` line 3 that working Tor / `sdwdate` ran in the Tor-enabled preloaded batches (30 Tor Browser + 4 Firefox ESR), not all 116 launches.
     - Change `drafts/forum-reply.md` line 5 to **17 of 30** preloaded Tor Browser launches (and distinguish 17/30 Tor Browser vs 2/4 Firefox ESR in `SUMMARY.md`, `README.md`, and `forum-facts.md`).

2. **Capture-kit privacy filter leaks sensitive data and lacks cleanup/failure handling**
   - Files and lines:
     - `proof-for-publish/whonix__tor-browser__preloaded-disposable-freeze/capture-kit/tb-freeze-capture.sh`: lines 18–22, 24–29, 32, 38–42, 64–65.
     - `proof-for-publish/whonix__tor-browser__preloaded-disposable-freeze/README.md`: line 62 (`Page, file and extension URLs in frame names become <url>, and only the browser's own chrome:// and resource:// paths stay. So no page URLs or page content leave the qube.`).
     - `drafts/forum-reply.md`: line 13 (`The raw profile can contain the URLs of your open tabs, so the script deletes it and keeps only a short text report, ~/tb-freeze-report.txt.`).
     - `drafts/forum-facts.md`: line 19.
   - What is wrong (verified by running the script's exact Python filter on a synthetic Gecko profile containing sensitive strings):
     - Line 32 regex (`\b(?!(?:chrome|resource)://)[a-z][a-z0-9+.-]*://[^\s)]*|\b(?:data|blob|javascript):[^\s)]*`) is **case-sensitive** (leaks `HTTPS://UPPERCASE.ONION/secret-path`, `HTTP://UPPERCASE.EXAMPLE.COM/secret`, `FILE:///home/alice/secret-docs/plan.html`, `DATA:text/plain,UPPERCASE_SECRET` verbatim).
     - `[^\s)]*` stops at whitespace and `)`, leaking tails of `file:///home/alice/My Secret Folder/tax-2026.pdf` -> `<url> Secret Folder/tax-2026.pdf`, `data:text/html,<h1>Secret Token XYZ</h1>` -> `<url> Token XYZ</h1>`, and `https://en.wikipedia.org/wiki/Secret_(disambiguation)/leaked_tail` -> `<url>)/leaked_tail`.
     - Single-slash `file:/home/alice/single-slash-secret.html`, `about:reader?url=https%3A%2F%2Fsecret.onion%2Fprivate-article`, `about:neterror?e=dnsNotFound&u=https%3A//secret.onion/foo`, and `foo_https://secret.onion/underscored` (`\b` fails after `_`) all leak verbatim.
     - Bare filesystem/user paths (`/home/alice/private-repo/script.js:99:1`), page titles (`DocumentLoad - My Private Medical Records - Secret Clinic`), and hostnames/IPs (`connect_to my-laptop-hostname.local 192.168.1.42`) pass through untouched.
     - Lines 24–29 and 64–65 have **no `trap` on `EXIT`/`INT`/`TERM`**: if the user interrupts the script or `python3` fails, the raw `profile_0_$pid.json` (containing open tab URLs) remains on disk in `~/.tb/tor-browser/Browser/Downloads/`.
     - Lines 26–29 (`[ -s "$dir/profile_0_$pid.json" ] && sleep 2 && break`) can exit the wait loop while a large profile is still flushing (truncated JSON) or after 60 s with no file created; because `set -e` is not enabled and `python3`'s exit status is ignored, the script still prints `written: /home/user/tb-freeze-report.txt` and exits 0 without stack data.
     - Lines 18–22 (`for t in /proc/$pid/task/*; do s=$(cat "$t/stat"); ... echo "... $1 ${12} ${13} ..."`) run under `set -u`: if any short-lived browser thread exits between glob expansion and `cat "$t/stat"`, `set --` leaves positional parameters unset and `${12}`/`${13}` abort the subshell with an unbound-variable error.
   - What it must do / say:
     - Replace the denylist regex in `tb-freeze-capture.sh` with a strict allow-list for non-hex frame strings (keep only known internal prefixes such as `chrome://` and `resource://` with query/fragment stripped, `[System Principal]`, `self-hosted`, and static Gecko C++/label identifiers matching a safe character/pattern allow-list; replace any other non-`0x` frame string — including URLs of any case, `about:` queries, bare paths, page titles, and hostnames — with `<redacted>`). Update `README.md` line 62 so it accurately states what the filter keeps and removes.
     - Add `trap 'rm -f "$dir/profile_0_$pid.json"' EXIT INT TERM` before signaling Tor Browser.
     - Wait until `profile_0_$pid.json` is non-empty and its size stops changing (or parses as valid JSON) before parsing; check that `python3` succeeds and exit non-zero with an error message (without printing `written: $out`) if capture or parsing fails.
     - Guard lines 18–22 so a thread disappearing mid-loop is skipped cleanly (`[ -r "$t/stat" ] && s=$(cat "$t/stat" 2>/dev/null) || continue`, checking `$# -ge 13`).

3. **Wrong `privleapd` watchdog kill denominator (`2 of 77` vs `2 of 53`)**
   - Files and lines:
     - `SUMMARY.md`: line 76 (`2 of 77 preloaded launches`), line 105 (`2 of 77 preloaded launches`).
     - `proof-for-publish/whonix__tor-browser__preloaded-disposable-freeze/README.md`: line 49 (`2 of 77 preloaded launches`).
     - `notes/NOTES.md`: line 86 (`2 of 73 preloaded launches`).
   - What is wrong:
     - The first 20 preloaded launches (`A-preload-p60` 9, `A2-mislabeled-actually-1024x768` 1, `A3-preload-p60-1200` 10) ran an earlier `tbf_detect.py` without `clock_context()`, so `journalctl -u privleapd` was never queried on them (no `clock` object in those 20 JSONL records).
     - Another 4 preloaded launches (`C2-debian-tb`) ran plain Debian 13, which does not have `privleapd`.
     - The actual denominator of Whonix preloaded launches checked for `privleapd` watchdog kills is **53** (`2 of 53`, 3.8%, not `2 of 77`, 2.6%).
   - What it must say:
     - Report `2 of 53` Whonix preloaded launches where `privleapd` was checked (and note that 20 earlier preloaded launches predated `clock_context` and 4 ran plain Debian).

4. **Published `scripts/tbf_table.py` misclassifies sanitized `ws-dvm-debug-*` logs as `Network = none`**
   - Files and lines:
     - `proof-for-publish/whonix__tor-browser__preloaded-disposable-freeze/scripts/tbf_table.py`: line 70 (`net = "none" if "deb" in dvm else ("Tor" if dvm in TOR_DVMS else "gateway without Tor")`).
   - What is wrong:
     - `sanitize.py` renamed `e2e-tbf-dbg-dvm*` to `ws-dvm-debug-tor`, `ws-dvm-debug-tor-2`, and `ws-dvm-debug-nolayout`. Because `"deb"` is a substring of `"debug"`, running `python3 scripts/tbf_table.py logs` on the published `logs/` outputs `Network = none` for 8 batches (`L1dbg-net-p720`, `E3-cap25-net`, `M9b-onecall-0.0..5.0`, `L2dbg-net-p4500`), disagreeing with `rates.md` and `SUMMARY.md`.
   - What it must do:
     - Change `"deb" in dvm` to `"debian" in dvm` (or `dvm == "debian-dvm"`) and verify `python3 scripts/tbf_table.py logs` reproduces `rates.md` exactly.

5. **Inaccurate launch-path description for the 39 normal launches, inaccurate detector predicate and `N1` timing claims, and false claim that `sanity.jsonl` was responsive**
   - Files and lines:
     - `SUMMARY.md`: line 29 (`Launch path as the menu: qvm-run --service --dispvm=<dvm> -- qubes.StartApp+janondisttorbrowser`), line 33 (`(after sdwdate's first step in Tor batches). Frozen means both: the browser's main thread runnable at 30 % CPU or more with no voluntary context switch over 5 s`), line 72 (`Not counted: 3 setup-check launches ... All of these were responsive too.`).
     - `proof-for-publish/whonix__tor-browser__preloaded-disposable-freeze/README.md`: lines 20–24 (`Each launch used the app menu's path`), lines 28–31 (`stays runnable at 30 % CPU or more, with no voluntary context switch`).
     - `drafts/forum-reply.md`: line 3 (`I used the app menu's launch method 77 times in preloaded disposables and 39 times in normal ones.`).
     - `drafts/forum-facts.md`: lines 6, 8.
   - What is wrong:
     - All 39 normal launches (`E2back-*`, `E1guid-*`, `E2fwd-*`) used `tbf_run.py --hold`, which booted the disposable with `qvm-run --no-gui --dispvm=<dvm> -- sleep 86400`, waited for qrexec readiness (~7 s), and then invoked `qvm-run --service --no-autostart <disp> -- qubes.StartApp+janondisttorbrowser` — not a direct `--dispvm=` app-menu launch. (`C1-firefox-esr` invoked `qubes.StartApp+firefox-esr`; `C2-debian-tb` invoked `qubes.StartApp+tbf-torbrowser`.)
     - `tbf_detect.py` line 403 actually computes `spin = mt["cpu_pct"] >= 30 and mt["vol_cs_delta"] <= 2`: it does **not** check whether `state_samples` is `R` (runnable), and it allows up to **2** voluntary context switches, not 0. Furthermore, in `E3-cap25-net` (`--cpu-cap 25`), a 25% CPU cap prevents `cpu_pct >= 30` from ever triggering `"frozen"` (a spinning browser there would be labeled `"no-ping-no-spin"` and dropped from `valid` by `tbf_table.py` line 71; all 6 `E3-cap25-net` launches did answer `_NET_WM_PING` and repaint, so none actually froze).
     - `N1-net-preload-p60-1200` (4 runs) ran with `WAIT_SDWDATE=0`, so `tbf_detect.py` did **not** wait for `sdwdate`'s first step in that Tor batch; 3 of 4 runs finished with `"sdwdate": []`.
     - `logs/sanity.jsonl` (1 of the 3 setup-check launches, `sanity-normal`) has `"verdict": "detect-failed", "detect_rc": 1` at `t_detect_done_s: 0.8`; it was **not** confirmed responsive (only the 2 runs in `sanity-preload.jsonl` were `"ok"`).
   - What it must say:
     - Distinguish the direct `--dispvm=` launch path used for preloaded launches from the `--hold` launch path used for the 39 normal comparison launches (and note the different desktop IDs in `C1`/`C2`).
     - Describe `tbf_detect.py` accurately (`cpu_pct >= 30` and `vol_cs_delta <= 2`, state `R` recorded but not gated; `E3-cap25-net` relied on `_NET_WM_PING` and repaint because its 25% CPU cap sits below 30%; `N1` did not wait for `sdwdate`).
     - In `SUMMARY.md` line 72, state that 2 of the 3 setup-check launches were responsive and 1 (`sanity.jsonl`) failed detection (`detect-failed`).

### Non-blocking

6. **Stale `bootclockrandomization` count in `SUMMARY.md`**
   - File and line: `SUMMARY.md` line 106 (`bootclockrandomization moved the clock forward in 14 of 15 runs where I read it.`).
   - What is wrong: Across the 116 counted runs, `bootclock_delta_s` is present in **92** runs: **58** forward (positive) and **34** backward (negative) (plus 31 superseded runs: 19 forward, 12 backward; and on `amd1bm`: 8/20 forward, 12/20 backward).
   - What it must say: Update to `58 of 92` counted runs where `bootclock_delta_s` was recorded (or drop the stale early-subset figure).

7. **Council `RESPONSES.md` files missing from lab host `aws`, and `SUMMARY.md` model/council wording omissions**
   - File and lines: `SUMMARY.md` line 141 (`Records: COUNCIL/FORUM-TB-FREEZE-20261218-forum-reply/round-{1,2,3}/ on the lab host, with RESPONSES.md in each round`), line 145 (`2379 transcript lines ... GPT 6.3 Astra critiqued the plan (council round 1) and the text (round 2)`).
   - What is wrong: `RESPONSES.md` exists on `aws2` (`/srv/lanes/council/FORUM-TB-FREEZE-20261218-forum-reply/round-{1,2,3}/RESPONSES.md`) but was not synced to `aws:/srv/qubes-lab/runs/completion-20261212/COUNCIL/...`. Line 145 omits council round 3 (where GPT 6.3 Astra applied 8 cuts producing `round-3/cut-forum-reply.md`, which is byte-identical to `drafts/forum-reply.md`) and uses a pre-final transcript line count (`2379`; final `out.jsonl` has 604 assistant turns / 1,812 assistant message events / 2,569 lines mentioning `claude-opus-5-5`, 100% `anthropic/claude-opus-5-5`).
   - What it must do / say: Sync `round-{1,2,3}/RESPONSES.md` to `aws`, mention round 3 and the council cut pass in `SUMMARY.md` line 145 and its Models table, and use final assistant-turn counts.

8. **"What was ruled out" wording left in `SUMMARY.md`**
   - File and line: `SUMMARY.md` line 14 (`A forum reply draft that says what was ruled out and asks the reporter for the capture.`).
   - What is wrong: Council round 1 explicitly rejected "ruled out" because negative runs cannot exclude an intermittent bug; `drafts/forum-reply.md` already avoids it, but `SUMMARY.md` line 14 still says "what was ruled out".
   - What it must say: Change "what was ruled out" to "what was tested without reproducing".

9. **3-minute systemd watchdog check scope over-generalized in `SUMMARY.md`**
   - File and line: `SUMMARY.md` line 105 (`journald, udevd and networkd have 3 min watchdogs; none of them was seen killed.`).
   - What is wrong: `tbf_detect.py` line 81 only queries `journalctl -u privleapd`, so `systemd-journald`, `systemd-udevd`, and `systemd-networkd` were **not** checked in the 12–14 min (`L1dbg`) or 75 min (`L2dbg`) batches — only in the single 200 s `wdcheck.sh` run (`logs/watchdog-after-pause-200s.txt`).
   - What it must say: Specify that those 3-minute watchdogs were checked only in the single 200 s pause test (`wdcheck.sh`), not in the 12–14 min or 75 min batches.

10. **Capture-kit diagnostics and ergonomics improvements**
    - Files and lines:
      - `proof-for-publish/whonix__tor-browser__preloaded-disposable-freeze/capture-kit/tb-freeze-capture.sh`: lines 8, 16–22.
      - `proof-for-publish/whonix__tor-browser__preloaded-disposable-freeze/README.md`: line 70.
      - `drafts/forum-reply.md`: lines 7, 15.
      - `proof-for-publish/whonix__tor-browser__preloaded-disposable-freeze/capture-kit/tbf_symbolize.py`: line 90.
    - What is wrong / could be better:
      - `tb-freeze-capture.sh` lines 16–22 record only one cumulative snapshot before `sleep 10` (no delta over the 10 s capture window), and line 22 (`sort -k3 -n -r`) sorts busiest threads by `utime` only (ignoring `stime`, which matters for a kernel-time syscall loop). Either record before+after snapshots and sort by `utime+stime`, or note in `README.md` line 70 and `forum-reply.md` line 15 that the printed CPU times are cumulative since launch.
      - `tb-freeze-capture.sh` line 8 (`pgrep -u "$(id -u)" -f 'firefox.real --allow-remote'`) works on stock Tor Browser 16.0.4, but also verifying `/proc/$pid/comm` is `firefox.real` prevents signaling a stray wrapper process with `SIGUSR1` (whose default action is Terminate).
      - `drafts/forum-reply.md` line 7 asks the user to put `tb-freeze-capture.sh` in `whonix-workstation-18-dvm` without reminding them they can remove it afterwards.
      - `tbf_symbolize.py` line 90 (`int(off, 16)`) should guard against `ValueError` if a non-hex string containing `+0x` ever appears.

11. **Stale counts in `notes/NOTES.md` and path mismatch in setup scripts**
    - Files and lines:
      - `notes/NOTES.md`: line 58 (`E2back ... 17/17 ok` — actual is 18/18 across 6 batches of 3), line 86 (`privleapd in 2 of 73 preloaded launches` — should be `2 of 53` checked Whonix preloads).
      - `proof-for-publish/whonix__tor-browser__preloaded-disposable-freeze/scripts/setup/spin-validate.sh` line 9 and `kit-test.sh` line 7 reference `scripts/tb-freeze-capture.sh`, whereas in the proof folder it lives at `capture-kit/tb-freeze-capture.sh`.
    - What it must say / do: Fix the two stale counts in `notes/NOTES.md` and update the path in the two setup scripts to `capture-kit/tb-freeze-capture.sh`.

---

## Detailed Check Results

### Check 1: Records
- **Launch counts per batch (`rates.md` vs raw `logs/*.jsonl`):** Every batch's launch count (31 batches: 116 total = 77 preloaded + 39 normal, 0 frozen) matches the raw `.jsonl` line counts and verdicts (`ok`: 116, `frozen`: 0). `rates.md` matches the table in `SUMMARY.md` (aside from a trailing blank line). However, running the published `scripts/tbf_table.py logs` produces `Network = none` on 8 batches because `"deb" in dvm` matches `ws-dvm-debug-*` (Blocking #4).
- **Browser/template composition:** Across the 77 preloaded launches, 4 (`C1-firefox-esr`) ran Firefox ESR 153 (`Navigator firefox-esr`) and 4 (`C2-debian-tb`) ran Tor Browser in Debian 13 (`debian-dvm`). Across the 116 total, 112 ran Tor Browser 16.0.4 (73 preloaded, 39 normal), 69 preloaded ran Tor Browser in Whonix 18, and 61 ran stock-config Tor Browser in Whonix 18 (Blocking #1).
- **Superseded / uncounted logs:** `sanity-preload.jsonl` (2 `ok`), `sanity.jsonl` (1 **`detect-failed`**, contradicting `SUMMARY.md` line 72's "All of these were responsive too" — Blocking #5), `logs/superseded/E2back-1-step-at-start.jsonl` (3 `ok`; `E2back-2.jsonl` is 0 bytes), `logs/superseded-empty-layout/*.jsonl` (28 `ok`: M1 6, M3 4, M4 3+3+3+1, M7 4, M8 4).
- **`sdwdate` backward-step counts and ranges:** Across all 34 Tor preloaded launches, 19 had a backward `sdwdate` step after browser start (15.4–171.6 s back, 1.1–49.0 s after start; 1.1–6.4 s without `E3-cap25-net`). Excluding `C1-firefox-esr` (2 of 4 stepped back), Tor Browser alone had **17 of 30** backward steps (same delta/timing ranges: 15.4–171.6 s back, 1.1–49.0 s after start; 1.1–6.4 s without `E3-cap25-net`). `N1-net-preload-p60-1200` (4 of the 30) ran with `WAIT_SDWDATE=0` and recorded 0 steps in 3/4 runs and 1 forward step (+46.4 s) in 1/4 runs. Manual steps (`E2back-*` 18 runs at 1.2–12.4 s after launch, `E2fwd-*` 6 runs at 0.3–5.3 s after launch): 24 normal launches, all `ok`.
- **95% upper bound:** Rule of three `3/77 = 3.90%` (exact Clopper-Pearson `3.82%`); for Tor Browser preloaded `n=73` -> `4.11%` (exact `4.02%`); for Whonix 18 Tor Browser preloaded `n=69` -> `4.35%` (exact `4.25%`); for Whonix 18 Tor Browser with Tor `n=30` -> `10.0%` (exact `9.50%`).
- **Synthetic-spin & healthy sample counts:** Verified exact match against `capture-kit-validation/`:
  - `synthetic-spin-detect.json`: `state_samples="RRRRRRRRRRRRRRRRRRRRR"` (21/21), `cpu_pct=97.3`, `vol_cs_delta=0`, `syscr_delta=0`, `syscw_delta=0`, `ping.answered=false`, `repaint.new_area_distinct_colours=1`, `verdict="frozen"`.
  - `synthetic-spin-report.txt` / `-symbolized.txt`: `9,455` main-thread samples, top stack `8,531` at `[System Principal]:1:10[19]` under `js::Interpret`.
  - `healthy-report.txt` / `-symbolized.txt`: `8,790` main-thread samples, top stack `8,650` in `PollWrapper` (`widget/gtk/nsAppShell.cpp:89`) under `nsAppShell::ProcessNextNativeEvent`.
  - `gdb-healthy-main-thread.txt`: `#4 PollWrapper (widget/gtk/nsAppShell.cpp:89)`, `#8 nsAppShell::ProcessNextNativeEvent`.
- **`privleapd` watchdog counts:** 2 kills observed (`M2-net-nomm` run 2, `N1-net-preload-p60-1200` run 1), out of **53** Whonix preloaded launches that actually ran `clock_context()` (20 in `A`/`A2`/`A3` lacked `clock_context()`; 4 in `C2-debian-tb` were Debian without `privleapd`), plus 0 in `logs/watchdog-after-pause-200s.txt` (Blocking #3).
- **`bootclock_delta_s`:** Recorded in 92 counted runs (58 positive, 34 negative), contradicting `SUMMARY.md` line 106 ("14 of 15") (Non-blocking #6).
- **Minimum repaint colours:** Verified `min=104`, `max=204`, `0` missing across all 116 counted runs.

### Check 2: Detection (`tbf_detect.py`)
- **Would it catch the exact reported freeze?** For the reporter's specific trace (main thread spinning in state `R` at ~60% CPU from startup, ~0 syscalls/no event processing, window mapped and ignoring input/resize), **yes** on uncapped runs — provided the freeze is already active when `tbf_detect.py` samples (`cpu_pct >= 30`, `vol_cs_delta <= 2`, `_NET_WM_PING` unanswered within 5 s -> `"verdict": "frozen"`). Confirmed on both the finder's and our live synthetic-spin runs.
- **How a real freeze can escape `tbf_detect.py`:**
  1. **Sleeping/blocking hang or deadlock:** `cpu_pct < 30%` sets `spin = False`, producing `"no-ping-no-spin"` instead of `"frozen"` (and `tbf_table.py` drops `"no-ping-no-spin"` from `valid`).
  2. **Spin under a `< 30%` CPU cap (`E3-cap25-net`):** Under `--cpu-cap 25`, a 100%-spinning thread cannot reach `cpu_pct >= 30`, so `E3-cap25-net` could never produce `"frozen"` (it would produce `"no-ping-no-spin"`). All 6 `E3-cap25-net` runs did answer `_NET_WM_PING` (`rtt_ms` 0–130) and repainted `>= 104` colours, so no freeze was hidden in those 6 runs.
  3. **Tight loop with `> 2` voluntary context switches in 5 s** (e.g., `sched_yield`/short-timeout `poll`/lock livelock): sets `spin = False` -> `"no-ping-no-spin"`.
  4. **Window drawn and GTK loop answering `_NET_WM_PING`, while input or repaint is wedged:** `tbf_detect.py` sends no keyboard/mouse input and **never uses `repaint.new_area_distinct_colours` in the verdict** (lines 402–409); any launch answering `_NET_WM_PING` is labeled `"ok"` even if `new_area_distinct_colours == 1` or `repaint` errors. (In all 116 counted runs, `new_area_distinct_colours >= 104` with 0 repaint errors.)
  5. **Freeze before window mapping:** Exits `"no-window"` after `WAIT_WINDOW` without classifying as `"frozen"` even if the main thread is spinning. (0 `"no-window"` occurred in the 116 counted runs.)
  6. **Freeze starting after the detector finishes:** In `N1-net-preload-p60-1200`, `tbf_detect.py` ran with `WAIT_SDWDATE=0` and finished before `sdwdate` stepped in 3 of 4 runs. Across the `SETTLE=10` batches (`C1`–`C4`, `L1dbg`, `L2dbg`, `M2`, `M7b`, `M9b`), sampling started only `12.0–17.2 s` after `tb_start_uptime_s` (except `C1` run 2 at `26.2 s`) and the disposable was killed immediately afterwards; any freeze triggered later during startup, Tor bootstrap, or user interaction would miss the window.
- **Per-launch detector execution timing verified from logs:**
  - All 116 counted launches ran `tbf_detect.py` once (`detect_attempts == 1` on 116/116) with `sample_s = 5.01–5.18 s`, `browser_pids` length 1, `ping.answered = true` (`rtt_ms` 0–130), `cpu_pct <= 15.0%`, `vol_cs_delta >= 8`, and `repaint.new_area_distinct_colours = 104–204`.
  - `A`/`A2`/`A3` (20 runs): `SETTLE=20`, `waited_s = 3.0–4.0 s`, `t_detect_done_s = 34.3–35.7 s` (no `clock_context` / `tb_start_uptime_s`).
  - `N1` (4 runs): `SETTLE=20`, `WAIT_SDWDATE=0`, `uptime_s - tb_start_uptime_s = 21.8–22.2 s` (before `sdwdate` in 3/4 runs).
  - `L1dbg`, `L2dbg`, `M2`, `C1`–`C4` (24 Tor runs): `WAIT_SDWDATE=150`, `SETTLE=10`, `uptime_s - tb_start_uptime_s = 12.1–26.2 s` (all 24 waited until `sdwdate` stepped, then settled 10 s).
  - `E3-cap25-net` (6 runs): `WAIT_SDWDATE=150`, `SETTLE=10`, `waited_s = 44.5–73.8 s`, `uptime_s - tb_start_uptime_s = 31.7–59.6 s` (all 6 after `sdwdate`).
  - `M7b`, `M9b` (19 runs): `SETTLE=10`, `uptime_s - tb_start_uptime_s = 12.0–12.4 s`.
  - `E1guid`, `E2back`, `E2fwd` (39 normal runs): `SETTLE=20`, `uptime_s - tb_start_uptime_s = 22.3–30.6 s`.

### Check 3: Capture Kit (`tb-freeze-capture.sh` and `tbf_symbolize.py`)
- **(a) No ptrace and no security-setting changes:** **Pass.** Uses only `/proc/<pid>/*` readable by the same UID (`user`), `pgrep -u`, and `kill -USR1`/`kill -USR2` to Tor Browser's built-in Gecko Profiler. Verified live on `amd1bm` with stock Whonix `kernel.yama.ptrace_scope=3` unchanged.
- **(b) Collects only what README says:** **Mostly pass, with caveats.** Collects Tor Browser `tbb_version.json` `"version"`, `application.ini` `Version`/`BuildID`, `uname -r`, `/proc/uptime`, PID, main thread `State` and cumulative context-switch counts, top 5 threads by `utime` (`tid state utime stime comm`), top 5 GeckoMain stacks (up to 45 frames), and an allow-listed subset of library names and breakpad IDs (`libxul`, `firefox`, `libnspr`, `libmozgtk`, `libglib`, `libgtk`, `libgdk`, `libX11`, `libxcb`, `libc.so`). Caveat: README line 62 overstates what the non-address frame filter removes (see (c)).
- **(c) Privacy filter tested on sensitive sample:** **Fail (Blocking #2).** Running the script's exact Python snippet on a synthetic profile leaked uppercase URLs (`HTTPS://...`, `HTTP://...`, `FILE://...`, `DATA:...`), spaces inside `file://` and `data:` URIs, tails after `)` in URLs, single-slash `file:/...`, `about:reader?url=...` and `about:neterror?...`, `_`-prefixed URLs, bare `/home/alice/...` paths, page titles, and hostnames/IPs.
- **(d) Cannot damage user's qubes or leave anything behind:** **Partial fail (Blocking #2, Non-blocking #10).** It does not modify persistent system configs, and inside a disposable everything is discarded at shutdown, *except*: (1) without a `trap ... EXIT INT TERM`, an interrupted or failing run leaves the raw `profile_0_$pid.json` (with open tab URLs) in `Downloads`; (2) placing `tb-freeze-capture.sh` into `/home/user` of `whonix-workstation-18-dvm` leaves the script in the disposable template unless the user later removes it; (3) the `/proc/$pid/task/*` loop can fail under `set -u` if a thread exits mid-loop; (4) `pgrep -f` should verify `/proc/$pid/comm == firefox.real` before sending `SIGUSR1`.
- **(e) Live execution as `user` in Whonix-Workstation 18 disposable with Tor Browser 16.0.4 (rerun on `amd1bm`):** **Pass.**
  - Tested on `amd1bm` in two fresh stock `e2e-tbfver-dvm` disposables (stock `whonix-workstation-18 4.3.0-202611111934` clone + Tor Browser 16.0.4 GPG-verified + `kernel.yama.ptrace_scope=3`).
  - Verified live: only the parent `firefox.real` process carries `--allow-remote` (all 10 child processes carry `-contentproc`), `~/.tb/tor-browser/Browser/Downloads` exists by default, and all 137 entries in `profile["libs"]` have `offset == 0` (so `a - lo` in `tb-freeze-capture.sh` is accurate).
  - Healthy menu launch (`disp6537`): `tb-freeze-capture.sh` exited 0 as `user`, deleted `profile_0_2098.json` (`Downloads` empty), captured `9,389` samples (`9,386` idle in `PollWrapper` `widget/gtk/nsAppShell.cpp:89` when symbolized on `aws` via `tbf_symbolize.py`).
  - Synthetic spin (`disp5488`, `tbf_spin.py` executing `while (true) {}` in chrome context via Marionette): `tbf_detect.py` returned `verdict="frozen"`, `state_samples="RRRRRRRRRRRRRRRRRRRRR"`, `cpu_pct=99.3%`, `vol_cs_delta=0`, `ping.answered=false`, `repaint.new_area_distinct_colours=1`; `tb-freeze-capture.sh` exited 0 as `user`, deleted `profile_0_2268.json`, and captured `9,487` main-thread samples with **`9,238` samples at `[System Principal]:1:10[3]`** under `js::Interpret` (`firefox-a2bc39eae8c5/js/src/vm/Interpreter.cpp:2044`) -> `xpc::EvalInSandbox` when symbolized on `aws` with `capture-kit/tbf_symbolize.py` and `dbgsym/tor-browser/Browser/.debug`.
  - Saved logs on `aws`: `/srv/qubes-lab/runs/completion-20261212/FORUM-TB-FREEZE-20261218-ver/amd1bm-logs/ver-{healthy,spin}-report{,-symbolized}.txt` and `ver-spin-detect.json`.

---

## Check 4: AMD Hardware Run (`amd1bm`)

- **Rate:** **0 of 20 preloaded launches frozen** (20/20 `"verdict": "ok"`).
- **Conditions:**
  - Host: `amd1bm` — bare-metal OVH RISE-S, AMD Ryzen 7 9700X (Zen 5, 8 cores, `smt=off`), 64 GB RAM, `boot_id = 84cbc385-8dba-4510-a1cb-f7243acf8a93`, `KSM = 0` (`/sys/kernel/mm/ksm/run`).
  - dom0 software: Qubes OS 4.3.2, `xen-hypervisor-4.19.6-9.fc41`, dom0 kernel `6.18.66-2.qubes.fc41`, `qubes-core-dom0-4.3.53-1`, `qubes-core-admin-client-4.3.36-1`, `qubes-gui-daemon-4.3.21-1`, `qubes-core-admin-addon-whonix-4.3.7-1`.
  - Guest software: `whonix-gateway-18 4.3.0-202611100908` and `whonix-workstation-18 4.3.0-202611111934` installed from `dl/` with RPM GPG signatures verified (`digests signatures OK` against `RPM-GPG-KEY-qubes-4.3-templates-community`); Tor Browser 16.0.4 (Firefox 153.9.0, BuildID `20261207140000`, GPG `Good signature` against `EF6E 286D DA85 EA2A 4BA7 DE68 4E2C 6E87 9329 8290` from `/usr/share/torbrowser-updater-keys.d/tbb-team.asc`) extracted in clone `e2e-tbfver-ws`; guest VM kernel `6.18.66-2.fc41` (`amd1bm` has `6.18.66-2` and `6.18.51-1`, not `6.18.64-1`), `qubes-gui-agent 4.3.21-1+deb13u1`, `xserver-xorg-video-dummyqbs 4.3.21-1+deb13u1`, `xserver-xorg-core 2:21.1.16-1.3+deb13u4`, `tb-updater 3:48.5-1`, `privleap 3:7.1-1`.
  - Display mode: `DP-1` (ASPEED BMC VGA) does not offer `1920x1080` natively and rejected both CVT reduced-blanking (`138.50 ...`) and GTF (`172.80 ...`) `1920x1080` modelines with `xrandr: Configure crtc 0 failed`. Used native **`1920x1200`** (`59.95 Hz`), restored to `1024x768` afterwards.
  - GUI daemon note on `amd1bm`: Because `amd1bm`'s hostname is `amd1bm` (`app.local_name == 'amd1bm'` while `default_guivm == 'dom0'`) and lightdm uses `XAUTHORITY=/run/lightdm/user/xauthority`, a temporary in-memory user wrapper ran the stock `qvm-start-daemon --all --watch` with `app._local_name = "dom0"` and `XAUTHORITY=/run/lightdm/user/xauthority` during the test (zero dom0 files modified; stopped cleanly on exit).
  - Batch settings: offline throwaway gateway `e2e-tbfver-gw`, throwaway disposable template `e2e-tbfver-dvm` (`preload-dispvm-max=1`), finder's exact `tbf_run.py` and `tbf_detect.py`, `--mode preload --runs 20 --pause 30 --settle 15 --wait-window 90`, menu path `qvm-run -q -a --service --dispvm=e2e-tbfver-dvm -- qubes.StartApp+janondisttorbrowser`.
  - Metrics across all 20 runs: `paused_for_s = 30.0 s`, `uptime_s - tb_start_uptime_s = 16.4–16.5 s`, `main_thread.cpu_pct = 0.0–0.2%`, `vol_cs_delta = 6–14`, `ping.answered = true` (`rtt_ms = 0` on 20/20), `repaint.new_area_distinct_colours = 204` on 20/20, `window.geometry = (4, 55, 1410, 1043/1044)`, `clocksource = tsc`.
  - Side telemetry from the 20 runs: `privleapd` was killed by its 10 s watchdog at unpause in **5 of 20** runs (runs 10, 11, 15, 18, 19; Tor Browser still started cleanly in all 5); `bootclock_delta_s` was positive in 8/20 and negative in 12/20.
  - Logs on `aws`: `/srv/qubes-lab/runs/completion-20261212/FORUM-TB-FREEZE-20261218-ver/amd1bm-logs/amd1bm-preload-p30-1200.{jsonl,out}` and `screen-batch.log`.
  - Cleanup verified: all `e2e-tbfver-*` qubes and both Whonix 18 templates removed (`qvm-ls` shows only `dom0`, `fedora-44-xfce`, `default-dvm`; `xl list` shows only `Domain-0`; 0 leftover LVs; 0 policy files; 0 suspended `dmsetup` devices; `KSM = 0`; screen restored to `1024x768`; `rpm -V` matches baseline `.M....... /var/run/qubes` only; paired `START`/`END` lines recorded in `/root/e2e/SWAP.log`).

---

## Check 5: Side Findings

1. **Empty monitor layout turns the qube's screen off (`qubes-core-admin-client` 4.3.36 & `qubes-gui-agent-linux` 4.3.21):**
   - **Verified right by code reading.** In `qubes-core-admin-client` tag `v4.3.36` (and still on `HEAD`), `qubesadmin/tools/qvm_start_daemon.py`:
     - `get_monitor_layout()` (lines 475–524) returns `outputs = []` if `xrandr -q` reports no active output with a width.
     - `send_monitor_layout_all()` (lines 604–618) fetches `monitor_layout = get_monitor_layout()` and passes it explicitly to `self.send_monitor_layout(vm, monitor_layout)`.
     - `send_monitor_layout(self, vm, layout=None, startup=False)` (lines 553–602) only checks `if not layout: return` *inside* `if layout is None:` (lines 571–574). When `layout == []` (not `None`), that guard is skipped and `input="".join([]).encode()` (`b""`) is piped to `qubes.SetMonitorLayout`.
     - In `qubes-gui-agent-linux` tag `v4.3.21` `gui-agent/qubes-set-monitor-layout.sh`, reading 0 lines leaves `output_no=0` and runs `xrandr --output DUMMY0 --off ... --output DUMMY<max> --off`, disabling all outputs.
   - **Framing:** Correctly framed as a tracker note only (non-security, not user-reported, code reading only / not triggered from dom0).

2. **`tb-updater` 48.5-1 in disposables vs upstream commit `11f6c91`:**
   - **Verified right.** Checked both upstream `/srv/qubes-lab/repos/tb-updater` tag `48.5-1` and live inside `whonix-workstation-18 4.3.0-202611111934` (`tb-updater 3:48.5-1` installed). In `usr/libexec/tb-updater/dispvm`, `mkdir --parents -- "/home/${user_name}/.cache/tb"` always creates `/rw/home/${user_name}/.cache/tb`, while the bind-mount is skipped if `/var/cache/tb-binary/.cache/tb` is absent; lines 114–116 then unconditionally run `if [ -d "/rw/home/${user_name}/.cache/tb" ]; then mount -o remount,nosuid,nodev -- "/rw/home/${user_name}/.cache/tb"; fi`, which fails under `set -o errexit` on a non-mountpoint, failing `tb-updater-dispvm.service` and causing `qubes.WaitForRunningSystem` to fail. Upstream commit `11f6c9132e0d034593304b78b5d6d281d9f27cf5` (24 Nov 2026) fixes this by moving the remount inside the source-directory check and guarding it with `if mountpoint ...`.
   - **Framing:** Correctly framed as a tracker note only (already fixed upstream and only hit when `.tb` is populated manually without `.cache/tb`).

3. **Watchdogs at unpause (`QubesOS/qubes-issues#11264`):**
   - **Substantively right, with two record corrections.** `#11264` states `privleapd` is killed by its 10 s watchdog *"every time the qube was paused for more than about 10 seconds"*. Both the finder's checked runs (`2 of 53` Whonix preloaded launches + `0 of 1` in `watchdog-after-pause-200s.txt`) and our `amd1bm` run (`5 of 20` after 30 s pause, with `privleap 3:7.1-1` `WatchdogSec=10s` confirmed) prove the kill is an unpause scheduling race rather than a 100% certainty.
   - Corrections needed: change `2 of 77` to `2 of 53` checked Whonix preloads (Blocking #3), and clarify that the 3-minute watchdogs (`journald`, `udevd`, `networkd`) were only checked in the single 200 s `wdcheck.sh` run, not in `L1dbg`/`L2dbg` (Non-blocking #9).
   - **Framing:** Correctly framed as a tracker note only (non-security, already tracked in `#11264`).

---

## Check 6: Reply Draft (`drafts/forum-reply.md`) and Proof README (`README.md`)

- **What the reply does well:**
  - Asks the reporter for the exact single output needed (`~/tb-freeze-report.txt` from `tb-freeze-capture.sh`, never the raw profile) and answers Patrick's question about VM settings cleanly (no VM change needed for capture; gdb route only in a template copy).
  - Promises nothing undeliverable (no root cause claimed, no fix promised, no upstream project blamed).
  - Explicitly states that the `preload-dispvm-max 0` workaround is **not proven** (`I couldn't verify the workaround because it never froze here`), and the two `qvm-features` commands accurately match `qubes-core-admin v4.3.53` `get_feat_preload_max()`.
  - `style-check --kind comment` passes (0 failures, 0 warnings); `README.md` `style-check --kind issue` passes (0 failures, 4 W11 identifier-density warnings, justified in `SUMMARY.md`).
- **Sentences that claim more than was shown (must be revised per Blocking #1, #2, #3, #5):**
  1. `drafts/forum-reply.md` line 3: *"It ran your Tor Browser 16.0.4 on the November 2026 Whonix 18 templates, with qube kernel 6.18.64-1 and qubes-gui-agent 4.3.21. The Whonix-Gateway had working Tor, so sdwdate ran as on a real system. I used the app menu's launch method 77 times in preloaded disposables and 39 times in normal ones. ... So on a machine like this one, the freeze hits fewer than about 4 % of preloaded launches (95 % bound)"* — overstates scope: 4 of 77 preloaded launches were Firefox ESR, 4 were Debian 13, only 34 preloaded (30 Tor Browser + 4 Firefox ESR) and 0 normal launches had working Tor, all 39 normal launches used `--hold` rather than direct `--dispvm=` app-menu launches, and the `< 4%` bound uses `n=77` instead of `n=73` (4.1%) or `n=69` (4.3%).
  2. `drafts/forum-reply.md` line 5: *"In 19 of 34 preloaded launches, sdwdate set the clock back by 15 to 172 seconds shortly after the browser started, and Tor Browser kept running."* — 2 of those 19 (and 4 of those 34) were Firefox ESR 153, not Tor Browser; Tor Browser alone is 17 of 30.
  3. `drafts/forum-reply.md` line 13: *"The raw profile can contain the URLs of your open tabs, so the script deletes it and keeps only a short text report, ~/tb-freeze-report.txt."* — overstates reliability until `tb-freeze-capture.sh` gets an `EXIT`/`INT`/`TERM` cleanup trap and a hardened allow-list privacy filter (Blocking #2).
  4. `README.md` lines 20–24: *"Each launch used the app menu's path: `qvm-run --service --dispvm=<disposable template> -- qubes.StartApp+janondisttorbrowser`"* — false for the 39 normal launches (`--hold`), `C1-firefox-esr`, and `C2-debian-tb`.
  5. `README.md` lines 28–31: *"stays runnable at 30 % CPU or more, with no voluntary context switch"* — inaccurate vs `tbf_detect.py` line 403 (`cpu_pct >= 30 and vol_cs_delta <= 2`, state `R` not gated), and omits that `E3-cap25-net`'s 25% CPU cap cannot reach 30%.
  6. `README.md` line 39: *"in 19 of 34 preloaded launches"* — mixes 4 Firefox ESR launches (2 backward steps) with 30 Tor Browser launches (17 backward steps) and omits that `N1` did not wait for `sdwdate`.
  7. `README.md` line 49: *"systemd then killed privleapd by its watchdog in 2 of 77 preloaded launches"* — only 53 Whonix preloaded launches checked `privleapd` (20 early runs lacked `clock_context`, 4 were Debian).
  8. `README.md` line 62: *"Page, file and extension URLs in frame names become `<url>`, and only the browser's own `chrome://` and `resource://` paths stay. So no page URLs or page content leave the qube."* — directly refuted by the Check 3(c) synthetic privacy test.

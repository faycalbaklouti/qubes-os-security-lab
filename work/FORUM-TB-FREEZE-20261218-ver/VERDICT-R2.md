Model: ai-gateway/gemini/gemini-4-neon (reasoning: xhigh)
Finder lane verified (round 2): FORUM-TB-FREEZE-20261218 (all three sessions verified 100% Claude Opus 5.5 across 604 + 289 + 74 = 967 assistant turns: attempt-1 604/604 `anthropic/claude-opus-5-5`, attempt-2 289/289 `anthropic/claude-opus-5-5`, session 3 24 `anthropic/claude-opus-5-5` + 50 `ai-gateway-anthropic/claude-opus-5-5`)

VERDICT: confirmed

Summary judgment:
- All 5 blocking items and all 6 non-blocking items from `VERDICT.md` (round 1) are resolved in the finder's final files (`SUMMARY.md`, `notes/NOTES.md`, `drafts/`, and `proof-for-publish/whonix__tor-browser__preloaded-disposable-freeze/`).
- The proof folder (`proof-for-publish/whonix__tor-browser__preloaded-disposable-freeze/`, 95 files, clean under `git check-ignore`, zero lab identifiers or IPs) and the capture kit (`tb-freeze-capture.sh` SHA-256 `1a0f95502d513789e8eda8b46a9d5d347be526e54355945cd108bd59e1e5bcdc`, `tbf_symbolize.py` `631f0ccd2fdb3ad3afc0abc69fee3fd6da718c1137da5b70195305725fc2489a`, byte-identical to council round-4 inputs) are confirmed ready.
- Zero blocking points remain. Four minor non-blocking points are listed below, notably updating the AI disclosure clause in `drafts/forum-reply.md` line 33 to include Gemini 4 Neon's round-4 review of the final capture kit before the user posts the reply (already flagged by the finder in `SUMMARY.md` line 195).

---

## Open points

### Blocking

None.

### Non-blocking

1. **Forum reply AI disclosure omits Gemini 4 Neon's round-4 review of the final capture kit**
   - File and line: `drafts/forum-reply.md` line 33 (`Written with AI assistance (Claude Opus 5.5 ran the tests and wrote the scripts and this text, Gemini 4 Neon repeated the tests, and GPT 6.3 Astra reviewed the scripts and the text).`).
   - What is wrong: `proof-for-publish/whonix__tor-browser__preloaded-disposable-freeze/README.md` line 139 already names Gemini 4 Neon's round-4 review of the final kit, while `drafts/forum-reply.md` line 33 was left byte-identical to `COUNCIL/FORUM-TB-FREEZE-20261218-forum-reply/round-4/cut-forum-reply.md` (which predated kit council round 4) and names only GPT 6.3 Astra as script reviewer. The finder already flagged this in `SUMMARY.md` line 195.
   - What it must say / do: Before posting the reply (when replacing `PROOF_URL`, or via a small follow-up council pass if edited in-repo first), update line 33 to name Gemini 4 Neon's review of the final scripts and GPT 6.3 Astra's review of the earlier scripts and text: `Written with AI assistance (Claude Opus 5.5 ran the tests and wrote the scripts and this text, Gemini 4 Neon repeated the tests and reviewed the final scripts, and GPT 6.3 Astra reviewed the earlier scripts and the text).`

2. **Normal-start qrexec readiness upper bound truncated in internal `SUMMARY.md`**
   - File and lines: `SUMMARY.md` lines 35 and 62 (`qrexec answered after 6.6 to 7.6 s` / `wait until qrexec answers (6.6 to 7.6 s)`).
   - What is wrong: Across all 39 normal starts in the published `logs/*.jsonl`, `t_tb_launch_s` spans **6.6 to 8.3 s** (`E2back-*` 6.6–7.6 s, `E2fwd-*` 6.8–7.6 s, `E1guid-*` 7.8–8.3 s, max 8.3 s in `E1guid-2` runs 1 and 3). (`README.md` line 28 says `after about 7 s`, which is consistent with the 7.1 s median, and `drafts/forum-reply.md` does not cite the range.)
   - What it must say: Change `6.6 to 7.6 s` to `6.6 to 8.3 s` in `SUMMARY.md` lines 35 and 62 if `SUMMARY.md` is edited again.

3. **Published lab setup script references unshipped extracted helper `capture-kit/report.py`**
   - File and line: `proof-for-publish/whonix__tor-browser__preloaded-disposable-freeze/scripts/setup/raw-filter.sh` line 20 (`in_disp 'cat > /tmp/f/report.py' < capture-kit/report.py`).
   - What is wrong: `capture-kit/report.py` is not in `proof-for-publish/whonix__tor-browser__preloaded-disposable-freeze/capture-kit/` (only `tb-freeze-capture.sh` and `tbf_symbolize.py` are shipped there). Verified that `work/scripts/rerun/capture-kit/report.py` on `aws` is line-for-line identical to the embedded Python block in `capture-kit/tb-freeze-capture.sh`, so `capture-kit-validation/raw-profile-filtered.txt` is valid evidence, and `raw-filter.sh` is an internal lab provenance script rather than user-facing code.
   - What it must do: If `scripts/setup/raw-filter.sh` is ever revised, extract the Python heredoc directly from `capture-kit/tb-freeze-capture.sh` (or note that `report.py` was extracted from it).

4. **Capture-kit round-4 non-blocking follow-ups (already documented in `round-4/RESPONSES.md` and `SUMMARY.md`)**
   - Files and lines:
     - `proof-for-publish/whonix__tor-browser__preloaded-disposable-freeze/capture-kit/tb-freeze-capture.sh` lines 259 and 268–274 (`SYSTEM`, `lib_name`, `libs`): `browser + "/"` also matches subdirectories such as `Downloads/` and `TorBrowser/Data/`, prefix check does not normalize `..`, `debugName` is not checked against the normalized path basename, and explicit JSON `null` values raise `AttributeError` (verified fail-closed: exits 1, deletes profile, writes no report). Confirmed in our test that all three path-matching cases still print only a `LIB_NAME`-matched filename (never a path or folder) and that Tor Browser 16.0.4 loads `.so` files only directly from `Browser/` or system dirs.
     - `tb-freeze-capture.sh` line 160 (`complete_profile`): opens the profile with default strict locale encoding instead of explicit `encoding="utf-8", errors="replace"`, so a non-UTF-8 byte fails closed after ~60 s with a timeout message.
     - `tb-freeze-capture.sh` lines 5 and 9, `tbf_symbolize.py` line 6: possessive `'s` on a program name (`Tor Browser's`) and header saying `"library offsets"` without specifying system/browser libraries (the proof `README.md` line 76 already states the exact rule without possessives).
     - `tbf_symbolize.py` line 94 (`symbolize_report`): opens the report without `with`, unlike `load()`.
   - What it must do: Apply together if a future kit revision is ever opened under a new council round.

---

## Round-2 Check Results

### 1. Counts and statements (R1 items 1, 3, 5, 6, 8, 9, 11)
- **Browser / template / network split (item 1):** Independently recounted from the 31 counted batch files in `proof-for-publish/.../logs/*.jsonl`: 116 counted starts, 116 `ok`, 0 `frozen` — split into **69** preloaded Tor Browser in Whonix 18 (30 with working Tor, 39 offline gateway), **4** preloaded Tor Browser in Debian 13 (no network), **4** preloaded Firefox ESR 153 in Whonix 18 (all 4 with Tor), and **39** normal Tor Browser in Whonix 18 (all offline gateway). Matches `SUMMARY.md`, `README.md`, `rates.md`, `drafts/forum-facts.md`, and `drafts/forum-reply.md`.
- **95% bounds (item 1):** Verified `n=69` -> rule of three `4.35%` (exact `4.25%`), `n=73` -> `4.11%` (exact `4.02%`), `n=30` -> `10.00%` (exact `9.50%`). All accurately reported (`README.md` line 58 and `SUMMARY.md` line 14 give `4.3 %` and `10 %`; `drafts/forum-reply.md` line 3 rounds `4.25%` to `about 4 %` and `10 %`).
- **`sdwdate` backward steps after browser start (item 1):** Recounted **17 of 30** preloaded Tor Browser starts with Tor (`15.4–171.6 s` back, `1.1–49.0 s` after start; `1.1–6.4 s` without `E3-cap25-net`) and **2 of 4** Firefox ESR starts (`29.8–61.6 s` back, `2.0–5.0 s` after start); `N1` had `sdwdate: []` in 3 of 4 starts. Manual clock steps: 18 `E2back-*` + 6 `E2fwd-*` = 24 normal starts. Matches every document.
- **`privleapd` denominator (item 3):** Recounted 57 preloaded records with `clock` context (20 in `A`/`A2`/`A3` lacked it; 4 in `C2-debian-tb` were Debian without `privleapd`), leaving **53** checked Whonix preloaded starts with **2** `unpause_watchdog_t` kills (`M2-net-nomm`, `N1-net-preload-p60-1200`). `SUMMARY.md`, `README.md`, and `notes/NOTES.md` all report `2 of 53`.
- **Launch paths, detector predicate, `E3`/`N1`, and setup checks (item 5):**
  - Preloaded (77) vs normal `--hold` (39) launch paths, `C1` (`firefox-esr`), and `C2` (`tbf-torbrowser`) are accurately distinguished in `SUMMARY.md`, `README.md`, `drafts/forum-facts.md`, and `drafts/forum-reply.md` (save for the minor `6.6 to 7.6 s` vs `6.6 to 8.3 s` normal qrexec range in internal `SUMMARY.md` lines 35 and 62; Non-blocking #2).
  - Detector predicate (`spin = mt["cpu_pct"] >= 30 and mt["vol_cs_delta"] <= 2`, thread state recorded not gated, repaint not gated, `E3` 25% cap unable to trigger `frozen`, `N1` not waiting for `sdwdate`, 96 logged start offsets `12.03–59.59 s`, all 116 pings answered and `104–204` repaint colours) matches `scripts/tbf_detect.py` line 403 and raw logs.
  - Setup checks (`sanity-preload.jsonl` 2 `ok`, `sanity.jsonl` 1 `detect-failed` at `0.8 s`) and superseded counts (`superseded/` 3, `superseded-empty-layout/` 28) are accurately reported in `SUMMARY.md` line 111 and `README.md` line 130.
- **`bootclockrandomization` (item 6):** Recounted **92** counted records with `bootclock_delta_s` (**58** forward, **34** back, 0 zero). Fixed in `SUMMARY.md` lines 36, 149 and `notes/NOTES.md` line 112.
- **"ruled out" wording (item 8):** Replaced with "tested without reproducing" in `SUMMARY.md` line 23; absent from all published/draft prose (`README.md`, `forum-reply.md`, `forum-facts.md`).
- **3-minute watchdogs scope (item 9):** Explicitly scoped to the single 200 s pause test (`logs/watchdog-after-pause-200s.txt`, `-- No entries --`), not `L1dbg`/`L2dbg`, in `SUMMARY.md` line 148 and `README.md` line 125.
- **`notes/NOTES.md` and setup scripts (item 11):** `notes/NOTES.md` fixed (`E2back` `18/18 ok` at line 60, `privleapd` `2 of the 53` at line 89). `scripts/setup/kit-test.sh` line 9 and `scripts/setup/spin-validate.sh` line 10 both reference `capture-kit/tb-freeze-capture.sh`. (`scripts/setup/raw-filter.sh` line 20 still points to `capture-kit/report.py`; Non-blocking #3.)

### 2. Capture kit (R1 items 2 and 10)
- **Independent adversarial privacy test on the allow-list filter:** Executed the embedded Python extracted directly from `capture-kit/tb-freeze-capture.sh` against a 65-frame synthetic profile combining every R1 leak vector (uppercase `HTTPS://`/`HTTP://`/`FILE://`/`DATA:`, spaces in `file://`/`data:`, `)` tails, single-slash `file:/`, `about:reader`, `about:neterror`, `_`-prefixed URLs, bare `/home/...` paths, page titles, hostnames, IPv4/IPv6, `moz-extension:`, `blob:`, `javascript:`) plus new allow-list attack vectors (private function/title/URL prefixes before `chrome://`/`resource://`/`[System Principal]`/`self-hosted`, `?`/`#` query/fragment injection, private folders inside `resource://`/`chrome://`, nonexistent filenames, embedded newlines, trailing garbage, uppercase `CHROME://`/`RESOURCE://`, empty strings, modified static labels, `/home`/`/tmp`/relative/bad-`debugName` libraries, non-hex `breakpadId`). **62 of 62 expected assertions passed with 0 sentinel leaks.** The 3 `lib_name` edge cases (`Browser/Downloads/*.so`, `/usr/lib/../../...`, mismatched `debugName`) and JSON `null` handling behaved exactly as documented in round-4 non-blocking #1 (no paths/folders printed; `null` fails closed with exit 1).
- **Allow-list tables and real `omni.ja` check:** Verified `THREAD_NAMES` has 55 entries matching `thread-names-15s.txt` U `thread-names-60s.txt` 100%, `LABELS` has 22 static labels, and Python's `zipfile.ZipFile` opens both `Browser/omni.ja` (8,656 entries) and `Browser/browser/omni.ja` (11,652 entries) from `dl/tor-browser-linux-x86_64-16.0.4.tar.xz` cleanly.
- **Trap, 20 s window, failure exits, `comm` check, thread loop, CPU times, symbolizer guard:** Code-reviewed `tb-freeze-capture.sh` and `tbf_symbolize.py` line-by-line, verified clean syntax (`bash -n`, `py_compile`), tested `tbf_symbolize.py` directly on non-hex `+0x`, `../etc/passwd`, `.`, `..`, and `.hidden` (rc=0, untouched), and independently executed 11 key `kit_test.py` behavioral cases against the published `tb-freeze-capture.sh` under isolated unused UIDs (`second-write-near-deadline`, `system-call-thread`, `threads-come-and-go`, `decoy-process-first`, `odd-thread-names`, `browser-exits`, `profile-undeletable`, `ctrl-c-during-capture`, `ctrl-c-before-late-write`, `int-to-group-at-clock-read`, `symbolizer-names-and-output`): **11/11 passed** (70.7 s wall time).
- **Live validation logs in `capture-kit-validation/`:** Read and verified every metric cited in `SUMMARY.md` and `README.md`:
  - Healthy run: `35.45 s`, exit 0, profile `17.9 MB` -> `45.7 MB` within `0.94 s`, gone after `3.11 s`, `Downloads` empty 15 s later; main thread `S`, `+18` voluntary / `+7` involuntary switches; `9,214 / 9,222` samples in `PollWrapper` (`widget/gtk/nsAppShell.cpp:89`), 1 `<redacted>` profiler label between `AutoProfilerTextMarker` and `nsObserverService::NotifyObservers`; all 5 thread names on list.
  - Synthetic spin: `synthetic-spin-detect.json` confirms `21/21 R`, `99.7%` CPU, `0` voluntary switches, `0/0` read/write syscalls, `ping.answered=false`, `2` colours, `changed_after_2s=false`, verdict `frozen`; kit run `35.70 s`, exit 0, single `18.7 MB` write, gone after `2.47 s`, `Downloads` empty; main thread `R`, `+0` voluntary / `+593` involuntary switches, `5.04 s` user CPU; `8,962 / 9,491` samples at `js:[System Principal]:1:10` under `js::Interpret` (`Interpreter.cpp:2044`) -> `xpc::EvalInSandbox` (`Sandbox.cpp:2252`), 0 `<redacted>`.
  - Filtered raw lab profile (`raw-profile-filtered.txt`): `exit=0 redacted=0 js=7`, `9,206` samples, JS frames as `js:SessionStore.sys.mjs:7073:19`, `js:SessionStoreFunctions.sys.mjs:25:31`, etc.
  - `kit-test-output.txt`: `24 of 24 cases passed`; `kit-test-on-previous-version.txt`: `0 of 3` on the round-3 script as expected.
- **Reply instructions & style check:** `drafts/forum-reply.md` line 13 instructs the user to power the disposable off and delete the script from `whonix-workstation-18-dvm` afterward. `style-check --kind comment` passes with 0 failures, 0 warnings; `README.md` `style-check --kind issue` passes with 0 failures, 2 warnings (both justified in `SUMMARY.md`).

### 3. `scripts/tbf_table.py` (R1 item 4)
- Ran `python3 scripts/tbf_table.py logs` on the published `logs/`: **exact byte-for-byte match** with `rates.md`, and `SUMMARY.md`'s rates table matches `rates.md` line-for-line.

### 4. Council records (R1 item 7)
- Verified on `aws` under `/srv/qubes-lab/runs/completion-20261212/COUNCIL/`:
  - `FORUM-TB-FREEZE-20261218-forum-reply/`: `GRANT-ROUND-4` and `round-{1,2,3,4}/RESPONSES.md` all present and SHA-256 identical to `aws2`; `round-4/cut-forum-reply.md` is byte-identical (`9f643968...`) to `drafts/forum-reply.md`; rounds 1–4 critiqued by GPT 6.3 Astra (cut passes and clean reader in rounds 2–4).
  - `FORUM-TB-FREEZE-20261218-capture-kit/`: `GRANT-ROUND-4` and `round-{1,2,3,4}/RESPONSES.md` all present and SHA-256 identical to `aws2`; rounds 1–3 critiqued by GPT 6.3 Astra, round 4 fell over from empty GPT 6.3 Astra response (1 byte after 101 s) to Gemini 4 Neon (`ai-gateway/gemini/gemini-4-neon`, 496 s, 0 blocking, verdict `ready`); `round-4/inputs/{tb-freeze-capture.sh,tbf_symbolize.py,kit_test.py}` are SHA-256 identical to the published files.
- `SUMMARY.md` Models table names every round and model accurately; finder transcripts verified 100% Claude Opus 5.5 across all three sessions.

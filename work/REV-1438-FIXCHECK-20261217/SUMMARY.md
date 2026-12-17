# REV-1438-FIXCHECK-20261217 — Independent Round-5 Fix Check for QubesOS/qubes-linux-kernel#1438

VERDICT: accept

## Scope and verified artifact hashes

Read-only review standing in for round 5 of `REV-1438-MARMAREK-TEST-20261217-REPRO` (council critic: GPT 6.3 Astra; writer: `REV-1438-MARMAREK-TEST-20261217`, Claude Opus 5.5). Nothing in the writer lane, staged proof folder, council records, or judge queue was edited, queued, or posted.

All hashes listed in `/srv/qubes-lab/runs/completion-20261212/REV-1438-MARMAREK-TEST-20261217/SUMMARY.md` verified clean on both `aws2` and `aws`:
- Staged proof folder on `aws` (`REV-1438-MARMAREK-TEST-20261217/proof-for-publish/QubesOS__qubes-linux-kernel__gnttab-deferred-test`): 128 files, aggregate sha256 `678d834d25ae6a413dbc71f8a966723a97ced99688b8773f35dace27ab815f04` (copied into local scratch to test independently).
- Staged `README.md`: `d2efa44a7ddd3adebb47c9d09d76a1e012558c8b579e716c5e1f99a22c160b00`.
- Staged `scripts/validate_runs.py`: `c08a38457d0d7d7c1dbfa9389c6a3ca0e1110a8fe87dcddc4c121d4229f9574e`.
- Staged `scripts/check_warns.py`: `17eea46785a8d127302b4186e62472648a40b4e05547fbea2c1da108849f03d5`.
- Trial scripts (`gnt_victim.py`, `gnt_peer.py`, `synth-trial.sh`, `synth-batch.sh`, `net-trial.sh`, `setup.sh`, `cleanup.sh`): unchanged from `round-4/inputs/` (identical sha256).
- Unchanged reply (`REV-1438-MARMAREK-TEST-20261217/reply.final.md`): `def50b3c2276c5ecffcfc121464702afcab96f78be1fa80fdf5abdb31f7f30e7`, byte-identical to `/srv/lanes/council/REV-1438-MARMAREK-TEST-20261217-REPLY/round-2/cut-reply.r2.md`.
- `python3 -X dev -W error scripts/validate_runs.py --selftest` and `scripts/check_warns.py --selftest`: both exit 0 (`selftest ok`).
- `r4-old-vs-new.py` rerun directly against `round-4/inputs/` and the staged `aws` copy: exit 0, output byte-identical to `work/review/r4-old-vs-new.txt`.

## 1. Blocking points (4 of 4 fixed and verified)

1. **Contradictory absolute warning counters (`scripts/validate_runs.py:62-63, 100-102, 214-217`) — FIXED.**
   - `synth()` now captures the victim's starting `warn_count` (`start.group(2)`) and ending absolute `warn_count` (`end.group(3)`) alongside the reported delta (`end.group(4)`), and rejects runs where `int(end.group(3)) - int(start.group(2)) != added`.
   - Independent 2-cycle fixture checks:
     - Start counter `0 -> 42`, end `warn_count=1 (+1)`: round-4 `validate_runs.py` accepted (`[]`); staged script rejects (`warn_count 42 at the start and 1 at the end, end line says +1`).
     - End counter `1 -> 42`, start `0`, end `warn_count=42 (+1)`: round-4 accepted (`[]`); staged rejects (`warn_count 0 at the start and 42 at the end, end line says +1`).
     - Shifted valid offset (`start=10`, `end=11 (+1)`) is accepted; backwards counter (`start=5`, `end=4 (+1)`) is rejected.
   - Both contradictory cases are in `--selftest` (`"start counter"`, `"end counter"`). All 25 real synthetic runs in `logs/` satisfy `end - start == delta`.

2. **Settings the victim reports (`scripts/validate_runs.py:70-75, 165-166, 218-220`) — FIXED.**
   - `synth()` parses `start.group(3)` and checks `pool`, `lead_ms`, and `delay_ms` against `run.log` header settings `s`, which `check()` compares against `REQUIRED[name]`.
   - Independent 2-cycle fixture checks (leaving `run.log` unchanged):
     - Victim `pool`, `lead_ms`, and `delay_ms` all changed: round-4 accepted (`[]`); staged rejects all three (`victim reports pool=8192`, `victim reports lead_ms=10`, `victim reports delay_ms=1`).
     - Each setting changed singly, or all three omitted (`None`): round-4 accepted (`[]`); staged rejects every case.
   - All three single-field mismatches are in `--selftest` (`"victim pool"`, `"victim lead"`, `"victim delay"`). All 25 real `victim.log` headers match their `run.log` headers.

3. **Contexts for incomplete records (`scripts/check_warns.py:24, 38-57, 119-136`) — FIXED.**
   - `complete()` now requires `Call Trace:`, `---[ end trace` as `record[-1]`, no `SECTION` markers before `Call Trace:`, and a non-empty even-length sequence of `SECTION` tags in `record[trace:]` forming flat matched pairs `(X, /X)` (no nesting, duplicates, unclosed tags, or swapped tags).
   - `context()` checks `if not complete(record): return "unknown: incomplete record"` before inspecting `<IRQ>` or `<TASK>`.
   - Independent checks on the real first warning record of `logs/c739-1/dmesg.txt`:
     - End marker removed: round-4 returned `(False, '<IRQ> on gnttab_add_deferred, in _raw_spin_unlock_irqrestore')`; staged returns `(False, 'unknown: incomplete record')`.
     - Closing `</TASK>` removed: round-4 returned `(False, '<IRQ> on gnttab_add_deferred, in _raw_spin_unlock_irqrestore')`; staged returns `(False, 'unknown: incomplete record')`.
     - Opening `<TASK>` duplicated: round-4 returned `(True, '<IRQ> on gnttab_add_deferred, in _raw_spin_unlock_irqrestore')`; staged returns `(False, 'unknown: incomplete record')`.
     - Additional malformed checks (duplicated `<IRQ>`, removed `</IRQ>`, nested `<IRQ><TASK></TASK></IRQ>`, section marker before `Call Trace:`, swapped `</TASK>`/`<TASK>`): all return `(False, 'unknown: incomplete record')`.
   - `no_end`, `no_task_close`, `task_twice`, and `swapped` are in `--selftest`.

4. **Overstated network log sentence (`README.md:126`) — FIXED.**
   - Replaced the round-4 claim attributing `qvm-*` responses to another test's process and claiming the logs proved kills/restarts/detaches/re-attaches with:
     `The 7.3.9-1 network run and its control ran while another test on the same host had qubesd stopped (qubesd=inactive in their run.log). The client still recorded 12 interface removals and 12 attachments, and the connectivity checks passed.` (with backticks around `qubesd=inactive` and `run.log` in `README.md:126`).
   - Verified directly in raw logs: both `logs/net739/run.log` and `logs/net739-control/run.log` contain `qubesd=inactive`; `logs/net739/dmesg.txt` has 12 `device forcefully removed from xenstore` lines and 12 `backend supports XDP headroom` lines; `logs/net739/run.log` has 13 `ping back rc=0` lines and 0 non-zero ping lines.

## 2. Non-blocking answers (9 of 9 reasonable)

1. Cycle numbering (`validate_runs.py:30, 81-98, 141-143`): fixed for both synthetic cycles (`1..N`) and network rounds (`iteration 1..N done`), with `"cycle numbers"` and `"round numbers"` selftests; both failed on round-4 scripts and pass now.
2. Shared comparison populations (`validate_runs.py:22-23`, `check_warns.py:16-22`): `check_warns.py` now imports `COMPARISON` and `REQUIRED` from `validate_runs.py`; `c739-6` counts as preliminary in both scripts (previously one-minute trials in `check_warns.py`), asserted in `--selftest`.
3. Round-3 checks retained: confirmed.
4. Intended vs measured timing and arming-free exclusion (`README.md:85-86, 112`): kept unchanged; independently verified all 30 measured cycles across `net618-control` (`max -19.27 ms`) and `net739-control` (`max -19.10 ms`) ended at least 19 ms before target expiry.
5. Lead and network paragraph (`README.md:3, 12, 16`): rewritten to lead with the 15-of-15 vs 0-of-5 synthetic result, separate the network observation after the table, and remove the duplicate single-machine phrasing.
6. Scheduling sentence (`README.md:77`): rewritten explicitly as a hypothesis (`I suspect that ordinary qrexec traffic rarely reaches this timing.`).
7. Ping sentence (`README.md:94`): updated to `The initial ping and all 12 checks after the network changes succeeded.` and `12 interface removals and 12 attachments`.
8. Identifier clusters (`README.md:205-223`): argument sentence split on line 206; `style-check --kind issue` passes with 0 failures and 8 warnings (1 expected `models-line` warning for a proof page, 7 `W11` warnings on the qube-name safety line and file list that the critic said to keep).
9. Historical trial scripts, separate validators, and folded output: kept intact; trial scripts unchanged from round 4.

## 3. Result stability and raw-log consistency

- `validate_runs.py logs` and `check_warns.py logs` produce byte-for-byte identical output between round-4 and staged scripts (`24 required runs checked, 0 failed, 0 missing`; `one-minute trials: 59 warnings, 59 complete records, RAX = -1 in 59`; `preliminary runs: 6 warnings, 6 complete records, RAX = -1 in 6`).
- Independent arithmetic audit across all 27 run folders and `dmesg.txt` files confirms every number in `README.md` and `reply.final.md`:
  - `b618`: 5/5 warned, 280 cycles, 161 handler-during-free, 9 warned cycles, 9 warnings.
  - `c618`: 5/5 warned, 271 cycles, 269 handler-during-free, 14 warned cycles, 14 warnings.
  - `c739`: 5/5 warned, 270 cycles, 263 handler-during-free, 36 warned cycles, 36 warnings (all at `gnttab_handle_deferred+0x2db/0x310`).
  - `cfix`: 0/5 warned, 271 cycles, 264 handler-during-free, 0 warnings (`cfix-2` through `cfix-5` have 0-byte `dmesg.txt`; `cfix-1` has 2 unrelated lines).
  - Preliminary: `smoke1` (29 cycles, 0 warnings), `smoke2` (56 cycles, 2 warnings), `tune16k` (54 cycles, 4 warnings; 3rd warning at `[ 1159.611295]` is user-mode `abrt-action-sav` with no `<IRQ>` section).
  - Network runs & controls: `net618` and `net739` each have 6 rounds, 13 `ping back rc=0`, 12 vif removals, 12 vif attachments, 0 `add_deferred`, 0 `handle_deferred`, 0 grant-table warnings, 1 `xennet_disconnect_backend` warning; `net618-control` and `net739-control` each have `peer mapped=15361 unmapped=15361` and `kprobe_profile.txt` `add_deferred 15361` / `handle_deferred 15`.
  - All 65 `gnttab_handle_deferred` warnings are complete with `RAX = ffffffffffffffff`, exact section tuples `('IRQ', '/IRQ', 'TASK', '/TASK')` (64) or `('TASK', '/TASK')` (1); the single `RIP: 0010:gnttab_add_deferred+0xfc/0x250` occurs in `c618-5` immediately after the `call` (`e8 24 32 6b 00 <b8> 01 00 00 00 ...`).
  - All quoted command outputs (`validate_runs.py`, `check_warns.py`, `net739` / `net739-control` greps) match verbatim; the `c739-1` and `tune16k` dmesg excerpts match every visible character (trailing space after `PREEMPT(full)` stripped).
  - Metadata verified across all 27 runs: `boot_id=7824a2b8-eb42-41a8-83e8-a7c58072aefd`, `ksm_run=0`, `xen=4.19.6`, `config-diff.txt` shows only `CONFIG_LOCALVERSION` and `CONFIG_BUILD_SALT` differ with `gcc 14.3.1`, `build-fix104.txt` matches PR head `da2c23d0...` / tree `0e92e566...`.
  - Hygiene checks on all 128 staged proof files: `style-check` 0 failures on `README.md` (8 warnings) and `reply.final.md` (1 warning); `git -C /srv/qubes-lab/tracker check-ignore` on `aws` ignores 0 files; lab-identifier/IP leak scan matches 0 leaks (only the dummy `192.168.123.45` test IP in `net-trial.sh`).

## 4. Mutation testing of the validators

Mutated `scripts/validate_runs.py` and `scripts/check_warns.py` one change at a time and ran `--selftest` under `python3 -X dev -W error`:

- **Round-4 checks killed by `--selftest`:**
  - `validate_runs.py`: dropping the start/end counter check (killed by `"start counter"`), loosening `!=` to `<` (killed by `"end counter"`), checking only `end < added` (killed by `"start counter"`), dropping the victim settings loop or omitting any single one of `pool`/`lead_ms`/`delay_ms` (killed by `"victim pool"`/`"victim lead"`/`"victim delay"`), dropping cycle numbering (killed by `"cycle numbers"`), loosening network round numbering to `len(rounds) != n` (killed by `"round numbers"`).
  - `check_warns.py`: dropping `if not complete(record)` in `context()` (killed), dropping `---[ end trace` check (killed by `no_end`), dropping `bool(names)` (killed by `task_rax_only`), dropping `len(names) % 2 == 0` (killed by `no_task_close`), reverting section pairing to round-4 set equality (killed by `task_twice`/`swapped`), reverting `GROUPS[0]`/`GROUPS[1]` to round-4 regexes or changing `GROUPS[1]` to `not in COMPARISON` (killed by membership assertions).
- **Non-blocking edge-case / selftest-coverage observations (do not affect any published log or require blocking this maintainer reply):**
  - `scripts/check_warns.py:59-60` (and `:74`): `complete()` parses section markers with end-anchored `SECTION`, whereas `context()` uses substring checks (`has(body, "<IRQ>")` and unguarded `next(k for k, line in enumerate(body) if "</IRQ>" in line)`). A synthetic record with balanced `<TASK>...</TASK>` plus mid-line `<IRQ>` text passes `complete()` and raises `StopIteration` in `context()`; similarly, a record with `<IRQ>...</IRQ>` only (no `<TASK>...</TASK>` section) returns `"<IRQ> on top of another task"` (same behavior as round 4). Smallest fix if touched later: match section tags via `SECTION` in `context()` and require a `<TASK>` section after `</IRQ>` (or fall back to `"unknown: ..."` when `</IRQ>` or `<TASK>` is absent).
  - `scripts/validate_runs.py:207`: in pre-existing `"cycle sum"`, changing cycle 2 from `warnings=0` to `warnings=1` changes both `total` and `warned`, so dropping `total != added` at line 103 survives `--selftest` (caught instead by `warned != int(end.group(2))`). Smallest fix if touched later: set cycle 1 to `warnings=2` in `"cycle sum"` so `total=2` while `warned=1`.
  - Several stricter-than-tested checks in the actual code survive specific loosening mutations of `--selftest` because the selftest uses one representative counterexample per rule: `abs(end - start) != added` at `validate_runs.py:100` (actual code is signed and rejects backwards counters), `reported.get(key) is not None and ...` at `validate_runs.py:72` (actual code rejects missing keys), `len(set(numbers)) != cycles` at `validate_runs.py:96,142` (actual code checks `1..N` in order), and dropping `any(map(SECTION.search, record[:trace]))` or allowing nested sections at `check_warns.py:44-48` (actual code rejects both).

## Model disclosure (from runtime environment and session transcript)

- Environment: `PI_PROVIDER=ai-gateway`, `PI_MODEL=gemini/gemini-4-neon`, `PI_REASONING_LEVEL=xhigh`.
- Session transcript (`PI_SESSION_FILE`): 100% of assistant messages on `ai-gateway/gemini/gemini-4-neon` (Gemini 4 Neon, Google model family; no refusal fallback triggered).
- Steps performed by Gemini 4 Neon: independent round-5 fix verification, fixture execution, raw-log audit, and validator mutation testing.

STATUS: done — VERDICT: accept (all 4 blocking fixes and 9 non-blocking answers verified, zero result changes, all claims match raw logs; model ai-gateway/gemini/gemini-4-neon xhigh)

# Fable 5.2 Handoff for QubesOS/qubes-core-admin#1016

**Status: BLOCKED (needs a Claude Fable 5.2 writer).**
This lane fell back to `ai-gateway/gemini/gemini-4-neon` at message 102 because `anthropic/claude-fable-5-2` hit:
`The anthropic account is out of credit. Add credit to it, or choose another configured provider.`
Per the standing Gemini rule (14 Dec), Gemini did NOT write or commit any code or submitted text for PR #1016.

## What is already done
- `DECISION.md` and `PLAN.md` written by Claude Fable 5.2 (messages 1..101).
- Council round 1 (`plan`, `RCW2B-1016/round-1`) **completed** with 3 valid critiques (`openai/gpt-6.3-astra` timed out at 2400 s and was replaced by `gemini-4-carbon`):
  - `ai-gateway/gemini/gemini-4-neon`: 3 blocking points (`blocks submission`)
  - `anthropic/claude-opus-5-5`: 2 blocking points (`blocks submission`)
  - `ai-gateway/gemini/gemini-4-carbon`: 5 blocking points (`blocks submission`)
  - Record: `/srv/lanes/council/RCW2B-1016/round-1/` and `aws:/srv/qubes-lab/runs/completion-20261212/COUNCIL/RCW2B-1016/round-1/`
- Unmodified `v4.3.53` control RPM (`rpms/ctl/qubes-core-dom0-4.3.53-1.ctl.fc41.noarch.rpm`) already built and verified against stock (`logs/build/compare-stock-ctl.txt`); both `qubes-rpc/qubes.GetDate` and `qvm-tools/qvm-sync-clock` are byte-identical on `main` (`54618967`), `release4.3` (`d092db8b`), and `v4.3.53`.
- Baseline `main` (`54618967`) full unit tests (`logs/full/main.*`) and lint (`logs/lint/lint-main.txt`) already recorded.
- Worktree `wt/new1016` (branch `fix/getdate-timeout-and-singleflight` on `origin/main` `54618967`) is clean and ready for Fable 5.2.

## Exact synthesis of RCW2B-1016 round 1 for Fable 5.2 to implement

All 3 valid critics unanimously chose **Option A** (10 s timeout in `qubes-rpc/qubes.GetDate` and `qvm-tools/qvm-sync-clock` only, single commit, dropping the `/run/qubes` lock and dropping the `clockvm = dom0` `qubesadmin.klass` workaround commit — recorded in `TRACKER-NOTES.md` #3), with the following required fixes:

1. **`qubes-rpc/qubes.GetDate` (Neon NB1 + Carbon NB1):**
   - Wrap `clockvm.run_service(...)` in a `with` context manager (matching Demi Marie Obenour's `8bc809e6` in `qvm-sync-clock`) so `p.stderr` is closed cleanly and the killed child is reaped cleanly on `TimeoutExpired`:
     ```python
     CLOCKVM_TIMEOUT = 10
     ...
     with clockvm.run_service(
         "qubes.GetDate" + arg, stdout=None, stdin=subprocess.DEVNULL
     ) as p:
         try:
             p.wait(timeout=CLOCKVM_TIMEOUT)
         except subprocess.TimeoutExpired:
             p.kill()
             print("timed out waiting for the clockvm", file=sys.stderr)
             sys.exit(1)
     ```
     (Check `p.wait()` inside `except` or verify `with` reaps cleanly before `sys.exit(1)` — `sys.exit(1)` raises `SystemExit`, which runs `Popen.__exit__()` -> `self.wait()` and closes pipes! Keep double quotes matching `qubes.GetDate`.)

2. **`qvm-tools/qvm-sync-clock` (Neon B1 + Carbon B1 + Opus NB7/NB8 — CRITICAL):**
   - Do **NOT** rely on the `"Invalid date length"` branch after killing `p`! If a stalled clock qube writes 26 or 36 valid timestamp bytes and never closes stdout / never exits, `p.stdout.read(36)` or `Popen.__exit__`'s `p.wait()` blocks until the timer kills `p`, then returns those 26/36 bytes and silently sets dom0's clock to a 10-second-stale date with exit 0!
   - Keep `with p:` **inside** the timer's `try`/`finally` so BOTH `p.stdout.read(36)` AND `Popen.__exit__`'s `p.wait()` are bounded by `CLOCKVM_TIMEOUT = 10`.
   - Record a timeout flag in the timer callback (only when `p.poll() is None` before calling `p.kill()`, OR check `timed_out` set in the callback and `timer.join()` after `timer.cancel()` in `finally`), then right after `try`/`finally` check `if timed_out:` -> write an explicit timeout message to `sys.stderr` in `qvm-sync-clock`'s single-quote style (`sys.stderr.write('Timed out waiting for ClockVM {}, aborting!\n'.format(clockvm.name))`) and `sys.exit(1)` BEFORE decoding or validating `untrusted_date_out`!

3. **Unit test & packaging registration (Neon B2 + Carbon B3 + Opus NB6/NB11):**
   - Add `qubes/tests/rpc_getdate.py` with:
     - Full LGPL-2.1-or-later header including `Copyright (C) 2026 ...` (check repository convention / contributor identity).
     - `TC_00_GetDate(qubes.tests.QubesTestCase)` with `test_NNN_` method names, `black -l80` clean, `pylint` clean.
     - Include `"klass"` in `self.clockvm = mock.Mock(spec=["klass", "name", "is_running", "run_service"])` with `self.clockvm.klass = "AppVM"` (since commit 1 is dropped and `qubes.GetDate` still reads `clockvm.klass`).
     - Assert `SystemExit` with `cm.exception.code == 1`, non-empty timeout message on stderr, and `self.assertEqual(proc.returncode, -signal.SIGKILL)` (do NOT rely only on wall-clock `< 2 s`).
     - Test BOTH scripts, including a `qvm-sync-clock` test where the hung child emits 26 or 36 valid bytes and then sleeps without exiting (proving it exits 1 with timeout error and never runs `date`/`hwclock`).
     - Support fallback to installed `/etc/qubes-rpc/qubes.GetDate` and `/usr/bin/qvm-sync-clock` if source-relative path isn't present (for dom0 `qubes.tests.run`).
   - In the **same single commit**, register `"qubes.tests.rpc_getdate"` in `qubes/tests/__init__.py` (`load_tests`) AND add `%{python3_sitelib}/qubes/tests/rpc_getdate.py` in `rpm_spec/core-dom0.spec.in` (`%files`, sorted alphabetically before `rpc_import.py`).

4. **Commit message (Neon B3 + Carbon B2/NB3 + Opus NB10):**
   - Subject **<= 60 chars**, unprefixed capitalized positive-imperative sentence (no two-file comma prefix, no `"don't"` negative polarity): e.g. `Add 10s timeout for clock qube time queries` (43 chars) or `Limit time spent waiting for clock qube replies` (47 chars).
   - Body: 2–5 lines wrapped at 72 chars explaining why the timeout is needed (including that 10 s matches `qrexec-client`'s default `connection_timeout = 10` at `qubes-core-qrexec/daemon/qrexec-client.c:175`).
   - Trailer: bare `QubesOS/qubes-issues#11373` (NOT `Fixes`).

5. **Companion issue #11373 & concurrency trade-off (Opus B1 & B2 + Carbon B4 & B5):**
   - **Trade-off accuracy (Opus B1):** State clearly that Option A keeps `main`'s stock dom0 limit of ~31 concurrent calls (`1024 / 33` `xen_gntalloc` pages); only `QubesOS/qubes-core-admin-linux#253` raises that concurrency limit. Must-keep-working item 2 is therefore 30 concurrent callers on stock dom0 (not 60 without `#253`).
   - **Issue #11373 sync (Opus B2):** Flag for the judge/Opus prose step that `QubesOS/qubes-issues#11373` (no human comments) should be edited in place so its title/Expected/traces no longer prescribe the dropped `/run/qubes` lock.
   - **C0.2 / historical precedent (Opus NB1 & NB2 + Carbon NB2):** Note Marek's `c421dc2a` (2015, which previously guarded hanging `qvm-sync-clock` calls blocking vchan resources, removed in 2017 rewrite `6da06d42`); do NOT misclaim "no script in `qubes-rpc/` has a lock file" (`admin.vm.Console` uses non-blocking `flock -n`).

6. **Remaining steps for Fable 5.2:**
   - Write `/srv/lanes/council/RCW2B-1016/round-1/RESPONSES.md` and record the choice in `PR-1016/PLAN.md`.
   - Implement the single commit in `wt/new1016`, run 3-arm unit tests, full unit suite vs `logs/full/main.fails`, `black -l80`, `pylint qubes`, `pylint` on both scripts, `mypy`, and check `git cherry-pick --no-commit` onto `origin/release4.3` (`d092db8b`).
   - Run council `patch` round(s) until clean, then final `shape` round recording `git rev-parse HEAD^{tree}`.
   - Build a fresh Qubes OS 4.3.53 RPM (neutral release tag) and run a fresh 3-arm live test on bare metal (`perf2bm`/`perf3bm`) or private lab: stock -> patched -> stock again, using role-named qubes in public excerpts (zero `e2e-*` names), testing normal single/30-caller sync, `qvm-sync-clock` healthy + silent hang + 26/36-byte-then-hang, unset/stopped clock qube, and `test_210_time_sync` if feasible in a private lab; note real suspend/resume as the one untested item.
   - Write `PR-1016/FACTS.md` for the Opus prose step (PR title dropping the lock, `[bug:mid]` or re-judged `[bug:low]` aligned with `#11373`, R4.3 affected + cherry-pick status, `#253` companion link, no dropped-commit diary), `push.md`, bundle, and queue `pr-revision` (`not_before: ""`).

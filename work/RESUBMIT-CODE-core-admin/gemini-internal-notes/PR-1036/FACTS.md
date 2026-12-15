# D1 Fact List for QubesOS/qubes-core-admin#1036 (input for Opus prose step)

Internal structured fact list per `qubes-description-quality` D1. Do NOT post verbatim; an Opus 5.5 prose step writes the PR body from these facts and runs D6 / `shape_check.py`.

## Target & metadata

- PR: https://github.com/QubesOS/qubes-core-admin/pull/1036
- Branch: `faycalbaklouti:fix/firewall-expire-on-resume` (targets `main`, parent `e4f81ba169bc5cd467c26ab9cf7f2970497a07af`, merges cleanly onto current `main` `54618967`).
- Final commit: `a65a97bc186a4c1c73e7a699f2a1094789bd19c5` (unsigned; judge signs with `C639016166787AC6`).
- Final tree (`HEAD^{tree}`): `39ec465fc88a3ba39425fbffecf94f978697195c` (byte-identical to live PR head `d3b9831115ef7250acb06b605d02b08b7bd5ad29`; only the `Co-authored-by` trailer was dropped).
- Kind/priority tag: `[sec:low]` (confirmed by independent second-family review in `EXP-U27-PR-GEMINI-REVIEW`).
- Companion issue: none (self-contained PR).
- Release 4.3: affected (reproduced on `qubes-core-dom0-4.3.53-1.fc41`); commit applies cleanly onto `release4.3` (`qubes/api/internal.py` and `qubes/firewall.py` timer code are identical between v4.3.53 and `main` `e4f81ba1`).

## D1 Facts (with V = visible, F = fold, P = proof folder only)

- **[S] [V] Symptom:** After host suspend/resume (S3), a firewall qube keeps enforcing a qube's temporary firewall rule (`expire=`, set by "Allow full access for N min" in Qube Settings) past its expiration time for up to the duration the rule still had left when the system went to sleep, while `qvm-firewall list` already hides it as expired.
- **[S] [V] Security grounds (who / controls / boundary / precondition / shown):**
  - Attacker and control: software inside a qube restricted by firewall rules; it controls only its own network traffic.
  - Boundary: the qube's firewall enforced in the firewall qube; traffic reaches destinations the shown rules forbid, though Qubes' data-leaks documentation (https://doc.qubes-os.org/en/latest/user/security-in-qubes/data-leaks.html) states the firewall fully prevents unintentional leaks by non-malicious software.
  - Precondition: default Qubes OS settings; host suspends while a temporary (`expire=`) rule is active.
  - Shown: in a live Qubes OS 4.3.2 test (~4 minutes of S3 sleep), forbidden traffic reached the upstream qube for over 3 minutes after wake-up (1829 UDP + 366 TCP SYN on stock; 417 UDP + 83 TCP SYN after reverting to stock), and the rule stayed in the firewall qube's QubesDB for 191.4 s (baseline) and 187.1 s (reverted) after wake-up.
  - Why `sec:low`: the qube gets no extra total open time beyond what the user granted, only delayed past the displayed end time.
- **[C] [V] Cause:** `Firewall.save()` schedules rule expiry with `asyncio`'s `loop.call_later()`, which runs on a monotonic clock that does not advance during system suspend.
- **[W] [V] The change:** Before `internal.SuspendPost` resumes paused/suspended qubes, it checks every local non-dom0 qube and calls `vm.firewall.save()` on those that have any rule with `expire` set. `Firewall.save()` drops expired rules, fires `firewall-changed` (updating the net qube's QubesDB), and schedules the timer again for still-valid temporary rules. Failures on one qube (such as an unparsable `firewall.xml`) are logged as a warning so they cannot block resuming the other qubes.
- **[W] [V] Why this design:** Reuses `Firewall.save()` directly (zero duplicated expiry or timer logic); the `any(rule.expire ...)` check avoids rewriting `firewall.xml` and reloading QubesDB for every qube on every resume; the separate loop before the resume loop keeps the save-before-resume ordering explicit and matches the file's other per-phase loops; independent of QubesOS/qubes-core-admin#999 (either can merge first).
- **[T] [V] Verification (live 3-arm on Qubes OS 4.3.2, `qubes-core-dom0-4.3.53-1.fc41`, ~4 min S3, tcpdump upstream of firewall qube):**
  - Stock 4.3.53-1: Rule A stayed in firewall qube QubesDB 191.4 s after wake-up (nftables 191.5 s); 1829 forbidden UDP + 366 TCP SYN reached upstream; still-valid Rule B expired 132.8 s late.
  - Patched (v4.3.53 + this commit, built as RPM): Rule A left QubesDB 0.9 s after wake-up (nftables 29.6 s after wake-up in that slow nested lab; 17 UDP + 4 TCP SYN passed before nftables caught up); still-valid Rule B left QubesDB 0.0 s after its end.
  - Reverted to stock 4.3.53-1: Rule A stayed in QubesDB 187.1 s after wake-up (nftables 217.0 s); 417 forbidden UDP + 83 TCP SYN reached upstream; Rule B expired 129.1 s late.
  - Must-keep-working checks passed: still-valid temporary rule (Rule B) stayed allowed and expired on time; permanent allowed flow kept working; all qubes resumed to `Running`; a halted qube with a truncated `firewall.xml` logged only a warning and did not stop resume; normal expiry without suspend and an 82-rule client (5455-byte QubesDB update) passed (those two ran with the earlier `getattr` form of the hook).
  - Unit & CI checks on final tree `39ec465f` (Fedora 41 container): `test_002_suspend_post_expire_firewall_rules` fails on base, passes on head, fails on revert (`./run-tests qubes/tests/api_internal.py`); full suite 1073 passed vs 1072 on `main` (same 50 container-only storage/pool failures); `pylint` 10.00/10, `mypy` 0 issues, `black -l80 --check` clean.
- **[L] [V] Limits / trade-offs:**
  - Not tested on real hardware (nested lab only; real-hardware firewall-qube nftables catch-up time was not measured).
  - Wall-clock steps (e.g. NTP/clock qube jumps) are not covered; only suspend/resume is handled.
  - Side effects: `SuspendPost` now lazy-loads `firewall.xml` for halted local qubes too, and on `main` without #999 the stale pre-suspend `call_later` timer handle is not cancelled (it fires harmlessly later, matching existing `save()` behaviour).
- **[R] [V] References & proof:**
  - Proof README permalink (all raw logs, scripts, pcaps, traces): https://github.com/faycalbaklouti/qubes-os-security-lab/blob/a66993cb196b11f9a3ec3aa5b05101e267525f67/proofs/QubesOS__qubes-core-admin__expire-on-resume/README.md
  - Qubes data-leaks docs: https://doc.qubes-os.org/en/latest/user/security-in-qubes/data-leaks.html
  - Related (disjoint): QubesOS/qubes-core-admin#999.
- **[F] Folds for PR body:** Keep the existing verbatim `<details>` trace blocks (before/reverted stock S3 runs, patched S3 run, regression checks, unit/CI checks) per AGENTS.md 6a / D2.6, ensuring all numbers in visible text match the proof README (note: scrub any internal build tags like `.u27v` or `lab A/B` from visible text; keep verbatim inside folds).

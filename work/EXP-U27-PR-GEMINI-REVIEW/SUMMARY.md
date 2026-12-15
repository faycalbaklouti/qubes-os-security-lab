# EXP-U27-PR-GEMINI-REVIEW: second-model-family adversarial review of expire-on-resume PR

- Date: 2026-12-14
- Target: prepared PR to `QubesOS/qubes-core-admin` (`api/internal: drop expired firewall rules on resume [sec:low]`, commit `d66a54e6d4635a99bb9c6569f887b6e09ff10a4b` on `main` `e4f81ba169bc5cd467c26ab9cf7f2970497a07af`)
- Verdict: **`VERDICT: confirmed [sec:low]`** (see `VERDICT.md`)

## Summary of review

1. **Security grounds (`[sec:low]` confirmed):** A temporary `expire=` firewall rule ("Allow full access for N min" in Qube Settings) outliving host suspend is not a stale display bug — `qvm-firewall list` and Qube Settings evaluate wall-clock time and report the qube as locked down right after wake-up, while `sys-firewall` keeps enforcing `action=accept` because `Firewall.save()` uses `asyncio`'s monotonic `call_later()` timer. That silently breaks the documented Type 3 unintentional-leak guarantee (`data-leaks.html`) across the qube -> `sys-firewall` -> network boundary in default laptop setups. Priority `low` is well-calibrated: the window is bounded by the remaining rule duration (default <= 5 min), requires a suspend while a temporary rule is active, gives no extra total awake open time, and is not QSB material.
2. **Correctness & lifecycle paths:** `d66a54e6` applies cleanly to `origin/main`, `origin/release4.3`, and `v4.3.53`. Hooking `internal.SuspendPost` synchronously before `vm.resume()` is the right hook and ordering, covering S3 suspend, `s2idle`, `hibernate`, `hybrid-sleep`, and `suspend-then-hibernate` via `qubes-suspend.service`. Checked individual VM `pause`/`unpause` and `suspend`/`resume` (not affected: dom0 stays awake and `is_running()` stays `True`), `qvm-backup-restore` and `qvm-clone` (not affected: both save via `admin.vm.firewall.Set` -> `Firewall.save()`), `qubesd` restart / `DispVM` clone (covered by `#999`), and wall-clock steps (not covered, disclosed in PR body). No new regressions introduced; pre-existing `main` quirks (in-memory expired rules / `0001` QubesDB numbering until `#999` lands) are noted in `VERDICT.md`.
3. **Overlap with `QubesOS/qubes-core-admin#999`:** Not a duplicate. `#999` (`cbb0d313`) fixes `domain-load` (`qubesd` restart) and `Firewall.clone()`, keeps `loop.call_later()`, touches disjoint files, and fails the new unit test (`checks/build.log` arm 4). Because `d66a54e6` calls only public `Firewall.save()`, both PRs merge cleanly in either order and should remain separate.
4. **Three-arm evidence audit:** Independently recounted `arrivals.log` for all three arms (`baseline-stock-labA`, `final-patched-labB`, `final-reverted-stock-labB`) and cross-checked `tick.log`, `fwlistwatch.log`, `qdbwatch.log`, `nftwatch.log`, `L0.log`, `pcap-check.txt`, `package-swaps.txt`, `checks/build.log`, `checks/real-save-check.log`, `checks/cmp-rpm.txt`, and `checks/lint.log`. All headline numbers and claims match; nothing needs re-running.
5. **PR text:** Ready to post as judged in `JQ-EXP-U27-ver/st_01a27402/final/`. Two optional polish replacements (line 1 short-sleep phrasing and line 146 removing `u27v` from the visible fold header) are included in `VERDICT.md`.

## Files written in `/srv/qubes-lab/runs/completion-20261212/EXP-U27-PR-GEMINI-REVIEW/`

- `VERDICT.md`
- `SUMMARY.md`
- `STATUS`

Nothing was posted, pushed, commented, or mailed; no subagents were spawned; no lab VMs were started.

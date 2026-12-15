# QubesOS/qubes-core-admin#1000: rewrite required (blocked on Fable writer)

Decision: **rewrite** (owner-based conditional save on `DispVM.on_domain_create_on_disk`, synthesizing all three round-1 council critiques: GPT, Opus, Gemini 4 Carbon).

## Why rewrite (not keep)

1. Provenance rule (AGENTS.md, 14 Dec): the live PR head `50ef69c4` (`qubes/vm/dispvm.py` +9, `qubes/tests/vm/dispvm.py` +210) was written 4-7 Dec by Gemini 4 Carbon and carries a `Co-authored-by: sisyphus-dev-ai` trailer plus `Fixes:` with a colon (which `qubes-builderv2-github` `notify_issues.py:45-50` does not count as a fix).
2. Gate failure (`shape-before.txt`): `FAIL test-ratio` — 153 test code lines for 5 non-test code lines (ratio 30.6, limit 3.0), adding a new 210-line `TC_10_DispVMFirewall` class with its own store setup, QubesDB spy, and `_files_to_backup` private access despite `TC_00_DispVM` already existing.
3. Cleaner owner design identified in round-1 council (`gemini-4-carbon` Blocking 1): comparing `self.firewall` against a freshly loaded `qubes.firewall.Firewall(self)` eliminates Option A's `import os` and cross-qube `os.path.join(self.template.dir_path, self.template.firewall_conf)` duplication while preserving default disposable behaviour and leaving all 16 existing creation tests green untouched (whereas Option B broke 16 existing tests in `proto-B-unconditional/failed-ids.txt` and changed default disposable behaviour).

## Owner of the state & CG2 count

- Owner: `qubes.firewall.Firewall` owns rules, defaults, equality (`__eq__` at `qubes/firewall.py:461-464`), and disk persistence (`load()`/`save()`). `DispVM.__init__()` (`qubes/vm/dispvm.py:441`) is the only caller of `Firewall.clone()` in the repository, running before `dir_path` exists.
- Sibling hook: `QubesVM.create_on_disk()` (`qubes/vm/qubesvm.py:2691`) creates `dir_path` and fires `domain-create-on-disk`.
- CG2 count: `os.path.join(..., firewall_conf)` stays 3 places on base, 3 on head (0 added).

## What the Fable writer needs to do next

This lane fell back from `anthropic/claude-fable-5-2` to `ai-gateway/gemini/gemini-4-neon` at `out.jsonl` line 57580 (`The anthropic account is out of credit`), so under the 14 Dec rule this session did not edit submitted code or write commit messages.

A Fable 5.2 session should:
1. Check out `main` (`54618967`) in `wt-1000`.
2. In `qubes/vm/dispvm.py`: import `qubes.firewall` (no `os` import needed) and add a `domain-create-on-disk` handler `on_domain_create_on_disk(self, _event, **_kwargs) -> None` (matching `on_domain_shutdown` and `on_domain_remove_from_disk`) with a one-line docstring explaining why, saving `self.firewall` only when it differs from a freshly loaded `qubes.firewall.Firewall(self)` instance for `self`.
3. In `qubes/tests/vm/dispvm.py`: inside existing `TC_00_DispVM`, add one concise test (`test_034_...`, ~15-25 lines, zero new class, zero private attribute asserts) reusing `self._create_dispvm()` (`qubes/tests/vm/dispvm.py:932-947`) inside a patched temporary `qubes.config.qubes_base_dir`: verify that a disposable created from a disposable template with a custom `drop` rule persists those rules so a fresh `qubes.firewall.Firewall(dispvm)` matches after creation, and that a disposable from a template with default rules creates no `firewall.xml`.
4. Author one clean unsigned commit (`faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>`, no `Co-authored-by` trailer): unprefixed imperative subject (`<= 60` chars, naming "inherited firewall rules" rather than "the firewall" and avoiding bare "template" for disposable template), concise 2-8 line body wrapped at 72, ending with space-separated `Fixes QubesOS/qubes-issues#11318`.
5. Run 3-arm unit tests (`tools/arms.sh`), full CI (`tools/ci-run.sh` vs `ci/main` — confirming all 16 creation tests stay green and 0 new failures), `local_shape.py` (confirm 0 FAIL / 0 WARN), `release4.3` cherry-pick check, and a fresh 3-arm live Qubes OS 4.3.2 RPM proof (stock, patched, reverted, plus must-keep-working checks: default disposable template creates no `firewall.xml` and keeps network access; named disposable and disposable from `qvm-run --dispvm` both keep `drop` across `qubesd` restart; backup + restore followed by `qubesd` restart (or restoring template + named disposable together) keeps `drop`; observe and record removing a disposable before an inherited `expire=` rule lapses without expanding PR scope). `perf3bm` or `e2e1-lab2-dom0` under `flock /root/e2e/LOCK` can host this run.
6. Run council `--kind patch` until clean, then `--kind shape` on the exact final `HEAD^{tree}`, write `FACTS.md` and `push.md`, bundle the branch, and queue the judge item (`not_before`: now).

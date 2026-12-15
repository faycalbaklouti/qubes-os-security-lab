# QubesOS/qubes-core-admin#1029: rewrite required (blocked on Fable writer)

Decision: **rewrite** (amended Option B from `PLAN.md`, synthesizing all three round-1 council critiques: GPT, Gemini, Opus).

## Why rewrite (not keep)

1. Authorship & rules (14 Dec): current head `639dab77` was written by Opus 5.5 (`IF10-6829-REWORK`) on an older base (`d6f47cb4`, 11 commits behind `main` `54618967`).
2. Gate failures on current head (`shape-before.txt`):
   - `FAIL test-ratio`: 98 test code lines for 20 non-test code lines (ratio 4.9, limit 3.0).
   - `WARN size`: 54 changed non-test code lines (limit 30), driven by moving 12 untouched lines of the existing stopped-netvm check.
   - `WARN test-copy`: three 5-line test blocks repeated 3-4 times.
   - `WARN same-stmt`: duplicated `if hasattr(vm, "netvm") and vm.property_is_default("netvm"):` filter in `qubes/app.py`.
3. Bug found in round-1 council (Gemini Blocking 3): `qubes/vm/qubesvm.py:1144` reads `self.app.vmm.xs` without checking `self.app.vmm.is_xen`, and `VMMConnection.xs` (`qubes/app.py:242`) raises `AttributeError` when `not is_xen` (non-Xen VMMs). The current head lacks an `is_xen` guard.

## Owner of the state & CG2 count

- Owner: `NetVMMixin.on_property_pre_set_netvm()` (`qubes/vm/mix/net.py:597`) is reached by all four netvm-change callers: direct set, `on_property_pre_reset_netvm()`, `Qubes.on_property_pre_set_default_netvm()`, and `apply_deferred_netvm()` (`qubes/vm/mix/net.py:375`, which passes `newvalue=self.netvm`).
- Why not `_setter_default_netvm()` (`qubes/app.py:989-1008`): it returns early when `value is None` and is never called on `del app.default_netvm`.
- Why pass 1 in `on_property_pre_set_default_netvm()` needs only the new emulated-NIC check: the existing `QubesVMNotStartedError` check depends only on `newvalue.is_running()` and therefore fails on the first running qube before anything is detached.
- Why call the new check *before* the existing stopped-target check inside `on_property_pre_set_netvm()`: zero untouched lines are moved, and both direct `vm.netvm = stopped_netvm` and `app.default_netvm = stopped_netvm` raise `QubesVMNotHaltedError` first (reconciling error precedence).
- CG2 count: `hasattr(vm, "netvm") and vm.property_is_default("netvm")` stays at 2 places on base, 2 on head (collected once into a local list inside `on_property_pre_set_default_netvm()`).

## What the Fable writer needs to do next

This lane fell back from `anthropic/claude-fable-5-2` to `ai-gateway/gemini/gemini-4-neon` at `out.jsonl` line 57580 (`The anthropic account is out of credit`), so under the 14 Dec rule this session did not edit submitted code or write commit messages.

A Fable 5.2 session should:
1. Check out `main` (`54618967`) in `wt-1029`.
2. In `qubes/vm/mix/net.py`: add one narrowly named helper method on `NetVMMixin` (e.g. `check_emulated_nic_netvm_change(self, newvalue)`) checking in order: `newvalue != self.netvm`, `self.app.vmm.is_xen`, `self.stubdom_xid != -1`, and non-empty `self.app.vmm.xs.ls("", "/local/domain/{}/device/vif".format(stubdom_xid))`; raise `qubes.exc.QubesVMNotHaltedError` with a tight message saying the qube must be shut down before changing its netvm because its emulated network card would stay connected to the old netvm (no "running ... until it is shut down" redundancy). Call it at the top of `on_property_pre_set_netvm()` before the untouched stopped-netvm check.
3. In `qubes/app.py`: inside `on_property_pre_set_default_netvm()`, build the list of qubes matching `hasattr(vm, "netvm") and vm.property_is_default("netvm")` once, validate all of them with the new helper in pass 1, then run the existing `fire_event` loop over that same list in pass 2. Leave `on_property_set_default_netvm()` untouched.
4. Tests (target `<= 60` total added test code lines, zero `WARN test-copy`, `FAIL test-ratio` resolved):
   - In `qubes/tests/vm/mix/net.py` (`TC_00_NetVMMixin`), place `test_147_netvm_change_emulated_nic` **after** `test_146_netvm_defer`, reusing `self.get_vm(virt_mode="hvm")` and `self.setup_netvms(vm)`: verify refusal (`QubesVMNotHaltedError`, no detach/attach, `netvm` unchanged) when changing to `netvm2` and to `None` while stubdomain vif exists, verify setting the same `netvm` (`netvm1`) still succeeds, and verify changing succeeds once `xs.ls` returns empty. Do not assert exact `xs.read` mock calls.
   - In `qubes/tests/app.py` (`TC_90_Qubes`), place `test_210_default_netvm_change_emulated_nic` after `test_209_default_netvm_reset`, reusing `self.appvm_alt` (`test-alt-dvm`, sorts first) and `self.appvm` (`test-dvm`, set `virt_mode="hvm"`) from `setUp`, configuring `VMMConnection.is_xen` in the mock: verify both `self.app.default_netvm = netvm2` and `del self.app.default_netvm` raise `QubesVMNotHaltedError` without detaching `self.appvm_alt` or changing `default_netvm`, and verify changing succeeds when `xs.ls` returns empty.
5. Author one clean unsigned commit (`faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>`, no trailer): unprefixed imperative subject (`<= 60` chars, naming the stubdomain vif), 2-8 line body wrapped at 72 covering the stubdomain vif cause, why xenstore rather than `virt_mode`, the `default_netvm` pre-check, the MiniOS stubdomain fail-closed note, and avoiding any claim that Windows+QWT keeps switching; end with bare `QubesOS/qubes-issues#6829`.
6. Run 3-arm unit tests (`tools/arms.sh`), full CI (`tools/ci-run.sh` vs `ci/main`), `local_shape.py` (confirm 0 FAIL and 0 `same-stmt` / `test-copy` / `size` WARN), `release4.3` cherry-pick check, and rebuild/re-run the live Qubes OS 4.3.2 RPM proof (stock, patched, reverted, plus `must-keep-working.md` — `e2e1-lab2-dom0` is free with no other lane's running qubes under `flock /root/e2e/LOCK`, or a private lab once capacity opens).
7. Run council `--kind patch` until clean, then `--kind shape` on the exact final `HEAD^{tree}`, write `FACTS.md` and `push.md`, bundle the branch, and queue the judge item (`not_before`: now).

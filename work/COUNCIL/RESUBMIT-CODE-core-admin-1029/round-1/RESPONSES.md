# Responses to council round 1 (plan), QubesOS/qubes-core-admin#1029

Written by the code author, anthropic/claude-fable-5-2, 14 Dec 2026 (session 3). An earlier RESPONSES.md for this round was written by ai-gateway/gemini/gemini-4-neon while the lane ran on the availability fallback; it was withdrawn (lane dir, `gemini-internal-notes/`) and is not used here.

## Decision

Option B with the critics' corrections. The new check is one method of `NetVMMixin`, `check_emulated_nic_netvm_change()`, named for the one thing it checks. `on_property_pre_set_netvm()` calls it first; the existing check for a stopped target is not moved. `Qubes.on_property_pre_set_default_netvm()` collects the qubes on the default netvm once, calls the method for each, then fires the existing event for each.

Why B and not A: no maintainer comment chooses between them. B adds lines and moves none in `qubes/vm/mix/net.py`, and the stopgap can be removed later by deleting the method and its two calls. This is a stopgap by the maintainers' own words: marmarek expects the real cause in libxl or the stubdomain (https://github.com/QubesOS/qubes-issues/issues/10459#issuecomment-3649631895), andrewdavidwong asked for a refusal "as a temporary measure" (https://github.com/QubesOS/qubes-issues/issues/10459#issuecomment-3746907171).

## openai/gpt-6.3-astra

- BLOCKING 1, the default-netvm filter written a third time: accepted. The handler builds the list once. CG2 count for `hasattr(vm, "netvm") and vm.property_is_default("netvm")`: 2 places on base, 2 on head.
- BLOCKING 2, keep the test of a refused `default_netvm` reset: accepted. `test_210_default_netvm_change_emulated_nic` checks both `default_netvm = None` and `del default_netvm`: refused, nothing detached, the default unchanged.
- NON-BLOCKING, the name promises more than B checks: accepted, see the decision.
- NON-BLOCKING, the same-value case and the place before the deferred bookkeeping: accepted. `newvalue != self.netvm` is the first condition, and the call is the handler's first statement.
- NON-BLOCKING, the refusal says how to proceed: accepted. `QubesVMNotHaltedError`: "Cannot change netvm of <qube> until it is shut down: its emulated network card would stay connected to the old netvm".
- NON-BLOCKING, a meaningful order in the default test and the real property assignment: accepted, and checked with a fourth arm: the head with only `qubes/app.py` reverted fails `test_210` with "Expected 'detach_network' to not have been called. Called 2 times." (`PR-1029/unit-arms/arm4-no-prepass/`).
- NON-BLOCKING, verify the new tree: accepted. Unit arms and CI on `main` 54618967 are done; the installed-package run with the Linux HVM reproducer and the must-keep-working list is repeated.
- NON-BLOCKING, wording (four points): accepted. The subject is `Refuse netvm change while the stubdomain has a vif`. My notes say "the check refuses the change while the stubdomain has a vif" and don't claim that the vif proves the card is in use. Marek's two comments are linked separately in FACTS.md.

## anthropic/claude-opus-5-5

- BLOCKING, the test of the same-value exemption was dropped: accepted. `test_147_netvm_change_emulated_nic` sets the netvm the qube already has and expects no refusal. `apply_deferred_netvm()` fires the pre-set event with `newvalue=self.netvm` (`qubes/vm/mix/net.py:355-376`), so unpausing depends on it.
- NON-BLOCKING, no early return, `!= -1`: accepted in part. The method is one condition and uses `!= -1`. It still tests `offline_mode` and `is_xen` before `stubdom_xid`: `VMMConnection.is_xen` raises in offline mode (`qubes/app.py:231-234` calls `init_vmm_connection()`), the existing tests `test_208` and `test_209` patch `is_running()` to true on an offline connection, and `VMMConnection.xs` raises `AttributeError` off Xen (`qubes/app.py:236-246`).
- NON-BLOCKING, the name, and why the first pass needs only the new check: accepted. The check for a stopped target depends only on the new netvm, so it fails at the first running qube, before anything is detached.
- NON-BLOCKING, collect the list once: accepted.
- NON-BLOCKING, why not `_setter_default_netvm()`: it returns early for `None` and a reset never calls it (`qubes/app.py:989-1008`). Recorded in DECISION.md.
- NON-BLOCKING, the MiniOS stubdomain in the commit body: rejected for the commit body, accepted for FACTS.md. It was not run. That such a stubdomain keeps its vif is an expectation from reading, and a commit message stays in history. FACTS.md lists it as a limit with that status, so the PR text can say it.
- NON-BLOCKING, no claim that Windows with QWT keeps switching: accepted. The commit says "an HVM whose PV drivers unplugged the card".
- NON-BLOCKING, test placement and no assertion on the exact xenstore reads: accepted.
- NON-BLOCKING, the content of the commit body: accepted, 8 lines.

## ai-gateway/gemini/gemini-4-neon

- BLOCKING 1, validation split under a misleading name, and a different first error for a direct and a default change: accepted by the second way the critic names. The method has a specific name and runs before the check for a stopped target, so both paths raise the same error first. No line of `qubes/vm/mix/net.py` is moved.
- BLOCKING 2, the duplicated filter loop: accepted.
- BLOCKING 3, no `is_xen` test before `stubdom_xid` and `xs`: accepted and verified (`qubes/app.py:236-246`, `qubes/vm/qubesvm.py:1141`).
- BLOCKING 4, the dropped tests: accepted, both are back.
- BLOCKING 5, rebase, CI and live verification: accepted.
- NON-BLOCKING, reuse the fixture's qubes, test order: accepted. `test_210` makes the fixture's `test-dvm` the HVM; the fixture's other qubes on the default netvm are the ones that must stay attached. `test_147` comes after `test_146`.
- NON-BLOCKING, order of the conditions and `!=`: accepted.
- NON-BLOCKING, `apply_deferred_netvm()` as the fourth caller: accepted.
- NON-BLOCKING, commit body and error message: accepted.
- NON-BLOCKING, the two trade-offs: accepted, in FACTS.md.

## Sizes

`git diff --shortstat` against the base: 169 insertions, 12 deletions (PR head 639dab77) before; 102 insertions, 12 deletions after. Non-test: 55 changed lines; 31 of them are the existing loop of `on_property_pre_set_default_netvm()` re-indented because the list is built once (without whitespace changes: 9 added, 2 removed there). Test code: 98 lines before, 42 after.

# Plan: revise QubesOS/qubes-core-admin#1029 as its code author

## Problem

Changing the net qube of a running HVM whose guest uses its emulated network card does not move its traffic: the device-model stubdomain's network interface, which backs that card, stays on the old net qube, even when netvm is set to none, while `qvm-prefs` shows the new value. User reports: QubesOS/qubes-issues#6829 (open, labelled `security`) and its duplicate #10459 with the maintainers' discussion. The PR refuses such a change until the qube is shut down; it has no review.

The current head (639dab77, written 13 Dec by Opus 5.5) has 54 changed non-test lines and 98 test code lines for 20 code lines. Our gate fails it on the test ratio (4.9, limit 3) and warns on size (limit 30), on three test blocks written three or four times, and on a filter line written a third time in `qubes/app.py`.

## Owner of the state

`NetVMMixin.on_property_pre_set_netvm()` (`qubes/vm/mix/net.py:597`, "Run sanity checks before setting a new NetVM") runs for every way netvm changes: a set, a reset (`on_property_pre_reset_netvm()` fires `property-pre-set:netvm`) and a `default_netvm` change (`Qubes.on_property_pre_set_default_netvm()` fires it on each qube that uses the default). Existing helpers: `QubesVM.stubdom_xid` (`qubes/vm/qubesvm.py:1129`, -1 unless a running HVM has a stubdomain) and `self.app.vmm.xs` (used in `qubesvm.py` and `ext/pci.py`).

Places this patch will change: that handler, one new method beside it, and the `default_netvm` handler in `qubes/app.py`.

## Options

A. Keep the head. A new `check_netvm_change()` takes over the existing "new netvm is halted" check (12 lines moved) and adds the stubdomain check; the netvm handler calls it, and the `default_netvm` handler calls it for every qube in a first pass. Tests: 127 lines, two tests with seven subtests.

B. The same design without moving code. The existing check stays where it is. `check_netvm_change()` holds only the new check, and the handler calls it right after the existing one. The first pass in `qubes/app.py` stays as in A (5 lines). Tests, one per behaviour, in the existing classes with their fixtures: in `TC_00_NetVMMixin`, a running HVM whose stubdomain has a vif is refused for another netvm and for none, nothing is detached, and the change goes through once xenstore shows no vif; in `TC_90_Qubes`, a qube that refuses makes a `default_netvm` change fail before the first qube is detached. About 50 lines.
- For: about 29 changed non-test lines and none moved, so the diff shows only the new behaviour.
- Against: the two checks sit in two places, the handler and the method it calls.

C. Only the per-qube check, no first pass in `qubes/app.py`.
- Against: reproduced on the built package in the earlier run: a refused `default_netvm` change leaves the qubes handled before the refusing one detached while their netvm still shows the old value (`logs/default-held/dom0.log` in the published proof).

D. Decide by `virt_mode == "hvm"` or the `os` feature instead of xenstore.
- Against: refuses HVMs whose PV driver unplugged the emulated card, which switch net qubes correctly today, and misses nothing that xenstore doesn't show.

## What the maintainers would prefer: B

- andrewdavidwong, #10459, 13 Jan 2026: "As a temporary measure, attempting to changing the NetVM of a running Windows qube should fail with an error message saying that the qube must be shut down before the NetVM can be changed" (https://github.com/QubesOS/qubes-issues/issues/10459#issuecomment-3746907171).
- ben-grande, #10459, 15 Jan 2026: "checking for HVM virt_mode is not enough reason to enable the warning sign" (https://github.com/QubesOS/qubes-issues/issues/10459#issuecomment-3755129181). The stubdomain's vif in xenstore tells affected qubes from the others, which rules out D.
- marmarek, #10459, 13 Dec 2025 and 7 Jan 2026: the real fix belongs in libxl and the stubdomain and he would likely write it; a Linux reproducer with `module_blacklist=xen-netfront` would help (https://github.com/QubesOS/qubes-issues/issues/10459#issuecomment-3649631895). So this stays a stopgap that does not close #6829, and the proof uses that reproducer.
- No maintainer has commented on A against B. Choosing B is my reading of the repository guide (median commit 5 non-test lines, p90 83) and of our own limits (30 changed non-test lines, three test lines per code line).

## Commit

One commit that replaces the PR's single commit. Subject as an unprefixed sentence, as maintainers write them here ("Fix deferred netvm detachment", "Redo netvm setup after unpause"): `Refuse netvm change while an HVM uses its emulated NIC`. Body of at most ten lines, then a bare `QubesOS/qubes-issues#6829` line (related, not fixed). No trailer.

## Decision

Recorded 14 Dec 2026 by the code author (anthropic/claude-fable-5-2) after council round 1 (plan); every point is answered in `COUNCIL/RESUBMIT-CODE-core-admin-1029/round-1/RESPONSES.md`.

Option B with the critics' corrections:
- The new method holds only the new check and is named for it: `NetVMMixin.check_emulated_nic_netvm_change(newvalue)`. The existing check for a stopped target stays where it is.
- `on_property_pre_set_netvm()` calls it first, so a direct change and a `default_netvm` change raise the same error first.
- `Qubes.on_property_pre_set_default_netvm()` builds the list of qubes on the default netvm once, calls the method for each, then fires the existing event for each. The filter line is not written a third time.
- The condition also tests `offline_mode` and `is_xen` before it touches `stubdom_xid` and xenstore.
- Two tests, in the existing classes: `test_147_netvm_change_emulated_nic` (refused for another netvm and for none, nothing detached, the same netvm accepted, accepted once the vif is gone) and `test_210_default_netvm_change_emulated_nic` (set to none and reset both refused before any qube is detached).
- Subject `Refuse netvm change while the stubdomain has a vif`, a bare `QubesOS/qubes-issues#6829` line, no trailer.

No maintainer comment chooses between A and B. B adds lines and moves none in `qubes/vm/mix/net.py`, and a stopgap is easier to remove that way.

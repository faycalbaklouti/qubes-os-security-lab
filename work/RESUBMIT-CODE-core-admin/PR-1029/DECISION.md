# QubesOS/qubes-core-admin#1029: rewrite

Decision by the code author, Claude Fable 5.2, 14 Dec 2026. The design, `qubes/app.py` and the first form of the check and tests were written in session 3 (commit 82123393, 16:11 UTC, on Fable). Claude Opus 5.5 then changed the check, the tests and the commit message while the session ran on a fallback (17:03 to 18:51 UTC). Session 4 read the result against `qubes/vm/mix/net.py`, `qubes/app.py` and `qubes/vm/qubesvm.py`, wrote the check and the commit message again, kept the test changes after reading them, and wrote this note. A DECISION.md written by Opus at 17:32 UTC, and an earlier one by a Gemini model, are not used.

## State read on 14 Dec 2026, 19:03 UTC

Open, head 639dab77, one commit on `main` e4f81ba1, +169 -12 in four files. No review and no comment by a person, only the codecov bot. The issue is user-reported: QubesOS/qubes-issues#6829 (open, labelled `security` by the maintainers) and its duplicate #10459 with the maintainers' discussion.

## Why rewrite

- The head was written by Claude Opus 5.5 on 13 Dec (lanes IF10 and IF10-6829-REWORK, every step on Opus). Since 14 Dec submitted code is Fable's.
- Our gate fails the head: 98 test code lines for 20 non-test code lines (4.9 to 1, limit 3). It also warns on size (54 changed non-test lines), on three test blocks written three or four times, and on a filter line written a third time in `qubes/app.py`.
- The head moves the existing "new netvm is halted" check into a new method. That is 12 moved lines a stopgap doesn't need.

## The owner note (qubes-code-quality C1.2)

1. Owner: `NetVMMixin.on_property_pre_set_netvm()` ("Run sanity checks before setting a new NetVM"). It runs for every way netvm changes: a set, a reset (`on_property_pre_reset_netvm()` fires `property-pre-set:netvm`) and a `default_netvm` change (`Qubes.on_property_pre_set_default_netvm()` fires it on each qube that uses the default).
2. Reused: `QubesVM.is_running()`, `QubesVM.stubdom_xid` and `self.app.vmm.xs`, as `stubdom_uuid` and `start_time` in `qubes/vm/qubesvm.py` use them. `qubes.exc.QubesVMNotHaltedError` for the refusal. In the tests the fixtures of `TC_00_NetVMMixin` (`get_vm()`, `setup_netvms()`) and of `TC_90_Qubes`.
3. Siblings: the existing check in the same handler refuses a change to a stopped net qube with `not offline_mode and self.is_running() and not newvalue.is_running()`. It refuses for every running qube alike, so a `default_netvm` change never got past the first running qube. The new check refuses per qube, so the `default_netvm` handler has to ask every qube before it lets the first one detach.
4. Places this patch changes: one new method beside the handler, one call in the handler, and the `default_netvm` handler in `qubes/app.py`. Two tests, one in each existing class.

Counts for C3.7: the filter `hasattr(vm, "netvm") and vm.property_is_default("netvm")`, 2 places on the base, 2 on the head (the old head had 3). The `fire_event("property-pre-set:netvm", ...)` call, 2 on the base, 2 on the head; the diff re-indents one of them, which is the gate's `prod-copy` warning.

## The change

`NetVMMixin.check_emulated_nic_netvm_change(newvalue)` raises `QubesVMNotHaltedError` when the netvm would change, the qube is running, it has a stubdomain, and that stubdomain has a network interface in xenstore. The handler calls it first. `Qubes.on_property_pre_set_default_netvm()` builds the list of qubes on the default once, calls the check for each, and only then fires the existing event for each.

Why xenstore and not `virt_mode` or the `os` feature: an HVM whose PV driver has unplugged the emulated card switches correctly today, and ben-grande wrote on #10459 that "checking for HVM virt_mode is not enough reason". The stubdomain's interface is what tells the two apart.

## What the first live run changed in this decision

Opus's form of the check read `self.app.vmm.is_xen`. That attribute exists on `main` and not on `release4.3`. The package built from it (release4.3 plus the commit) raised `AttributeError` on every netvm change of a running qube, for PV and PVH qubes too; qubesd's journal has 11 of them. Unit tests and CI on `main` can't see that.

So the check reads neither `is_xen` nor `offline_mode` now. Both were there for states only tests create: `is_running()` is already false in offline mode, and the other xenstore readers in `qubes/vm/qubesvm.py` don't ask `is_xen` either. The `is_running()` condition stays, for the reason the round-2 critic gave: `stubdom_xid` returns its cached value before it looks at the running state. The condition has the form of the check below it.

## Sizes

`git diff --shortstat` against the base: 169 insertions and 12 deletions before, 109 insertions and 12 deletions after. Non-test: `qubes/vm/mix/net.py` +23, `qubes/app.py` +19 -12, of which 31 lines are the existing loop body re-indented (`git diff -w` shows 9 added and 2 removed). That re-indent is the gate's `size` warning; the alternative writes the filter a third time.

## What round 3 changed

Patch round 3 judged commit 7dfe222f, tree fdbe8d38, and had no blocking point. Both of its critics named one test line and one sentence of the commit message, and I changed both. The unplugged-card step of `test_147` now gives the stubdomain an empty `device/vif` directory, which is what the Linux stubdomain leaves (`rootfs/qemu-ifdown` in qubes-vmm-xen-stubdom-linux, and the live log). The message now says that the Linux stubdomain removes its vif, where it said that any HVM with unplugging PV drivers can switch.

The commit that ships is bb91b99f, tree 655b64f8. `qubes/app.py` and `qubes/vm/mix/net.py` are the same git blobs as in fdbe8d38 (ee5cacdc and c15c49d9).

## Verification

- Unit arms on 655b64f8: both new tests fail on the base with only the test files added, pass on the commit, fail with the two non-test files reverted. With only `qubes/app.py` reverted, `test_210` fails because `detach_network` was called. Without the `is_running()` condition, `test_147` fails. With `is not None` in place of the truth test, `test_147` fails at the unplugged-card step (`unit-arms-655b64f8/`).
- The repository's CI commands on 655b64f8 in a Fedora 41 container: 1074 passed against 1072 on `main`; the same 50 failing or erroring test ids as `main`; pylint 10.00/10; mypy clean; black unchanged (`ci-655b64f8/`).
- Live, second run, on a standing nested Qubes OS 4.3.2 lab, with the package built from fdbe8d38, which has the same two non-test files: the issue's scenario with the signed 4.3.55-1, the patched package and the signed one again; the must-keep-working list with the patched package; no unhandled exception in qubesd's journal in any step. The table is in `COUNCIL/RESUBMIT-CODE-core-admin-1029/round-2/RESPONSES.md`, the proof folder is `proof-for-publish/QubesOS__qubes-core-admin__1029-r2/`. The run was not repeated for a test line and a sentence.
- The commit merges into `main` a9419362 without conflict and its two test modules pass on the merged tree (`merge-check/`). It cherry-picks onto `release4.3` d092db8b without conflict, with the same added and removed non-test lines as the cherry-pick in the tested package.

## Council

Plan round 1 (blocking, 8 points, answered), patch round 2 (2 blocking points, answered), patch round 3 (clean; its two valid critiques are both from Gemini models, because the GPT and Opus critics ended with provider errors), then shape round 4 on tree 655b64f8, commit bb91b99f (clean, three `ship`: GPT 6.3 Astra, Gemini 4 Neon, Claude Opus 5.5). Record: `COUNCIL/RESUBMIT-CODE-core-admin-1029/`.

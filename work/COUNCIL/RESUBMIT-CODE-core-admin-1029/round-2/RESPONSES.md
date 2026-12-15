# Responses to council round 2 (patch), QubesOS/qubes-core-admin#1029

Round 2 reviewed commit 82123393 (tree 52acc6d7). RESULT: blocking, two points. Written 14 Dec 2026 by the code author, Claude Fable 5.2 (session 4, checked in the session transcript). It replaces the answers Claude Opus 5.5 wrote here at 17:09 UTC while the session ran on a fallback model. Opus had also changed the check, the tests and the commit message (commits 6af5c9c9 to 83c9ed40, tree 9be041c0). I wrote the check and the commit message again and kept, after reading them, the test changes that the critics asked for. Commit now: 7dfe222f, tree fdbe8d38.

## What the first live run showed, and what changed because of it

The package built from tree 9be041c0 was installed on a Qubes OS 4.3.2 lab (release4.3, version 4.3.55, plus the commit). Every netvm change of a running qube then failed, for PV and PVH qubes too, with `Failed to access 'netvm' property`. qubesd's journal has the reason:

```
File "/usr/lib/python3.13/site-packages/qubes/vm/mix/net.py", line 611, in check_emulated_nic_netvm_change
    or not self.app.vmm.is_xen
AttributeError: 'VMMConnection' object has no attribute 'is_xen'
```

`VMMConnection.is_xen` exists on `main` and not on `release4.3`, so the unit tests and CI on `main` could not see it. The "refusal" of that run was this crash. Its logs are kept as a failed run and are not evidence for the change.

The check no longer reads `is_xen` or `offline_mode`:

```python
        if (
            newvalue != self.netvm
            and self.is_running()
            and self.stubdom_xid != -1
            and self.app.vmm.xs.ls(
                "", "/local/domain/{}/device/vif".format(self.stubdom_xid)
            )
        ):
            raise qubes.exc.QubesVMNotHaltedError(
```

`is_running()` is already false in offline mode, and `stubdom_xid` and the other xenstore readers in `qubes/vm/qubesvm.py` (`stubdom_uuid`, `start_time`) read `vmm.xs` after `is_running()` without asking `is_xen`. The condition has the form of the check below it in the same handler.

The second live run used the package built from tree fdbe8d38 (sha256 f14946f4, `qubes/vm/mix/net.py` a4508676), with the signed 4.3.55-1 before and after:

| | signed 4.3.55-1 | with this commit | signed 4.3.55-1 again |
|---|---|---|---|
| running HVM on its emulated card, netvm changed to another net qube | exit 0; its packets keep arriving in the old net qube (19 in 20 s), 0 in the new | refused with the new message, exit 1; netvm unchanged | exit 0; 17 in the old, 0 in the new |
| the same, netvm set to none | exit 0; 19 packets in the old net qube | refused, exit 1 | exit 0; 19 in the old |
| the same change with the HVM halted, then started | 19 in the new, 0 in the old | 19 in the new, 0 in the old | 20 in the new, 0 in the old |
| `default_netvm` changed while that HVM and three PV or PVH qubes use it | exit 0; the three move, the HVM's packets stay in the old (19) | refused, exit 1; `default_netvm` unchanged, all four keep their traffic | exit 0; as with the first signed run |
| `default_netvm` reset in the same state | exit 0; the HVM's packets stay in the old (19) with netvm none | refused, exit 1 | exit 0; 19 in the old |
| running PV, PVH and HVM with a PV network driver: change, none, back | not run in this arm | all exit 0; packets follow (15, 0, 15 of 15 s) | not run in this arm |
| `default_netvm` changed and changed back with PV, PVH and PV-driver HVM qubes running | not run in this arm | exit 0 both ways; packets follow | not run in this arm |
| the HVM on its emulated card: set the netvm it already has, reset netvm to the default | not run in this arm | exit 0, exit 0 | not run in this arm |
| "unhandled exception" lines in qubesd's journal during the arm | 0 | 0 | 0 |

## ai-gateway/gemini/gemini-4-neon

- BLOCKING, no running-state check, so a stale cached `stubdom_xid` can refuse a change on a qube that has stopped: accepted, fixed in the check itself. The condition tests `self.is_running()`, as the neighbouring check for a stopped target does. `test_147` changes the netvm after the qube stopped, with the stubdomain id cached and xenstore still listing the vif; the arm without that condition fails it with `QubesVMNotHaltedError` (`PR-1029/unit-arms-fdbe8d38/arm5-no-running-check/`).
- NON-BLOCKING, read `stubdom_xid` once: rejected. The second read returns the value the first one cached, and one condition reads like the check below it.
- NON-BLOCKING, set `is_xen` explicitly in both tests: not needed any more, the check doesn't read it. The mocks keep `offline_mode=False`, which `QubesVM.libvirt_domain` needs to return a domain for `xid`.
- NON-BLOCKING, the commit message (S6, "ask for a shutdown", W7, the scope of the `default_netvm` sentence): the message is written again, see below.

## anthropic/claude-opus-5-5

- BLOCKING, the live run on this tree is missing: accepted, and it mattered. See above: the first run failed, the check changed, the second run passed on the final tree.
- NON-BLOCKING, the `offline_mode` and `is_xen` guards protect only against states that tests create, "drop the two vmm guards": accepted, both are gone. With them gone, `test_208` and `test_209` still pass (full CI: the same 50 failing ids as `main`).
- NON-BLOCKING, "Xenstore shows it" (W7, T2), open with the symptom (T1), say when the stopgap can go: all three in the new message.
- NON-BLOCKING, the docstring overclaims for the MiniOS stubdomain: accepted, "The Linux stubdomain removes it ..." (qubes-vmm-xen-stubdom-linux 33cfacfd, `rootfs/qemu-ifdown`).
- NON-BLOCKING, `xs.ls` answers every path (C4.5): accepted. Only `/local/domain/5/device/vif` lists the interface in both tests.
- NON-BLOCKING, the mock returns `str` where xenstore returns bytes: accepted, `b"5"`.
- NON-BLOCKING, the comment in `test_210` sits above the wrong line: accepted, it sits on the assertion it explains.
- NON-BLOCKING, the check runs twice per qube on a `default_netvm` change: known and kept. It costs one xenstore read per running HVM, and avoiding it needs a flag or a second entry point.
- NON-BLOCKING, the PR text should lead its verification with the Linux reproducer marmarek asked for: noted in FACTS.md.

## openai/gpt-6.3-astra

- NON-BLOCKING, build the list and validate in one loop: rejected. It saves one pass over a short list and mixes collecting with refusing. The separate pass reads as what it does: refuse before the first qube is detached.
- NON-BLOCKING, keep the owner, the method name, the xenstore test, the error and both tests: kept. The two vmm guards it also listed are gone for the reason above.
- NON-BLOCKING, make `xs.ls` path-specific in `test_147`: done in both tests.
- NON-BLOCKING, the four wording points on the commit body: taken in substance, see below.
- NON-BLOCKING, keep the subject, the stopgap, one commit, the bare issue line: kept.
- NON-BLOCKING, installed-package verification before pushing: done, see above.

## Commit message now

```
Refuse netvm change while the stubdomain has a vif

A running HVM keeps using its old net qube after a netvm change if
the guest uses the emulated network card, even when the new value is
none. The stubdomain backs that card with a vif of its own, and the
change moves only the guest's vif.

Until the toolstack moves the stubdomain's vif too, refuse the change
while that vif exists. The error says to shut the qube down first.
The check reads xenstore, so an HVM whose PV drivers have unplugged
the card can still switch while running. A default_netvm change
checks every qube that uses the default before it detaches any.

QubesOS/qubes-issues#6829
```

`style-check --kind commit-msg --repo QubesOS/qubes-core-admin`: 0 failures, 0 warnings.

## Sizes and checks on tree fdbe8d38

`git diff --shortstat` against `main`: 102 insertions and 12 deletions at round 2 (169 and 12 on the PR's head), 109 insertions and 12 deletions now. The 7 added lines are the round's blocking point and the test points: the `is_running()` condition (1), its step in `test_147` (4) and the path-specific xenstore mocks (2).

Unit arms: both new tests fail on the base with only the test files added, pass on the commit, fail with `qubes/app.py` and `qubes/vm/mix/net.py` reverted. With only `qubes/app.py` reverted `test_210` fails ("Expected 'detach_network' to not have been called. Called 2 times."). Without the `is_running()` condition `test_147` fails (`PR-1029/unit-arms-fdbe8d38/`). The repository's CI commands: 1074 passed against 1072 on `main`, the same 50 failing or erroring test ids as `main`, pylint 10.00/10, mypy clean, black unchanged (`PR-1029/ci-fdbe8d38/`). The commit cherry-picks onto `release4.3` without conflict.

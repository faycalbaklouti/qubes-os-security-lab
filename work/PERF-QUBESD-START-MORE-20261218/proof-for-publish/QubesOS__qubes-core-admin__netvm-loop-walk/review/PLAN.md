# PLAN: check for netvm loops by walking up the netvm chain (QubesOS/qubes-core-admin)

Answers ben-grande on #1046 (18 Dec 10:14 UTC): "Find other such cases that could speed up qubesd start and add them
to separate PRs. Even if the mehtod is not slow, also consider that it may be called several times".

## Problem
At load, NetVMMixin.on_domain_load_netvm_loop_check() runs for every qube with a netvm and asks
`self.netvm in self.app.domains.get_vms_connected_to(self)`. get_vms_connected_to() collects every qube downstream of
the qube, and each step reads netvm on every qube (connected_vms loops over app.domains, which also sorts them). So
the check costs N netvm reads for a qube nothing connects to and N times the downstream count for a net qube: with
316 qubes (300 behind sys-firewall) one qubesd start makes 306 calls, 916 connected_vms loops, 611 sorts and 187,270
netvm default lookups; 1.34 s of a 9.8 s cProfile run, and the largest cost left after #1046 besides the block
extension (whose handler #1047 changes). The same membership test runs in _setter_netvm() (once per netvm change)
and in _setter_default_netvm() (once per qube with the default netvm, on every default_netvm change).

## Options
A. A small helper in qubes/vm/mix/net.py that walks up from a netvm with a "seen" set and tells whether it reaches the
   qube, used by the domain-load check, _setter_netvm() and _setter_default_netvm(). Same answer: "netvm is
   downstream of the qube" is the same as "the qube is on the netvm chain of netvm", and the "seen" set ends the walk
   on a loop that doesn't pass through the qube, as the BFS does. Cost per check: the chain length (1 to 3) instead
   of N. Prototype on the 316-qube store (in-process load, 5 runs per variant): main 2078 -> 1730 ms, with #1046
   1519 -> 1209 ms; netvm of every qube after load identical.
B. The walk only in the domain-load check. Smaller (one hunk), same load gain, but the same test then has two
   implementations in the same file (walk at load, get_vms_connected_to() in the setter).
C. Make get_vms_connected_to() build the downstream set in one pass. Load stays O(N^2) (one pass per qube), about
   half of A's gain, and the method has no production caller that needs the set itself.

## Maintainers' preference, with evidence
- fepitre, 1f590d4d (Sep 2026) "gui: refuse guivm loops ... At load, remove the guivm of a qube in a loop, like for
  netvm": one walk-up helper with a seen set (GUI.displays_itself) for the load check and the setters. A follows that
  shape for netvm.
- marmarek, 0afee4b0 (2017) wrote the load check to break loops in an already broken qubes.xml; A keeps its
  behaviour and messages (the self-loop message stays a separate branch).
- marmarek on #999: one place per idea: A over B.

## Decision
A. get_vms_connected_to() stays (public method of VMCollection; no other caller in the audited Qubes repositories).

## Tests and commits
1. "tests: ..." (pass on main), in TC_00_NetVMMixin (qubes/tests/vm/mix/net.py), mirroring ext_gui.py test_200-220:
   the load check breaks a loop, keeps a valid chain, and leaves a qube alone whose chain ends in a loop elsewhere.
2. Fix commit.
3. "tests: ..." (needs the fix): the load check and the netvm setter don't call get_vms_connected_to() (patched to
   raise), and the walk ends on a loop that doesn't pass through the qube.

## Proof
R4.4 lab, 316 qubes, KSM off: main and branch RPMs, 50 restarts per arm interleaved; netvm of every qube after load
and qubes.xml on stop identical; a netvm loop written into a copy of qubes.xml is broken at load with the same log
line on both arms; qvm-prefs netvm loop refused on both. R4.3 bare metal (KSM off, read-only): offline loads of copies
of qubes.xml (16, 116, 316 qubes), 50 per arm, interleaved. Unit suite, lint.

## Choice after council round 1 (GPT 6.3 Astra; RESPONSES.md in round-1)
A: one walk-up helper in qubes/vm/mix/net.py (False on an unrelated cycle, stops at a qube without netvm) for the
load check, _setter_netvm() and _setter_default_netvm(); messages, guards and the public get_vms_connected_to()
unchanged. Commit 1 adds the load-check tests and the indirect default-netvm loop test; commit 3 checks that the
checks don't enumerate app.domains.

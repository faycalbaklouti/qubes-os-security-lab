# PLAN: sort the collection with a key instead of __lt__ (QubesOS/qubes-core-admin)

Answers ben-grande on #855 (18 Dec 10:19 UTC) about our proposed sort key for vms(): "Yes, separate PRs." and "We
could try to guarantee that whatever happens in admin.vm.list, it doesn't mess with the ordering, so sorted() isn't
needed, but a bit risky, unless there are tests that validate it for it to continue working in the future."

## Problem
Every loop over app.domains sorts all qubes through QubesVM.__lt__ -> BaseVM.__lt__ (two name property reads and two
isinstance() checks per comparison). With 316 qubes one loop costs about 150 us, and one load of qubes.xml on main
sorts the collection 4,090 times (1,392,615 QubesVM.__lt__ calls in a qubesd start); with #1046 1,240 sorts remain.
admin.vm.List, which every qvm-* tool calls, sorts twice: vms(), then sorted(domains).
The order is "dom0 first, then by name", written in three __lt__ methods (BaseVM, QubesVM, AdminVM). RemoteVM
inherits BaseVM.__lt__, so a remote qube named before "dom0" compares as both smaller and larger than dom0: on main,
with a RemoteVM "backup", app.domains iterates backup, dom0, ... while sorted() of the same qubes in reverse input
order gives dom0, backup, ... (checked in the CI container on main fb2b66d8).

## Callers that rely on the order (all loops over app.domains outside tests were read)
- admin.vm.List output (sorted again there today); qubes.xml, written in iteration order by Qubes.__xml__; load
  stages 4 and 5 (domain-load fires in iteration order, and the netvm and guivm loop checks break the first qube of a
  loop they meet); backup.py's default list of qubes; the system info for qrexec policy (a dict keyed by name).
- The other loops (permission and property checks, event fan-out, suspend and resume) don't depend on the order.

## Options
A. One definition of the order: BaseVM gets a sort key property, (1, name); AdminVM overrides it, (0, name); BaseVM
   __lt__ compares keys, and the QubesVM and AdminVM __lt__ overrides go. vms() sorts with the key, so a loop reads
   each name once and compares tuples in C. admin.vm.List iterates the filtered collection without sorted() again
   (apply_filters() only chains filter(), which keeps the order). Order unchanged for everything except the RemoteVM
   case above, which becomes dom0 first. Prototype on the 316-qube store (in-process load, 5 runs per variant): main
   2078 -> 1809 ms, with #1046 1519 -> 1444 ms; list(app.domains) 148 -> 78 us.
B. Only add the key in vms(); keep the three __lt__ and sorted() in admin.vm.List. Three lines, same speed, but the
   order is then written twice (key and __lt__), which our earlier reply on #855 named as the reason to hold it back.
C. Keep a sorted tuple in VMCollection, dropped in add() and __delitem__(): loops cost about 1 us. But it is new
   state, tests write app.domains._dict directly (api_admin.py, vm/mix/net.py), and my first prototype of it, which
   dropped the tuple before add() ran its own "in" checks, cached a tuple without the new qube and loaded different
   netvms. Too risky for the gain.

## Maintainers' preference, with evidence
- ben's reply above: drop sorted() in admin.vm.List only with tests that pin the order: A with those tests.
- marmarek on #827 (21 Jul): "significant time is spent on sorting the collection when iterating it
  (VMCollection.vms)". marmarek on #999: no duplicated logic: A over B. ben's "a bit risky" and #999: against C.

## Decision
A.

## Tests and commits
1. "tests: ..." (pass on main): TC_00_VMs in api_admin.py, admin.vm.List lists dom0 first, then the qubes by name,
   for qubes created out of name order; test_005_vms in qubes/tests/app.py asserts the order of vms() instead of
   only its contents (qubes added out of order).
2. Fix commit.
3. "tests: ..." (needs the fix): admin.vm.List and vms() don't call __lt__ (patched to raise), and a RemoteVM named
   before dom0 sorts after it (fails on main).

## Proof
R4.4 lab, 316 qubes, KSM off: main and branch RPMs, 50 restarts per arm interleaved; qvm-ls output and order,
admin.vm.List, qubes.xml written on stop (canonical hash) identical between arms; one qube start. Also the same A/B
on top of #1046 (both arms with #1046) to show what remains once it is merged. R4.3 bare metal (KSM off,
read-only): offline loads of copies of qubes.xml (16, 116, 316 qubes), 50 per arm, interleaved. Unit suite, lint.

## Choice after council round 1 (GPT 6.3 Astra; RESPONSES.md in round-1)
A, with: an admin.vm.List test through a real policy filter (reverse insertion, an excluded qube in between, a qube
named before dom0) in commit 1 with ordered test_005_vms assertions; the vms() docstring fixed; no call-count unit
tests (call counts in the proof); the RemoteVM case tested on its own in commit 3 (both insertion orders, comparison,
iteration, admin.vm.List, save and reload). The AdminVM assert goes: add() already refuses a second qid 0.

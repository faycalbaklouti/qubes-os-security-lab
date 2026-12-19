# Context: revision of QubesOS/qubes-core-admin#1047 (draft) answering ben-grande's review 6421327904 (19 Dec 03:41 UTC)

Review comment r4985994086 on commit "vm/adminvm: add the virt_mode property", file qubes/vm/adminvm.py: "Cache the result."
The PR head (93d29d8e) reads /sys/hypervisor/guest_type on every access of dom0's virt_mode (ben asked on 18 Dec to
query it dynamically so it follows dom0 once it can run as PVH).

This revision changes only the first two commits (the property and its tests); the ten later commits are re-parented
with identical patches, authors, dates and messages (git range-diff shows "=" for all ten). The third commit is
Ben Grande's own "Cache libvirt device nodes" carried from #855 (fe4b39ea) unchanged.

Design chosen: the instance-attribute cache that AdminVM.start_time already uses in the same class (self._start_time set
to None in __init__, filled on the first read of /proc/uptime; added by ben-grande in fd67d2f6). virt_mode keeps
self._virt_mode, filled on the first successful read; an OSError returns "" and stores nothing, so the next access tries
again. qubesd has one AdminVM object per process, so the file is read at most once per qubesd process. dom0's mode
changes only with a reboot, which restarts qubesd. Rejected: functools.cache on a helper (one caller, process-global
state the tests would clear through a private name; pylint W1518 on methods), functools.cached_property (incompatible
with qubes.stateless_property, would cache "").

Tests (qubes/tests/vm/adminvm.py, existing TC_00_AdminVM fixture): test_002 makes the read fail twice (both ""), then
three accesses with a good read return "pv" with one open, and assignment is refused; test_003 checks "pvh" on a fresh
dom0. In the CI container both fail on main and with the property commit reverted; test_002 fails on the PR head's
uncached code ("Expected 'open' to be called once. Called 3 times."); both pass on this revision. Whole suite: the
same 139 failing ids as the PR head's tree (pre-existing on main), 989 passed vs 988. black clean, pylint 10.00/10,
mypy the same 3 pre-existing errors. diff --shortstat vs main: PR head 8 files +311 -54, revision 8 files +321 -54.
Tree of the final branch: 2cd6633452328da91302d525adca556e6f17c4a5.

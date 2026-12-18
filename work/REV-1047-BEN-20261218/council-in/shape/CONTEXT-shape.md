# Context for the shape review: REV-1047-BEN, QubesOS/qubes-core-admin#1047, final tree 6dc3a3e59e5db40359c9ea552dc7cf385ed6e2a0

The branch is the PR head (52ee00ac, tree d6eadb98, which an earlier shape round reviewed with the verdict ship,
council PERF-855-BEN-qubespr round 4) with commit 1 rewritten and one tests commit added after it, both answering
ben-grande's review 6408810711 (18 Dec) on commit 1:
- r4976157355 on `default="pv"`: "Can you query dynamically via other means? So this updates automatically once dom0 can become pvh."
- r4976159298 on the docstring: "Don't write the `pv` here, due to my request on ...#r4976157355."
The ten later commits are cherry-picked unchanged (same patch-ids, authors, dates and messages as on the PR head;
ben's carried "Cache libvirt device nodes" still equals his fe4b39ea). diff-vs-shape-reviewed-d6eadb98.diff is the
whole difference to the reviewed tree: qubes/vm/adminvm.py (the property) and qubes/tests/vm/adminvm.py (its test).

Decision record: plan round REV-1047-BEN-plan r1, patch rounds REV-1047-BEN-patch r1-r2 (GPT 6.3 Astra), answered in
their RESPONSES.md: source /sys/hypervisor/guest_type (libvirt gives Domain-0 a fixed OS type; Xen's HVM flag is shared
by HVM and PVH; xl is a subprocess); read on each access, no cache; "" when the file can't be read, so code that reads
virt_mode of any qube still works off Xen, as ben asked for the property; tests in their own commit.

Evidence on this tree: unit (CI container): the new test fails on main, on the fixed-"pv" commit and with the fix
reverted, and passes here; every commit passes the device and adminvm modules except the pre-existing, disclosed four
failures at "Cache PCI devices"; whole suite: the same 103 failures as the PR head, 988 passed vs 987; black clean,
pylint 10.00/10, mypy the same 3 pre-existing errors. Live R4.4 lab (Qubes OS 4.4.1, Xen 4.22.0, PV dom0), package
built from this tree: qvm-prefs dom0 virt_mode prints "pv"; admin.vm.property.Get answers "default=True type=str pv";
GetAll lists 14 properties; setting it is refused; listings of block, PCI and USB devices print the same output with
this package and the PR head package. style-check --kind shape: 0 failures, 3 warnings (style-commits-shape.txt), all
three from the commits the earlier shape round reviewed.

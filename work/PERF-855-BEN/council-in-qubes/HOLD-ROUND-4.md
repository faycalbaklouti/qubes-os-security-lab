# PERF-855-BEN-qubespr: held for shape round 4 (orchestrator grant)

Shape round 3 (GPT 6.3 Astra, tree f549f1bb2378822e6e0ea96c03dd221abeab7a37) said `shrink` with three blocking
removals. All three are applied (RESPONSES.md of round 3) in the final tree
d6eadb989b99e0d3e7f2784daaeaf1605f21d5c7, branch perf855-qpr4, head ff658ebabda740ffeae68329d386c070c82de1b4:

1. the libvirt node object kept beside its XML: own commit "ext/pci: keep only the node XML of a PCI device";
2. the HVM test fixture and test_008: dropped (test_001_list_attached in the default mode is the regression test);
3. the identity check in test_000: replaced by comparing serialized forms.

council.py stops at round 3 (MAX_ROUND 3), so the new tree has had no shape review yet. Nothing of this item may be
pushed before one says `ship` for d6eadb98.

Unblock: write /srv/lanes/council/PERF-855-BEN-qubespr/GRANT-ROUND-4 on aws2 and run
`bash /srv/lanes/PERF-855-BEN/run-shape-round4.sh` (council.py --item PERF-855-BEN-qubespr --round 4 --kind shape
--repo QubesOS/qubes-core-admin --author anthropic/claude-opus-5-5 with CONTEXT-shape4.md, series4.patch and
shape-check4.txt from /srv/lanes/PERF-855-BEN/council-in-qubes/, which describe d6eadb98: series4.patch is the
format-patch of perf855-qpr4 byte for byte). On `ship`: remove held/PERF-855-BEN-qubespr.md and
held/PERF-855-BEN-qubespr-reply.md. On `shrink`: the removals go back to a Claude implementation lane, then the
benchmark is run again on the new tree.

## Shape check of d6eadb98 (0 failures, 4 warnings), one sentence each
- size, 147 changed non-test lines: they include Ben's two commits (84 lines); ours are the AdminVM property (9), the
  PCI cache fixes (46 and 10) and the block listing pass (70), which Ben asked for, and no smaller change keeps both of
  his PCI caches correct.
- same-stmt, `setter=qubes.property.forbidden` in qubes/vm/adminvm.py: every fixed dom0 property there is declared
  this way (five times on main), and the new one follows the file.
- old-tests, 5 removed test lines: the sda-only `get_qdb(mode)` fixture of devices_block.py, replaced by one that builds
  the QubesDB entries of any port; no assertion is removed.
- private, 7 added test lines with `_libvirt_domain`: the PCI tests mock libvirt through `vm._libvirt_domain`, as the
  module's existing tests do (qubes/tests/devices_pci.py:295, 413, 424 on main).

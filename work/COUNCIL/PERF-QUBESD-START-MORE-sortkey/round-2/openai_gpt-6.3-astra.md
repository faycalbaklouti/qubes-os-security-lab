BLOCKING:
- `qubes/vm/qubesvm.py:47` | Removing `QubesVM.__lt__` at former lines 1326–1330 removes the file's only use of `qubes.vm.adminvm`. The import now leaves an unnecessary circular dependency with `qubes/vm/adminvm.py:37`. `qubes/app.py:56` imports the module directly. | Delete `import qubes.vm.adminvm`. Keep the inherited comparison.

NON-BLOCKING:
- Smallest fix | Compute one ordering key per qube during collection iteration, share it with direct comparisons and preserve the filtered order in `admin.vm.List`. Apart from the unused import, the production diff does only that.
- Ownership | `BaseVM.sort_key` (`qubes/vm/__init__.py:316–319`) and `AdminVM.sort_key` (`qubes/vm/adminvm.py:149–152`) define the order. `BaseVM.__lt__` (`qubes/vm/__init__.py:321–324`) compares those keys. `VMCollection.vms` (`qubes/app.py:791–800`) sorts once for all three iteration interfaces. `vm_list` (`qubes/api/admin.py:152–163`) filters and consumes that order. No duplicate sort or scheduling remains.
- Reuse | I searched for comparison operators, sort keys, domain sorts, filter helpers and VM fixtures. `fire_event_for_filter` and `apply_filters` (`qubes/api/__init__.py:329–331,130–134`) preserve order. The existing `TestVM`, `TC_90_Qubes` and `AdminAPITestCase.call_mgmt_func` fixtures cover the changed paths.
- Tests | Keep the ordered collection and filtered API assertions, the RemoteVM comparisons, API output and reload checks. None tests only a guard. The six mock substitutions at `qubes/tests/api_admin.py:5735,5779,5822,5856,5905,5989` adapt existing fixtures without weakening their assertions.
- Behaviour beyond performance | A RemoteVM named before dom0 now sorts after it. Comparing two distinct AdminVM instances no longer asserts, although `VMCollection.add` rejects duplicate qids (`qubes/app.py:820–824`). Non-VM comparisons still return `NotImplemented`. No defaults, permission rules or output fields change.
- Verification | The seven changed source blobs match the submitted patch. The supplied three-arm log contained only the first two commit summaries when inspected, each with 38 failures. I could not independently confirm the final commit or reverted result from that log.

CHOICE: n/a

VERDICT: shrink

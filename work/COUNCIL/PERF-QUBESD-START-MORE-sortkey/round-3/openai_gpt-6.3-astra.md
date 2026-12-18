BLOCKING: none

NON-BLOCKING:
- Smallest change | Compute the ordering key once per qube during collection iteration and reuse that order in `admin.vm.List`. The production diff does only that, apart from correcting the inconsistent comparison between remote qubes and dom0.
- Ownership | `BaseVM.sort_key` (`qubes/vm/__init__.py:317`) and `AdminVM.sort_key` (`qubes/vm/adminvm.py:150`) define the order. `BaseVM.__lt__` (`qubes/vm/__init__.py:321`) compares those keys. `VMCollection.vms` (`qubes/app.py:797`) sorts once for both aliases. `vm_list` (`qubes/api/admin.py:155–163`) filters and emits that order without sorting again.
- Existing helpers | I searched for `__lt__`, `sort_key`, domain sorts and ordering tests. `apply_filters` (`qubes/api/__init__.py:130`) preserves order. `TestVM` (`qubes/tests/init.py:405`) and `call_mgmt_func` (`qubes/tests/api_admin.py:146`) already provide the fixtures. The existing ordering tests at `qubes/tests/vm/adminvm.py:272` and `qubes/tests/vm/qubesvm.py:3585` cover local qubes, not remote ones.
- Deletions | None. `qubes/tests/app.py:202–211,1297–1313` checks collection order, both comparison directions and reloading. `qubes/tests/api_admin.py:223–267` checks filtered and remote listings. None of these tests merely exercises a guard. The six mock replacements at lines 5735, 5779, 5822, 5856, 5905 and 5989 supply the real key without duplicating its calculation.
- Behaviour beyond startup | A remote qube named `backup` now consistently follows dom0. Comparing two distinct `AdminVM` instances also stops asserting, but `qubes/vm/adminvm.py:76–78` fixes their qid at zero and `qubes/app.py:820–824` rejects duplicate qids. No defaults, permission rules or response fields change. The existing collection assertions become order-sensitive.
- Evidence | The supplied timings are prototype measurements. Keep them distinct from the pending installed-package results. I reviewed the source and matched all seven changed files to the patch’s final blob hashes; I did not rerun the suite.

CHOICE: n/a

VERDICT: ship

BLOCKING: none

NON-BLOCKING:
- Smallest fix | Follow the proposed net qube's chain instead of collecting all downstream qubes at each of the three loop checks. The production diff does only that.
- State ownership | `NetVMMixin.netvm` owns the connection (`qubes/vm/mix/net.py:161`). `is_connected_to()` computes reachability once per call (`:69-82`). The setter (`:97`), load handler (`:316`) and default setter (`qubes/app.py:1004`) share it. The default setter retains its existing filter at `:999-1003`.
- Existing helpers | Searched for `get_vms_connected_to`, `connected_vms`, `displays_itself`, NetVM walks and loop tests. `qubes/app.py:886` collects all descendants. `qubes/ext/gui.py:50` treats any repeated node as a loop, so it cannot replace this predicate. The tests reuse `get_vm()` and `setup_netvms()`.
- Deletions | None required. `qubes/tests/app.py:1044` checks indirect default rejection and valid reassignment. `qubes/tests/vm/mix/net.py:339,351,360` cover breaking a cycle, preserving a connection into another cycle and avoiding collection scans. The last test checks actual rejection and connection preservation alongside its iteration guard. None tests only a guard.
- Scope | The default setter replaces `==` with identity through the helper. `VMProperty.__set__` resolves references through the domain collection (`qubes/vm/__init__.py:747`), and `BaseVM` has no custom equality operator. No default, exception, diagnostic, existing test or public collection behavior changes.

CHOICE: n/a
VERDICT: ship

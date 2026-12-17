BLOCKING: none

NON-BLOCKING:
- The smallest fix is to skip sorting for name lookups and membership checks. | Both production hunks do only that. The supplied profile attributes 1,158 of 1,494 startup sorts to these two paths.
- `VMCollection.add()` owns insertion and enforces unique names at `qubes/app.py:820-830`. | The only changed scans are `__getitem__` at `qubes/app.py:842` and `__contains__` at `qubes/app.py:872-875`. They share the existing dictionary but answer different questions. Neither duplicates a filter or schedules work.
- I searched `VMCollection` for `_dict`, `names()`, `vms()`, `values` and lookup helpers. | `vms()` and its aliases sort the collection. Direct dictionary access already exists at `qubes/app.py:839`. No additional helper or constant is needed.
- Keep both tests at `qubes/tests/app.py:234-256`. | `test_009` covers two qubes in reverse insertion order and missing-name behavior beyond the single-qube fixtures at lines 148-164. `test_010` catches the actual sorting regression through `TestVM.__lt__`. Neither merely exercises a guard.
- No operators, defaults, public iteration order, UUID/object lookup semantics or existing tests change. | Keep the sorted UUID lookup at `qubes/app.py:850-855`: `add()` doesn't enforce UUID uniqueness, and `TestVM` shares a UUID at `qubes/tests/init.py:408`.
- The three-arm log names `e906ab5a`, while the submitted head is `2e8bd660`. | I verified both commits resolve to tree `12a7c7a700e7b0fb700ef17fb63f81c75d287e11`. The recorded regression test fails on base, passes with the fix and fails after revert. No removal is warranted.

CHOICE: n/a

VERDICT: ship

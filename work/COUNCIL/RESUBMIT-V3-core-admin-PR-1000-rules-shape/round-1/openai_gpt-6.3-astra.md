BLOCKING: none

NON-BLOCKING:
- The smallest fix is to save inherited rules when the disposable's directory exists and a reload would return different rules. | The diff does only that.
- `DispVM.on_domain_create_on_disk()` owns the timing. `qubes/vm/dispvm.py:655-656` contains the only new comparison and save call. | Keep filtering, writing and expiry scheduling in `Firewall.save()` at `qubes/firewall.py:517-560`. Moving the guard there would suppress the save after `_expire_rules()` reloads at lines 510-515.
- I searched for `domain-create-on-disk`, `firewall.clone`, `firewall.save`, rule comparisons, `has_firewall` and `_create_dispvm`. | Keep the existing clone at `qubes/vm/dispvm.py:442`, the loader at `qubes/firewall.py:484-501` and the fixture at `qubes/tests/vm/dispvm.py:934-949`.
- `qubes/tests/vm/dispvm.py:1146-1158` reloads the disposable's firewall from disk and checks the inherited drop rule against the template. | Delete no hunks, branches or tests. This tests persistence, not whether the guard ran.
- The explicit `.rules` comparison preserves the equality semantics at `qubes/firewall.py:460-463`. Default rules still require no file. | No unrelated operator, default, public API or existing test changes. A save retains its existing notification and expiry effects.

CHOICE: n/a

VERDICT: ship

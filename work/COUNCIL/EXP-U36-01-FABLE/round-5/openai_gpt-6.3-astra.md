BLOCKING: none

NON-BLOCKING:
- Smallest fix | Capture the old template before the first deferred change so extension handlers see the template in use; the diff does only that.
- State ownership | `qubes/vm/appvm.py:61-69` owns capture. AppVM calls it at `:213-218`, DispVM at `qubes/vm/dispvm.py:936-942`, after refusing changes with `auto_cleanup`. The equality and power checks at `appvm.py:66` and `:79-81` protect distinct operations: capture before assignment and reset or storage update afterward. Keep both.
- Existing helpers and fixtures | Searched for template pre-set and set handlers, `active_template` assignments, `template_changed`, `get_active_template`, `check_with_template` and `defer_tpl`. Keep the existing reset and storage helpers. `qubes/vm/mix/net.py:613-619` provides the pre-set precedent. The shared fixture at `qubes/tests/vm/appvm.py:80` covers both VM classes.
- Deletions | None. `qubes/tests/vm/appvm.py:91` checks that a rejected change leaves no deferred state. Lines 94-102 and 126-127 check what extensions observe across three assignments. Neither assertion merely exercises a guard. An instance handler would run too late (`qubes/events.py:218-223`).
- Scope | The timing of the `active_template` assignment and its property events changes. No property defaults, comparison operators, refusal rules or existing assertions change. A later pre-set veto could leave an explicit value equal to the current template, but the reviewed handlers contain no such veto. Keep the docstrings explaining the timing.

CHOICE: n/a

VERDICT: ship

I meant the order of events. In those two cases the qube has already halted and `domain-shutdown` has already been sent, and then `domain-shutdown-failed` is sent for it too. qubesadmin maps `domain-shutdown-failed` to `Running` (`_update_power_state_cache()` in `qubesadmin/app.py`), so clients show the halted qube as running. Checking `is_halted()` first, as you say, covers it.

Written with AI assistance.

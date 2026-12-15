Four slips turned up testing `e4f81ba1` with libvirt's reboot-reason patch: `qubesvm.py:1952` calls `_check_reboot_counter()` instead of `_check_and_increment_reboot_counter()` (leaving rebooted domains preserved in `xl list`), `systemstate.py:99,102,138` treats string `domid` as int and misses `info[0]`, `app.py:2087` passes `name="netvm"`, and `integ/misc.py:75` waits on `event[0]` instead of `start_events[0]`.

Live traces and a 6-line fix: PROOF_URL

Written with AI assistance.

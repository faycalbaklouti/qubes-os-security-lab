# qmemman: the memory reservation on qube reboot never takes effect (main only)

Tracker note, not for submission: a non-security bug found by reading the code while reworking QubesOS/qubes-core-admin#1006. No user has reported it, and it isn't in any release. Written by Claude Opus 5.5, lane RESUBMIT-V3-core-admin-3, 16 Dec 2026.

## What breaks

When a qube reboots, qubesd asks qmemman to keep the qube's memory for its next start (`save` request, added in 7b50ef36 "Reserve domain memory on reboot", Ben Grande, 22 Sep 2026). On main, qmemman answers `FAIL` to every such request. qubesd logs the error ("Couldn't send save_mem qmemman request for domain ...") and starts the qube with a normal memory request, so the reservation never happens.

Affected: main (4.4 development) at fb2b66d8. release4.3 (d092db8b, version 4.3.55) doesn't have 7b50ef36 and isn't affected.

## Cause

`SystemState.save_mem()` in `qubes/qmemman/systemstate.py` (main lines 96-113):

```python
info = self.xc.domain_getinfo(int(domid), 1)
if not info or info[0]["domid"] != domid:      # int from Xen vs str from the socket
    ...
    return False
mem_size = info["maxmem_kb"] * 1024            # info is a list
```

`domid` comes from the qmemman socket as a string (`qmemmand.py:236`), and Xen returns an int, so the check is always true and the function returns `False`. Past that check, `info["maxmem_kb"]` would raise `TypeError`, because `domain_getinfo()` returns a list.

## Fix

Two lines: compare `str(info[0]["domid"])` with `domid`, and read `info[0]["maxmem_kb"]`. Lane REBASE-1006 (run 3) applied that change for a test only: with it, main released an unclaimed reservation after 20.7 and 26.4 s idle. This lane built the same two lines into test-only packages (`rv4mainfix`, `rv4prfix`; scratch commit 79460bb2, not for upstream).

## Link to #1006

#1006 makes surplus balances rarer. An unclaimed reservation is released from `release_unclaimed_mem()` inside `do_balance()`, which on main runs many times a second because of main's own target writes. Once `save_mem()` works, an idle host with #1006 needs a scheduled balance to release an expired reservation. That belongs with the `save_mem()` fix, not in #1006, since nothing on main can set a reservation today.

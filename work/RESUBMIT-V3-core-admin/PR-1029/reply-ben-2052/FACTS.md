# Facts for the reply to ben-grande's review comment 4947035467 on QubesOS/qubes-core-admin#1029

Input for prose_writer.py, not a text to post. Written 16 Dec 2026 by Claude Opus 5.5 from the PR head 5d9c809f59, a unit-test arm run today, and our proof page for this PR.

## What we answer

ben-grande, inline review comment 4947035467 (16 Dec 13:59 UTC) on qubes/app.py line 2052, the line `vm.check_emulated_nic_netvm_change(newvalue)` in the first loop of `on_property_pre_set_default_netvm()`, under the comment `# refuse before the first qube is detached`. Verbatim: "Why? It is already being called inside `pre-set` event in `vm/mix/net.py`."

The reply goes in his review thread. Two or three sentences: the reason first, then the evidence. ben knows the code; no process or lane names.

## Facts

1. The second loop (qubes/app.py 2053-2063) fires `property-pre-set:netvm` qube by qube, and that handler ends with `detach_network()` for a running qube on a running netvm (qubes/vm/mix/net.py 651).
2. If the check ran only inside that handler, a refusal for one qube would come after the qubes before it in the loop were already detached.
3. The refusal then aborts the whole `default_netvm` change: the property setter fires the pre-event before it stores the value and fires `property-set` after (qubes/__init__.py 251-280). So `on_property_set_default_netvm()` (app.py 2065 onwards), which re-attaches each qube through `property-reset:netvm` -> `property-set:netvm` -> `attach_network()` (net.py 582-594, 653-675), never runs, and those qubes stay without network while `default_netvm` is unchanged.
4. The first loop checks every qube before any is detached, so a refused change leaves all of them connected.
5. Shown with the unit test: with the three lines of the first loop removed from the PR head, `test_210_default_netvm_change_emulated_nic` (qubes/tests/app.py) fails with `AssertionError: Expected 'detach_network' to not have been called. Called 2 times.`; with them it passes (repository test container, run today).
6. Shown live too, on a nested Qubes OS 4.3.2 system with the Linux stubdomain: `qubes-prefs default_netvm <other>` while the emulated-card HVM and three other qubes use the default was refused with exit 1, the default stayed, and all four kept their traffic.
7. The call inside the `pre-set` handler stays for a direct `qvm-prefs <qube> netvm ...` change. For a `default_netvm` change it runs a second time, which is harmless because the check changes nothing.

## Leave out

libxl, the other review comment, timing, process names.

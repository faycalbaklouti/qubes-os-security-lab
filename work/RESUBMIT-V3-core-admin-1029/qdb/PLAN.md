# Plan: a QubesDB error for one qube still stops the default_netvm loop (#1044, held revision)

Problem. A failed QubesDB write stops the later qubes from switching to the new default net qube. The per-qube handler in `Qubes.on_property_set_default_netvm()` catches libvirt and Qubes exceptions but misses `qubesdb.Error` (a `RuntimeError` subclass; a write on an existing connection can raise its subclass `DisconnectedError` when the reconnect fails). Tree: #1044's posted head 21dfb6c8, tree 6ffe600d. The loop stops after that qube, the later qubes keep their old vif while their netvm shows the new default, and the Admin API skips `app.save()`. The writes are the old and the new net qube's `reload_connected_ips()` and the qube's own `update_qdb_netvm_entries()`.

Evidence (scratch unit run in the CI container, never committed; qdb-loop/out-scratch/posted.log):

| Arm (error raised once, while test-alt-dvm switches) | Result on 6ffe600d |
|---|---|
| old net qube `reload_connected_ips()`: `qubesdb.Error` | raised, default netvm2, detach [test-alt-dvm], attach [] |
| new net qube `reload_connected_ips()`: `qubesdb.Error` | same |
| qube's own `update_qdb_netvm_entries()`: `qubesdb.Error` | same |
| old net qube `is_running()`: `libvirtError` | not raised, attach [test-dvm], warning on test-alt-dvm only |
| new net qube without a QubesDB connection | `AttributeError`, same as the first row |

Options.

A. Add `qubesdb.Error` once to the except tuple of the loop in the first commit, with no separate `DisconnectedError` entry. The handler imports `qubesdb` inside the function with `# pylint: disable=import-error`, as every other place in qubesd does (qubes/vm/qubesvm.py:1206 and 1358, qubes/vm/__init__.py:656 and 685, qubes/vm/adminvm.py:334); app.py doesn't import it today. The behaviour is the posted one: log "Cannot update network" with the traceback on that qube and go on. Trade-off: if writes to a shared net qube keep failing, the later running qubes can lose connectivity even though the new default is saved; on the posted tree they keep the old net qube's vif instead.

B. `except Exception` in the loop, which also covers the `AttributeError`. Rejected: the repository guide and C2.5 ask for specific exceptions, and catching `Exception` would also hide programming errors in event handlers.

C. Make the QubesDB writes in `on_property_set_netvm()` best effort and attach anyway. Rejected: it changes direct netvm sets, which keep raising to their caller, and it would attach a qube while the new net qube's connected-ips list (anti-spoofing) wasn't written.

D. The `AttributeError` goes to a tracker note: `untrusted_qdb` returns None when qubesd can't connect to a running qube's QubesDB, and its callers (`reload_connected_ips()`, `reload_firewall_for_vm()`, `set_mapped_ip_info_for_vm()`, `update_qdb_netvm_entries()`) don't check for None. It concerns every caller and isn't what ben asked (C3.8 (c)); the note says "also on main" only after the scratch arm is run on unmodified main.

E. Not now: write the net qubes' connected-ips before the detach. Moving the writes before the detach can leave the old interface attached; whether it still carries traffic needs testing. It touches the question our 23:20 UTC reply already put to ben (whether a failed detach should also block traffic through the old net qube), so the held item records run H2's result for that decision instead of choosing.

Pick: A, with D as a tracker note and E as an input to ben's answer. Maintainer evidence: ben-grande asked that one qube's failure not break the loop (#1044 issue comment 7821201640, 17 Dec 21:15 UTC, on detach failures); the first commit already follows `on_domain_started_net()` ("Cannot attach network", log and go on, net.py:345-353 on the posted tree); qubesd names `qubesdb` only through function-local imports with the pylint disable (5 places); the guide asks for specific excepts.

Commits (folded into the held revision; the move commit stays byte for byte; each commit is tested on its own):
1. First commit: the tuple gains `qubesdb.Error`. Subject `Continue default_netvm updates after an error`; the body says "If libvirt cannot attach a qube or a QubesDB write fails, the loop stops before the Admin API saves the new default."
2. `Detach the old net qube in property-set:netvm`: unchanged.
3. Tests commit: test_212 gains a third subtest, the qube's own `update_qdb_netvm_entries()` raising `qubesdb.Error` for test-alt-dvm (the same per-qube key as the detach and attach subtests). It asserts that the new default is stored, only test-dvm gets an attach attempt after the detach or QubesDB failure, and the one warning is on test-alt-dvm. `patch.multiple` moves from `NetVMMixin` to `QubesVM` with autospec, which defines `update_qdb_netvm_entries()` and inherits the other two; `qubesdb` is imported in the test as qubes/tests/vm/qubesvm.py:459 does.

Verification.
- Unit, CI container: three arms (posted tree plus the new tests commit: the QubesDB subtest fails; the revision: passes; the revision with only the new tuple member reverted: fails) and main plus the tests commit for reference; the selected tests at each commit; black -l80, pylint and mypy as CI runs them; the touched modules' suites against main. The scratch arms also run on unmodified main (helper defined in the scratch file).
- Package: qubes-core-dom0 4.3.53-1 built with the repository's spec from the live branch on release tag 4.3.53 (16d5a733) plus the #1044 commits, as the posted package was (bf313f8c); the new one adds the tuple change; SOURCE_COMMIT and the patch set recorded for both.
- Live, bare-metal Qubes OS 4.3.2 host, /root/e2e/LOCK, boot_id and KSM state recorded. Run G again on the new package (libvirt detach failure for the middle qube, plus the regression cases). Run H, posted and new package: open qubesd's connection to the middle qube's QubesDB after the qubesd restart (`qvm-features <q2> service.<probe> 1`, checked with `qubesdb-read -d <q2>`, then removed), stop that qube's dom0-side qubesdb-daemon, run `qubes-prefs default_netvm <net-b>`. The posted package's journal must show the `DisconnectedError` traceback at the write, and the new package's "Cannot update network" warning must show the same error. Record each client's vif, ping to net-b's test address, the exit status, and the default in qubesd and in qubes.xml before and after. Run H2, both packages: the same with the daemon of the shared new net qube stopped (its connection opened the same way first); record the same fields for all three clients. Stock package restored at the end, `rpm -V` as before, test qubes removed.

Delivery: a pr-revision item with "priority": "maintainer", HELD with held/<id>.md (the orchestrator's text), to be folded into the revision that answers ben; its notes carry run H2's result and option E. No comment on #1044.

Decision (after plan rounds 1 and 2, GPT 6.3 Astra; round 2 clean): option A, D as a tracker note, E as an input to ben's answer. Round 2's additions are in the verification above: H2 pings net-a and net-b, the failing unit arm is the posted tree plus only the test delta, and the restored default is checked in qubesd and qubes.xml before the test qubes are removed.

Change after patch rounds 1 and 2 (GPT 6.3 Astra, both blocking on it): the posted move commit makes a failed direct change to none succeed on a retry without a detach (scratch arm 6, then run R on the built packages). It comes from our series and turns a visible failure into a false success, so it is fixed in the move commit instead of a tracker note: a change to no net qube always calls `detach_network()`, which finds any interface left by an earlier failure through its own libvirt XML lookup. Detaching on every set was the other option; it would change main's test_145 expectation for connecting from none, so the narrower condition was chosen. Test: a new subtest in test_145; branch netvm-detach-v4, tree e2c47c71; live run J.

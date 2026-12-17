Title: Detach the old net qube in property-set:netvm [bug:low]

Setting the default net qube to its current value disconnects the running qubes that use it. `property-pre-set:netvm` detaches each of them. `property-reset:netvm` then skips the reattachment because the old and new values match. On qubes-core-dom0 4.3.53, `qubes-prefs default_netvm <current value>` left a running qube with no vif, and its ping failed.

A refused change has a similar problem. If a qube's `property-pre-set:netvm` refuses a default_netvm change, the qubes handled before it stay disconnected, and a paused one keeps a deferred change. No handler refuses that way today, but as ben-grande said in #1029, one might in the future.

This change moves the detachment and the deferred change to `property-set:netvm`, so the pre-set handler only checks the new value. The old vif is detached right before the new net qube is attached. A paused qube gets `deferred-netvm-original` at the same point. `apply_deferred_netvm()` now fires `property-set:netvm` for a deferred change to no net qube as well. `detach_network()` no longer needs the netvm property, because it takes the interface from the libvirt domain.

This is a draft because of one side effect. A libvirt error while detaching now happens after the new value is stored, so the qube keeps its old vif while netvm shows the new one. Retrying a switch to another net qube detaches again. Retrying a removal, a reset to the default or a default_netvm change doesn't. Should a failed detach in `property-set:netvm` be reported as an error, as a failed attach is today, or should it fail closed and disconnect the qube?

<details><summary><strong>Testing and verification</strong></summary>

I ran the repository's unit tests in the CI container. The new test_210 (same default value) and test_211 (a refused change after a running and a paused qube) fail on main and pass with the fix. The tests in `qubes/tests/vm/mix/net.py` and test_208/test_209 pass unchanged, and the full suite has the same failures as main, none in the touched modules. On bare-metal Qubes OS 4.3.2 I rebuilt qubes-core-dom0 4.3.53 with this change. Setting default_netvm to its current value now keeps the running qube's vif, and its ping works. Switching a running qube to an explicit net qube or to none works, and so do paused changes followed by resume. test_000, test_001 (paused qubes) and test_110 to test_114 of `VmNetworking_fedora-44-xfce` pass. I tested a failing detach only in a unit-level experiment with mocked calls, not on a real host. During a default_netvm change, running templates whose netvm is at its default get one extra `detach_network()` call, which returns without detaching. Logs: PROOF_URL

</details>

For: https://github.com/QubesOS/qubes-core-admin/pull/1029#discussion_r4959664519

Written with AI assistance: the change and its tests were written by Claude Opus 5.5 and reviewed by GPT 6.3 Astra, this text was drafted by WRITER_MODEL and trimmed by GPT 6.3 Astra, and scripts ran the tests on a bare-metal Qubes OS 4.3.2 host; nothing was checked by hand.

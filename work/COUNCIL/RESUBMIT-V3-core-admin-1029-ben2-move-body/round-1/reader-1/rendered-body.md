Setting the default net qube to its current value disconnects the running qubes that use it. `property-pre-set:netvm` detaches each of them, and `property-reset:netvm` then skips the reattachment because the old and new values match.

 If a qube refuses a default_netvm change in its pre-set handler, the qubes handled before it stay disconnected, and a paused one keeps a deferred change. No handler does this today, but ben-grande noted in #1029 that one might.

The pre-set handler now only checks the new value. `property-set:netvm` detaches the old vif just before attaching the new net qube or records the deferred change for a paused qube. A deferred change to no net qube fires `property-set:netvm` too. `detach_network()` takes the interface from the libvirt domain, so it no longer needs the netvm property.

This is a draft because a libvirt detach error now occurs after netvm changes, leaving the qube on its old vif. Retrying a switch to another net qube detaches again, but retrying a removal, a reset to the default or a default_netvm change doesn't. Should a failed detach in `property-set:netvm` be reported as an error, as a failed attach is today, or should it fail closed and disconnect the qube?

[collapsed: Testing and verification]

[collapsed: Installed package: default_netvm set to its current value]

[collapsed: Integration tests with the change]

[collapsed: Unit tests]

For: https://github.com/QubesOS/qubes-core-admin/pull/1029#discussion_r4959664519

Written with AI assistance: Claude Opus 5.5 wrote the change, its tests and this text, GPT 6.3 Astra reviewed the change and trimmed the text, and scripts ran the tests on a bare-metal Qubes OS 4.3.2 host with no check by hand.

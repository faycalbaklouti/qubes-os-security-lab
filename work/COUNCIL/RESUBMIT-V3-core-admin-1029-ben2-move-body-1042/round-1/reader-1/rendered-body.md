Setting the default net qube to its current value disconnects the running qubes that follow it. `property-pre-set:netvm` detaches them, but `property-reset:netvm` skips reattachment because the values match.

If a pre-set handler refuses a `default_netvm` change, earlier running qubes stay disconnected and paused ones keep a deferred change. No handler does this today, but ben-grande raised the possibility in #1029.

The pre-set handler now only checks the new value. `property-set:netvm` detaches the old vif just before attaching the new net qube, or defers the change for a paused qube. A deferred change to no net qube fires `property-set:netvm` too. `detach_network()` now gets the interface from the libvirt domain instead of `netvm`.

This is a draft because a failed libvirt detach now leaves `netvm` changed but the old vif attached. Retrying a switch to another net qube detaches again, but retrying a removal, a reset to the default or a `default_netvm` change doesn't. Should `property-set:netvm` report a failed detach as it does a failed attach today, or fail closed and disconnect the qube?

#1042 conflicts with this change in `property-pre-set:netvm` in `qubes/vm/mix/net.py`. Once either merges, I'll rebase the other.

[collapsed: Testing and verification]

[collapsed: Installed package: default_netvm set to its current value]

[collapsed: Integration tests with the change]

[collapsed: Unit tests]

For: https://github.com/QubesOS/qubes-core-admin/pull/1029#discussion_r4959664519

Written with AI assistance: Claude Opus 5.5 wrote the change, its tests and this text, GPT 6.3 Astra reviewed the change and trimmed the text, and scripts ran the tests with no check by hand.

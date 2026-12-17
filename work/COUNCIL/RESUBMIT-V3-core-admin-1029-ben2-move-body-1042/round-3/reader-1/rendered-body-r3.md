Reapplying the default net qube disconnects running qubes that inherit it. `property-pre-set:netvm` detaches them, but `property-reset:netvm` skips reattachment because the values match.

If a pre-set handler refuses a `default_netvm` change, earlier running qubes stay disconnected and paused ones keep a deferred change. Today, handlers can refuse only before the first detach. ben-grande raised the later case in #1029.

Pre-set now only checks the new value. `property-set:netvm` detaches the old vif just before attaching the new net qube, or defers the change for a paused qube. Deferred removals also fire `property-set:netvm`. `detach_network()` now gets the interface from the libvirt domain instead of `netvm`.

Draft because a failed libvirt detach now leaves `netvm` changed but the old vif attached. Retrying a switch to another net qube detaches again, but retrying a removal, a reset to the default or a `default_netvm` change doesn't. Should `property-set:netvm` report detach failures like attach failures, or fail closed and disconnect the qube?

#1042 conflicts in `property-pre-set:netvm` (`qubes/vm/mix/net.py`). Once either merges, I'll rebase the other.

[collapsed: Testing and verification]

[collapsed: Installed package: default_netvm set to its current value]

[collapsed: Integration tests with the change]

[collapsed: Unit tests]

For: https://github.com/QubesOS/qubes-core-admin/pull/1029#discussion_r4959664519

Written with AI assistance: Claude Opus 5.5 wrote the change, its tests and this text, GPT 6.3 Astra reviewed the change and trimmed the text, and scripts ran the tests with no check by hand.

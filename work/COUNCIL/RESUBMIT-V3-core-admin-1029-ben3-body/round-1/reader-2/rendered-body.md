Reapplying the default net qube disconnects running qubes that inherit it. `property-pre-set:netvm` detaches them, but `property-reset:netvm` skips reattachment because the values match.

If a pre-set handler refuses a `default_netvm` change, earlier running qubes stay disconnected and paused ones keep a deferred change. Today, handlers can refuse only before the first detach. ben-grande raised the later case in #1029.

Pre-set now only checks the new value. `property-set:netvm` detaches the old vif just before attaching the new net qube, or defers the change for a paused qube. Deferred removals also fire `property-set:netvm`. `detach_network()` now gets the interface from the libvirt domain instead of `netvm`.

When applying a new `default_netvm`, the first commit catches libvirt errors per qube, logs them on that qube and continues, as `on_domain_started_net()` does for attach errors when a net qube starts. Without it, the qubes after the failing one keep their old interface (or none, on main), and the Admin API call fails before qubes.xml is saved. With it, the call returns and the new default is saved. A direct `netvm` change still returns the error to its caller.

Draft because a failed libvirt detach now leaves `netvm` changed but the old vif attached. This can happen even when changing to none. Reapplying the default doesn't retry the detach. It's still open whether a failed detach should block that qube's traffic through the old net qube.

#1042 conflicts in `property-pre-set:netvm` (`qubes/vm/mix/net.py`). Once either merges, I'll rebase the other.

[collapsed: Testing and verification]

[collapsed: Stock 4.3.53: change refused, qube-1 left without a vif]

[collapsed: Posted commits: the loop stops, qube-3 stays on net-a]

[collapsed: All three commits: the loop goes on, the default is saved]

[collapsed: Unit tests]

For: https://github.com/QubesOS/qubes-core-admin/pull/1029#discussion_r4959664519

Written with AI assistance: Claude Opus 5.5 wrote the changes, their tests and this text, GPT 6.3 Astra reviewed the changes and trimmed the text, and scripts ran the tests with no check by hand.

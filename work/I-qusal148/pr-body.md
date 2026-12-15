Fixes three of the four problems from #147. The `qusal.SshAgent` filter is no longer part of this PR.

`qvm-wireguard` in dom0 takes only the first uncommented `Endpoint` from `sys-wireguard` and accepts it only as one host or address and one port. A line such as `Endpoint = 0.0.0.0/0:1-65535` can no longer turn the `qvm-firewall add accept` rule into accept-all. It can't stop a compromised `sys-wireguard` from naming a different single endpoint. The parser also handles `Endpoint=host:port` without spaces and IPv6 endpoints, which failed before.

When `DNS=` is missing, `50-sys-wireguard-var` drops only DNS forwarded from client qubes, instead of inserting a bare `drop` into `custom-dnat`.

The sys-audio and sys-usb policies allow the `property-pre-set`, `property-set`, `property-pre-reset` and `property-reset` events for `audiovm`. Policy arguments use `_` where the event name has `:`. The `pre-` events matter because core-admin moves the `audiovm-<name>` tag before `property-set` is filtered, so only `property-pre-set` reaches the old audio qube when a qube leaves it. Also fixes the `bitcoin-clinet` tag typo.

Tested:
- `qvm-wireguard` with stubbed `qvm-*` tools: 11 cases pass, 9 of them fail on `main`
- `shellcheck`; both policies rendered and parsed with the `qubes-core-qrexec` policy parser
- `nft -f` of the generated rules in a network namespace
- On a Qubes 4.3 dom0, an `admin.Events` subscriber limited by these rules saw `property-pre-set:audiovm` only when the `pre-` rule was present, and nothing was logged for filtered events

Not tested with a real WireGuard qube or a running audio qube.

Related to #147

Written with AI assistance.

## Contribution checklist

Before contributing, I, the opener of this request:

-   [x] Agree to use the same license of each modified file;
-   [x] Have followed the [contribution guidelines](docs/CONTRIBUTE.md);
-   [x] Have tested it locally;
-   [x] Have committed locally and not through a git hosting service such as
    GitHub Web; and
-   [x] Have reviewed and updated any documentation if relevant.

Lacking to check any of the above can result in the rejection of the
contribution without no further comment.

## What does this PR aims to accomplish

Fix three problems from #147, one commit each.

- `qvm-wireguard` puts the `Endpoint` from sys-wireguard into the qube's firewall without checking it. `Endpoint = 0.0.0.0/0:1-65535` becomes accept rules for every host and port. `Endpoint=198.51.100.7:51820` (no spaces) is reported as not found, and `Endpoint = [2001:db8::1]:51820` stops the script with `ip: unbound variable`.
- When `wireguard.conf` has no `DNS=`, the net qube drops every new connection from its clients, not only DNS.
- The audio qube never receives the `audiovm` property events about its clients. `admin.Events` filters them and logs nothing.

## What does this PR change
<!-- Issues must be referenced if they exist
https://docs.github.com/en/get-started/writing-on-github/working-with-advanced-formatting/using-keywords-in-issues-and-pull-requests
-->

For: https://github.com/ben-grande/qusal/issues/147 (the SshAgent item is not in this PR)

- `qvm-wireguard` reads the first `Endpoint` the way wireguard-tools does, with whitespace stripped and the comment cut at `#`, and lowercases it. It accepts one host and one port from 1 to 65535. The host may only contain letters, digits, dots and dashes, or hex digits and colons inside brackets. The checks are `case` patterns on the whole string, as in `qvm-port-forward`, so a reply of several lines is refused too. Anything else exits with "Endpoint (IP:Port) not found or invalid" before the qube is paused or its firewall is touched.
- Without `DNS=`, `50-sys-wireguard-var` drops only udp and tcp port 53 from client qubes. The rules go in `custom-dnat`, with the same chain and match as the DNAT rules used when `DNS=` is set. `60-sys-wireguard-nat` flushes that chain on every reload, so the rules don't pile up, and they go away once `DNS=` is added.
- The sys-audio and sys-usb policies allow `property-pre-set`, `property-set`, `property-pre-reset` and `property-reset` for `audiovm`, with the same source, target and tag as the domain event rules. The policy arguments use `_` where the event name has `:`. `property-pre-set` is needed because core-admin moves the `audiovm-<name>` tag before `property-set` is filtered. So when a qube leaves an audio qube, only `property-pre-set` reaches the old one. From reading its code, I think `qvm-start-daemon` uses that event to stop the qube's `pacat-simple-vchan`.

Changes since your review on 11 Dec:

- The DNS drops moved from `custom-forward` to `custom-dnat`. The network hook that `qvm-wireguard` runs doesn't flush `custom-forward`, so the old rules piled up and kept blocking DNS after `DNS=` was added.
- The posted version checked the endpoint with `grep`, one line at a time, so it accepted a reply of several lines. `qvm-firewall` then refused the value, but only after the qube had been paused and its firewall emptied. The `case` checks refuse it before that point.
- The `bitcoin-clinet` typo fix is dropped because it isn't part of #147.

The host check is a character allow-list and doesn't parse the address. A malformed host made of allowed characters is passed on to `qvm-firewall`, which parses it.

On your DNS thread: without `DNS=`, the net qube now drops only DNS from its clients and forwards everything else. Please check that this is the behaviour you want.

<details><summary><strong>Testing and verification</strong></summary>

I ran this on bare-metal Qubes OS 4.3.2 with throwaway qubes. I compared `main`, the posted head, this branch, and this branch with each commit reverted. On `main`, `Endpoint = 0.0.0.0/0:1-65535` became accept rules for every host and port, a client of a net qube without `DNS=` got no ping replies, and the audio qube got no `audiovm` events. On this branch, that endpoint is refused and the firewall stays unchanged, the client reaches ping and TCP/443 but not DNS, and the audio qube gets the events when a client joins, is reset and leaves. I didn't test a real WireGuard tunnel, a running audio qube or IPv6 traffic, and the stand-ins I used instead are described with the full logs on PROOF_URL.

</details>

Written with AI assistance: AI models found these bugs, wrote the patch and this text, reviewed both and ran the tests on bare-metal Qubes OS 4.3.2, and the proof page lists the model for each step.

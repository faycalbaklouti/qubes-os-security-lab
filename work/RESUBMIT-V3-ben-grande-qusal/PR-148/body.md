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
- `admin.Events` silently filters the `audiovm` property events the audio qube should receive about its clients.

## What does this PR change
<!-- Issues must be referenced if they exist
https://docs.github.com/en/get-started/writing-on-github/working-with-advanced-formatting/using-keywords-in-issues-and-pull-requests
-->

For: https://github.com/ben-grande/qusal/issues/147 (the SshAgent item is not in this PR)

- Like wireguard-tools, `qvm-wireguard` strips whitespace and comments starting at `#`. It lowercases the first `Endpoint`. It accepts one host and one port from 1 to 65535. The host may only contain letters, digits, dots and dashes, or hex digits and colons inside brackets. Like `qvm-port-forward`, it checks the whole string with `case`, rejecting multiline replies. Anything else exits with "Endpoint (IP:Port) not found or invalid" before the qube is paused or its firewall is touched.
- Without `DNS=`, `50-sys-wireguard-var` drops only udp and tcp port 53 from client qubes. They use the same `custom-dnat` chain and match as the DNAT rules used with `DNS=`. `60-sys-wireguard-nat` flushes the chain on reload, preventing duplicate drops and removing them once `DNS=` is set.
- The sys-audio and sys-usb policies allow `property-pre-set`, `property-set`, `property-pre-reset` and `property-reset` for `audiovm`, with the same source, target and tag as the domain event rules. The policy arguments use `_` where the event name has `:`. core-admin moves the `audiovm-<name>` tag before filtering `property-set`, so only `property-pre-set` reaches the old audio qube when a client leaves. The code suggests `qvm-start-daemon` uses that event to stop the qube's `pacat-simple-vchan`.

Changes since your review on 11 Dec:

- The DNS drops moved from `custom-forward` to `custom-dnat`. The network hook that `qvm-wireguard` runs doesn't flush `custom-forward`, so drops accumulated and blocked DNS even after `DNS=` was added.
- The posted version accepted multiline replies because `grep` checked each line separately. `qvm-firewall` then refused the value, but only after the qube had been paused and its firewall emptied.
- The `bitcoin-clinet` typo fix is dropped because it isn't part of #147.

The host check only checks characters. `qvm-firewall` parses the address, even if the allowed characters form a malformed host.

Without `DNS=`, should the net qube drop only DNS from clients and forward everything else?

<details><summary><strong>Testing and verification</strong></summary>

I ran this on bare-metal Qubes OS 4.3.2 with throwaway qubes. I compared `main`, the posted head, this branch, and this branch with each commit reverted. On `main`, `Endpoint = 0.0.0.0/0:1-65535` became accept rules for every host and port, a client of a net qube without `DNS=` got no ping replies, and the audio qube got no `audiovm` events. On this branch, that endpoint is refused and the firewall stays unchanged, the client reaches ping and TCP/443 but not DNS, and the audio qube gets the events when a client joins, is reset and leaves. I didn't test a real WireGuard tunnel, a running audio qube or IPv6 traffic, and the stand-ins I used instead are described with the full logs on https://github.com/faycalbaklouti/qubes-os-security-lab/blob/238befc8d91f79741fbe705bbc307f693b392936/proofs/ben-grande__qusal__148-v3/README.md.

</details>

Written with AI assistance: AI models found these bugs, wrote the patch and this text, reviewed both and ran the tests on bare-metal Qubes OS 4.3.2, and the proof page lists the model for each step.

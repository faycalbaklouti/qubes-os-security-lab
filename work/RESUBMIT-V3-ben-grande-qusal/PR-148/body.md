## What does this PR aims to accomplish

Three fixes for #147, one per commit.

- `qvm-wireguard` puts the `Endpoint` from sys-wireguard into the qube's firewall without checking it. `Endpoint = 0.0.0.0/0:1-65535` becomes accept rules for every host and port. `Endpoint=198.51.100.7:51820` (no spaces) is reported as not found, and `Endpoint = [2001:db8::1]:51820` stops the script with `ip: unbound variable`.
- Without `DNS=` in `wireguard.conf`, the net qube drops all new client connections, not just DNS.
- `admin.Events` silently filters out clients' `audiovm` property events for the audio qube.

## What does this PR change
<!-- Issues must be referenced if they exist
https://docs.github.com/en/get-started/writing-on-github/working-with-advanced-formatting/using-keywords-in-issues-and-pull-requests
-->

For: https://github.com/ben-grande/qusal/issues/147 (the SshAgent item is not in this PR)

- Like wireguard-tools, `qvm-wireguard` strips whitespace and `#` comments. It lowercases the first `Endpoint`. It accepts one host and one port from 1 to 65535. Hosts allow only letters, digits, dots and dashes, or bracketed hex digits and colons. Like `qvm-port-forward`, it checks the whole string with `case`, rejecting multiline replies. Anything else exits with "Endpoint (IP:Port) not found or invalid" before the qube is paused or its firewall is touched.
- Without `DNS=`, `50-sys-wireguard-var` drops only udp and tcp port 53 from client qubes. The drops use the same `custom-dnat` chain and match as DNAT with `DNS=`. `60-sys-wireguard-nat` flushes the chain on reload, preventing duplicate drops and removing them once `DNS=` is set.
- The sys-audio and sys-usb policies allow `property-pre-set`, `property-set`, `property-pre-reset` and `property-reset` for `audiovm`, with the same source, target and tag as the domain event rules. The policy arguments use `_` where the event name has `:`. core-admin moves the `audiovm-<name>` tag before filtering `property-set`, so only `property-pre-set` reaches the old audio qube when a client leaves. The code suggests `qvm-start-daemon` uses that event to stop the qube's `pacat-simple-vchan`.

Changes since your review on 11 Dec:

- The DNS drops moved from `custom-forward` to `custom-dnat`. The network hook that `qvm-wireguard` runs doesn't flush `custom-forward`, so drops accumulated and still blocked DNS after `DNS=` was added.
- The posted version's `grep` checked each line separately and accepted multiline replies. `qvm-firewall` rejected them only after the qube was paused and its firewall emptied.
- The `bitcoin-clinet` typo fix is dropped because it isn't part of #147.

The script checks only characters, so `qvm-firewall` can still get a malformed host to parse.

Without `DNS=`, should the net qube drop only DNS from clients and forward everything else?

<details><summary><strong>Testing and verification</strong></summary>

On bare-metal Qubes OS 4.3.2, I used throwaway qubes to compare `main`, the posted head, this branch and each single-commit revert. On `main`, `Endpoint = 0.0.0.0/0:1-65535` became accept rules for every host and port, a client of a net qube without `DNS=` got no ping replies, and the audio qube got no `audiovm` events. On this branch, that endpoint is refused and the firewall stays unchanged, the client reaches ping and TCP/443 but not DNS, and the audio qube gets the events when a client joins, is reset and leaves. I didn't test a real WireGuard tunnel, a running audio qube or IPv6 traffic, and the stand-ins and full logs are documented at https://github.com/faycalbaklouti/qubes-os-security-lab/blob/83fd2d5a8f96a93ace0ff0e9cb964a57db52dc87/proofs/ben-grande__qusal__148-v3/README.md.

</details>

Written with AI assistance: AI models found these bugs, wrote the patch and this text, reviewed both and ran the tests on bare-metal Qubes OS 4.3.2, with nothing checked by hand, and the proof page lists the model for each step.

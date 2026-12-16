# Round 2 (patch) responses, author Claude Opus 5.5

Shortstat against `main` before this round (36c55ce..86cb4b1): 4 files, 28+/11-. After: see round 3 (the `case` block gains 2 lines for the third branch and the separate port extraction). Old PR head: 5 files, 41+/12-.

## BLOCKING

1. Malformed endpoints accepted (`51820`, `[::1]:extra:51820`). **Accepted, fixed in the owner (TOFU block of `qvm-wireguard`).** The unbracketed branch now needs a `:` (`*:*`); with no delimiter `ip` and `port` are empty and the existing "Endpoint (IP:Port) not found" path exits. The bracketed branch takes the host up to the first `]:` (`%%\]:*`) and the port as everything after it (`#*\]:`), so `[::1]:extra:51820` gives port `extra:51820` and fails the port check. New harness cases: `51820`, `[::1]:extra:51820`, `[::1]:51820]:51820`, all refused.
2. Character checks don't establish the address type. **Accepted for the wording, rejected for new structure checks.** The commit message now says exactly what the script checks ("one host and one port ...; the host has letters, digits, dots and dashes, or hex digits and colons inside brackets"), with no claim about IPv4 or IPv6 address types. A full address parser in shell would be new machinery (C3.2) for no gain in what the fix is for: any value that passes is a single `dsthost`, and `qvm-firewall` parses the address itself (`[abcd]:53` becomes the single host name `abcd`; it can't widen the rule to a network or a port range).
3. Live verification missing. **Accepted.** The end-to-end run on bare-metal Qubes OS 4.3.2 (perf3bm) is re-run on the final tree, with every arm (`main`, old head, `new`, and the tree with that part's commit reverted). It covers the firewall rules dom0 writes, event delivery on join, reset and leave plus a qube never assigned, and client traffic (ping, TCP/443, UDP/53, TCP/53) in a net qube on both reload paths and after `DNS=` is added. The CI checks are recorded with it.

## NON-BLOCKING

- Scope and `Related to #147`: **accepted**, kept.
- Parser wording: **accepted**: "Read the first Endpoint, strip comments and whitespace, and lowercase the value." No claim of matching wg's parser.
- DNS commit wording: **accepted**: "The firewall dropped all new client connections when the WireGuard configuration had no DNS=, because ...".
- Audio commit wording: **accepted**: "the audio qube missed assignment changes", and "The old audio qube needs the event sent before the tag moves".
- Endpoint wording "was not found": **accepted**: "The parser missed ...".

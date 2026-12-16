# FACTS: ben-grande/qusal#148 (revision of 16 Dec, tree effefb8824fdecc07512eacb74ab3761871b7edf)

Repository: ben-grande/qusal. Maintainer: Ben Grande (ben-grande). PR: https://github.com/ben-grande/qusal/pull/148, branch `fix/wireguard-endpoint-ssh-agent-audiovm`, base `main` (`ec65bd82`). Issue: #147 (ours). Kind and priority: `[bug:mid]`, no security impact claimed (ben noted that a compromised sys-wireguard can always name its own single endpoint).

Body layout: this repository's `.github/pull_request_template.md`, as ben fills it in for his own PRs (#115, #116, #118): the "Contribution checklist", then "What does this PR aims to accomplish", then "What does this PR change". Keep the template's text, its two headings and the HTML comment as they are. Checklist, all items checked and true: same licence as each modified file; contribution guidelines followed (pre-commit hooks run locally, committed locally); tested locally (on a Qubes OS 4.3.2 system, see below); committed locally, not through GitHub Web; documentation reviewed (no change needed: the policy files carry no README section, as in ben's own commits `c7c85fb` and `422ec06` that changed the same rules).

## What breaks (three problems from #147, one commit each)

1. `qvm-wireguard` (dom0) reads the WireGuard `Endpoint` from `sys-wireguard` and puts it straight into `qvm-firewall add accept dsthost=... dstports=...`.
   - `Endpoint = 0.0.0.0/0:1-65535` on `main` becomes accept rules for every host, udp and tcp ports 1-65535.
   - `Endpoint=198.51.100.7:51820` (no spaces) is not found on `main` ("Endpoint (IP:Port) not found"), and `Endpoint = [2001:db8::1]:51820` stops the script with `ip: unbound variable`.
2. `50-sys-wireguard-var`, when `wireguard.conf` has no `DNS=`, inserts a bare `drop` into the `custom-dnat` (nat prerouting) chain. That drops every new connection from client qubes, not only DNS: on `main`, a client's ping to the net qube gets no replies and no forwarded TCP/443 packet leaves.
3. The sys-audio and sys-usb policies don't let the audio qube receive the `audiovm` property events about its client qubes (`admin.Events` filters them silently, nothing is logged). Policy arguments must use `_` where the event name has `:` (`+property-set_audiovm`). core-admin moves the `audiovm-<name>` tag before `property-set` is filtered, so when a qube leaves an audio qube only `property-pre-set` still reaches the old one (`qvm-start-daemon` uses it to stop that qube's `pacat-simple-vchan`, from reading its code).

## The change

1. `qvm-wireguard`: read the first `Endpoint`, strip comments and whitespace, lowercase it. Accept it only as one host and one port from 1 to 65535: letters, digits, dots and dashes, or hex digits and colons inside brackets. The checks are shell `case` patterns on the whole string, as `validate_ipv4` and `validate_ipv6` in `qvm-port-forward` do, so a reply of several lines from the qube is refused too. Anything else stops before the qube is paused or its firewall is touched, with "Endpoint (IP:Port) not found or invalid: /etc/wireguard/wireguard.conf". The message doesn't print the rejected value, because it comes from the WireGuard qube and failed the checks. Stripping all whitespace and cutting at `#` matches how wireguard-tools reads the same line (`config_read_line()` in `src/config.c`).
2. `50-sys-wireguard-var`: without `DNS=`, insert `iifgroup 2 {udp,tcp} dport 53 drop` (ip and ip6) into `custom-dnat`, the same chain and match as the DNAT rules written when `DNS=` is set. `60-sys-wireguard-nat` flushes that chain on every reload, so the rules don't pile up and go away once `DNS=` is added.
3. sys-audio and sys-usb policies: four `admin.Events` rules for `+property-pre-set_audiovm`, `+property-set_audiovm`, `+property-pre-reset_audiovm`, `+property-reset_audiovm`, same source, target and tag as the existing domain event rules, before the existing deny.

## What changed since ben's review (11 Dec) and the 12 Dec version

- The code was written again and split into three commits; the `bitcoin-clinet` typo fix was dropped (not part of #147).
- DNS: the 12 Dec version put the drops in `custom-forward`. The network hook that `qvm-wireguard` runs after each change runs only 50 and 60, and 60 doesn't flush `custom-forward`, so those rules piled up on each run and kept blocking DNS after `DNS=` was added. The drops are now in `custom-dnat`. (ben's thread on this line said "Not sure, will have to check it later": the body should say plainly what the rule does now, so he can check it.)
- Endpoint: an upper-case host name is now lowercased instead of refused; a value with extra fields (`[::1]:extra:51820`, `51820` alone) is refused.
- Endpoint: the posted version (5d329b7a) checked the host and the port with `printf | grep`, which tests each line on its own, so it accepted an answer of several lines from the WireGuard qube (for example `198.51.100.7` + newline + `0.0.0.0/0:51820`) and passed it on to `qvm-firewall`. On Qubes OS 4.3.2 `qvm-firewall` then refused the value, after `qvm-wireguard` had paused the qube and emptied its firewall, so the posted version fails closed but leaves the qube paused with no rules. This revision checks the whole string with shell `case` patterns and rejects such answers before the qube is paused or its firewall touched. No firewall rule wider than the endpoint was observed on any arm for this case.

## Verification

- Where: bare-metal Qubes OS 4.3.2 dom0 (KSM off, boot_id 7824a2b8-eb42-41a8-83e8-a7c58072aefd), qubes-core-dom0 4.3.53, qubes-core-admin-client 4.3.36, qubes-core-qrexec-dom0 4.3.15, xen 4.19.6-7; throwaway qubes from fedora-44-xfce, all removed afterwards ("e2e-q148 qubes left: 0"). Run of 2026-12-16 07:23 UTC on the final tree effefb88 (log e2e-r5.log on the proof page; its environment block prints each arm's commit and tree).
- Arms: `main` (ec65bd82, tree 8642c322), the posted PR head (5d329b7a, tree 27b50961), this branch (bbd72b9c, tree effefb88), and this branch with one commit reverted: revA Endpoint (tree 22514416), revB audiovm (tree 308d0370), revC DNS (tree 19132024).
- qvm-wireguard: `Endpoint = vpn.example.com:51820` gives the same two accept rules plus drop on every arm. `Endpoint=198.51.100.7:51820`: main "Endpoint (IP:Port) not found", branch accept 198.51.100.7/32 udp/tcp 51820. `Endpoint = [2001:db8::1]:51820`: main "line 55: ip: unbound variable", branch accept 2001:db8::1/128. `Endpoint = 0.0.0.0/0:1-65535`: main accept any host udp/tcp 1-65535, branch "Endpoint (IP:Port) not found or invalid: /etc/wireguard/wireguard.conf" with the firewall unchanged. The revert arm matches main.
- Two-line answer from the WireGuard qube (an `awk` in the qube's /usr/local/bin prints `198.51.100.7` and `0.0.0.0/0:51820`): main, posted head and revA print "Firewalling e2e-q148-wg to reach only '198.51.100.7 / 0.0.0.0/0:51820'" and pass the value to `qvm-firewall add`, which fails with "ValueError: Invalid IP address: 198.51.100.7 / 0.0.0.0"; the qube is left paused with an empty firewall. Branch: "Endpoint (IP:Port) not found or invalid", the qube isn't paused and the firewall is unchanged.
- audiovm events (subscriber on qubesd's socket as the audio qube): main and revB none; branch property-set on join, property-pre-reset on reset, property-set on join again, property-pre-set (newvalue dom0) on leave, none for a qube never assigned. No journal lines for filtered events. qubes-policy-lint OK on every arm.
- No DNS= in a net qube (client: ping, 3x TCP/443, 3x UDP/53, 3x TCP/53; counted as client packets forwarded to a dummy uplink): main and revC 0/2 ping replies and 0 forwarded packets; branch 2/2 ping, 3 TCP/443, 0 DNS, on the network-hook path and after a full reload. After DNS= is added: branch 3/3/3; posted head still 0 DNS (its custom-forward drops stay: 4/4 rules after two hook runs, 2/2 after DNS= is added).
- Harness (aws2): pytest of qvm-wireguard with stubbed qvm-* tools, 22 cases (3 of them a stubbed qube that answers with several lines): tree effefb88 22 passed under mawk and gawk; main 15 failed; posted head 6 failed (the 3 multi-line cases, an upper-case host, trailing junk, `[::1]:51820]:51820`); round-4 candidate b7df35c0 3 failed (the multi-line cases). qrexec policy parser: both rendered policy files parse with the four rules.
- CI checks on each commit: shell-lint (shellcheck -o all, 78 columns), unicode-lint, spell-lint, editorconfig-checker; gitlint on the range; reuse lint.

## Limits

- No real WireGuard tunnel: the test net qube has no `wg-quick`, and a dummy interface with a default route stands in for the tunnel.
- No running audio qube: the events were received by a subscriber on qubesd's socket as the audio qube, not by `qvm-start-daemon`.
- IPv6 traffic was not sent (the test qubes have no IPv6 uplink); the ip6 rules were checked by count.
- The sys-usb copy of the policy was checked with the qrexec policy parser only.
- Only the first `Endpoint` is firewalled, as before (one peer).
- The host check is a character allow-list (letters, digits, dots and dashes; hex digits and colons in brackets), not a full address parser: a malformed host made of those characters is passed to `qvm-firewall`, which parses it.

## References

- Related to #147 (the SshAgent item of #147 is not in this PR; ben suggested a filter upstream). The commits end with `For: https://github.com/ben-grande/qusal/issues/147`, ben's own trailer form.
- Proof page: PROOF_URL

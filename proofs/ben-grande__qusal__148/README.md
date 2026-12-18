# ben-grande/qusal#148: end-to-end record of the head of 12 Dec, `5d329b7`

The test compared qusal main with the 12 Dec PR head on bare-metal Qubes OS 4.3.2. With the PR, `qvm-wireguard` refuses an `Endpoint` of `0.0.0.0/0:1-65535`, which `main` turns into a firewall rule for any host and port. It also accepts an endpoint written without spaces and an IPv6 endpoint. A subscriber acting as the audio qube received the `audiovm` property events of its clients, and a WireGuard qube without `DNS=` dropped only DNS instead of every new client connection.

The pull request is open on 18 Dec 2026. `5d329b7` was its head after the first review, on 12 Dec. The pull request was revised again on 16 Dec, and its description now links [the test record of that revision](../ben-grande__qusal__148-v3/README.md).

## Result

| Check | `main` | PR head |
|---|---|---|
| `qvm-wireguard`, `Endpoint = vpn.example.com:51820` (normal use) | accept vpn.example.com udp/tcp 51820, then drop | same |
| `qvm-wireguard`, `Endpoint=198.51.100.7:51820` (no spaces) | `Endpoint (IP:Port) not found`, firewall not changed | accept 198.51.100.7/32 udp/tcp 51820, then drop |
| `qvm-wireguard`, `Endpoint = [2001:db8::1]:51820` | `line 55: ip: unbound variable`, firewall not changed | accept 2001:db8::1/128 udp/tcp 51820, then drop |
| `qvm-wireguard`, `Endpoint = 0.0.0.0/0:1-65535` | accept any host udp/tcp 1-65535 | `Invalid Endpoint host/IPv4 address: 0.0.0.0/0`, firewall not changed |
| audio qube subscribed to `admin.Events`, a qube joins then leaves it | no audiovm events | `property-set` on join, `property-pre-set` (newvalue dom0) on leave |
| netvm without `DNS=`, client ping to the netvm | 0 of 2 received | 2 of 2 received |
| same, client traffic forwarded to the uplink: TCP/443, UDP/53 | 0, 0 packets leave | 3, 0 packets leave |

## Setup

- PR head tested: `5d329b7a163b64f1c02011f53eee2f5e10adc0e8`. Before: qusal `main` `ec65bd82b62600d336563e4462609b6831d3f84b`.
- Both runs used the real files from each tree, `qvm-wireguard`, `50-sys-wireguard-var`, `60-sys-wireguard-nat` and `sys-audio/files/admin/policy/default.policy`, on throwaway qubes that were removed afterwards.
- Qubes OS 4.3.2 dom0 on bare metal, with `qubes-core-dom0-4.3.53-1.fc41`, `qubes-core-admin-client-4.3.36-1.fc41`, `qubes-core-qrexec-dom0-4.3.15-1.fc41` and `xen-4.19.6-7.fc41`. KSM was off, and nothing here depends on timing or memory.
- The test qubes are AppVMs of `fedora-44-xfce` (kernel 6.18.64). In the logs their names begin with `e2e-I-`. [`env.txt`](env.txt) has the file hashes.

## How each part ran

Part A uses [`run-e2e.sh`](run-e2e.sh), parts B and C [`run-bc.sh`](run-bc.sh).

- A: dom0 runs `qvm-wireguard` against a running qube whose `/home/user/wireguard.conf` has the `Endpoint` line, then `qvm-firewall <qube> list`. The qube has no `wg-quick`, so the last step of the script (restart the tunnel) exits 127 after the firewall is written.
- B: the `admin.Events` rules of the real sys-audio policy, rendered for an audio qube, are installed as a dom0 policy file. A subscriber connects to the socket of qubesd as the audio qube, which applies the same per-event policy filter as for a real audio qube. Meanwhile dom0 sets the `audiovm` of a client qube to the audio qube, then to `dom0`, then resets it. Nothing was logged in the journal for the filtered events.
- C: in a qube with `provides_network`, `50-sys-wireguard-var` runs with a `wireguard.conf` that has no `DNS=`. Then `nft -f 60-sys-wireguard-nat` loads the result, as qusal does. A dummy interface with a default route stands in for the tunnel, and its TX counter shows which forwarded packets leave. A client qube uses it as netvm.

## Not covered

- No real WireGuard tunnel. The test qube has no `wg-quick`, part C uses a dummy uplink, and `55-sys-wireguard-tunnel` was not run.
- No running audio qube. A subscriber on the qubesd socket received the events, not `qvm-start-daemon`. That `qvm-start-daemon` stops the `pacat-simple-vchan` of the qube on `property-pre-set` comes from reading its code (`on_property_audiovm_set`).
- The sys-usb copy of the policy has the same four lines. It was linted in the harness run but not exercised live.

## Other files

- [`harness-tests.txt`](harness-tests.txt): pytest of `qvm-wireguard` with stubbed `qvm-*` tools, where 9 of 11 tests fail on `main` and 11 of 11 pass on the PR. It also has shellcheck, the qrexec policy parser on both policy files, and `nft -f` in a network namespace.
- [`e2e-A.log`](e2e-A.log) and [`e2e-bc.log`](e2e-bc.log): raw logs. The end of `e2e-A.log` shows another test on the same host restarting qubesd during qube removal, after part A finished.
- [`qusal-pr148-5d329b7.patch`](qusal-pr148-5d329b7.patch): the tested commit.
- [`run-all.sh`](run-all.sh) and [`test_qvm_wireguard.py`](test_qvm_wireguard.py): the harness run behind `harness-tests.txt`, and its pytest file, which runs `qvm-wireguard` against stub `qvm-*` tools.
- [`traces.md`](traces.md) and [`tested-paragraph.md`](tested-paragraph.md): the traces and test summary for the PR description.

Models used: text of this page by Claude Opus 5.5, cut-only review by GPT 6.3 Astra, earlier steps by models this record does not name.

Written with AI assistance.

# ben-grande/qusal#148: end-to-end record

PR head tested: `5d329b7a163b64f1c02011f53eee2f5e10adc0e8`. Before: qusal `main` `ec65bd82b62600d336563e4462609b6831d3f84b`.
Both runs used the real files from each tree (`qvm-wireguard`, `50-sys-wireguard-var`, `60-sys-wireguard-nat`, `sys-audio/files/admin/policy/default.policy`) on throwaway qubes that were removed afterwards.

Environment: Qubes OS 4.3.2 dom0 on bare metal, KSM off.
`qubes-core-dom0-4.3.53-1.fc41`, `qubes-core-admin-client-4.3.36-1.fc41`, `qubes-core-qrexec-dom0-4.3.15-1.fc41`, `xen-4.19.6-7.fc41`. Test qubes are AppVMs of `fedora-44-xfce` (kernel 6.18.64). See `env.txt` for file hashes.

## Results

| Check | main | PR head |
|---|---|---|
| `qvm-wireguard`, `Endpoint = vpn.example.com:51820` (normal use) | accept vpn.example.com udp/tcp 51820, then drop | same |
| `qvm-wireguard`, `Endpoint=198.51.100.7:51820` (no spaces) | `Endpoint (IP:Port) not found`, firewall not changed | accept 198.51.100.7/32 udp/tcp 51820, then drop |
| `qvm-wireguard`, `Endpoint = [2001:db8::1]:51820` | `line 55: ip: unbound variable`, firewall not changed | accept 2001:db8::1/128 udp/tcp 51820, then drop |
| `qvm-wireguard`, `Endpoint = 0.0.0.0/0:1-65535` | accept any host udp/tcp 1-65535 | `Invalid Endpoint host/IPv4 address: 0.0.0.0/0`, firewall not changed |
| audio qube subscribed to `admin.Events`, a qube joins then leaves it | no audiovm events | `property-set` on join, `property-pre-set` (newvalue dom0) on leave |
| netvm without `DNS=`, client ping to the netvm | 0 of 2 received | 2 of 2 received |
| same, client traffic forwarded to the uplink: TCP/443, UDP/53 | 0, 0 packets leave | 3, 0 packets leave |

## How each part ran (scripts: `run-e2e.sh` part A, `run-bc.sh` parts B and C)

- A: dom0 runs `qvm-wireguard e2e-I-wg` against a running qube whose `/home/user/wireguard.conf` has the Endpoint line, then `qvm-firewall e2e-I-wg list`. The qube has no `wg-quick`, so the script's last step (restart the tunnel) exits 127 after the firewall is written.
- B: the `admin.Events` rules of the real sys-audio policy, rendered for an audio qube `e2e-I-aud`, are installed as a dom0 policy file. A subscriber connects to qubesd's socket as `e2e-I-aud` (the same per-event policy filter qubesd applies to a real audio qube) while dom0 sets `e2e-I-cli`'s `audiovm` to `e2e-I-aud`, then to `dom0`, then resets it. Nothing was logged in the journal for the filtered events.
- C: in a qube with `provides_network`, `50-sys-wireguard-var` runs with a `wireguard.conf` that has no `DNS=`, then `nft -f 60-sys-wireguard-nat` loads the result as qusal does. A dummy interface with a default route stands in for the tunnel; its TX counter shows which forwarded packets leave. A client qube uses it as netvm.

## Not covered

- No real WireGuard tunnel (the test qube has no `wg-quick`; part C uses a dummy uplink) and `55-sys-wireguard-tunnel` was not run.
- No running audio qube: the events were received by a subscriber on qubesd's socket, not by `qvm-start-daemon`. That `qvm-start-daemon` stops the qube's `pacat-simple-vchan` on `property-pre-set` comes from reading its code (`on_property_audiovm_set`).
- The sys-usb copy of the policy has the same four lines; it was linted in the harness run but not exercised live.

## Other files

- `harness-tests.txt`: pytest of `qvm-wireguard` with stubbed `qvm-*` tools (main 9 of 11 fail, PR 11 of 11 pass), shellcheck, qrexec policy parser on both policy files, `nft -f` in a network namespace.
- `e2e-A.log`, `e2e-bc.log`: raw logs. The end of `e2e-A.log` shows qubesd being restarted by another test on the same host while the test qube was removed; part A had finished by then.
- `qusal-pr148-5d329b7.patch`: the tested commit.

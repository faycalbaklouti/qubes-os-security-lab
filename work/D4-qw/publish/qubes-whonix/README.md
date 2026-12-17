# onion-grater HS_DESC filter on Qubes-Whonix (Whonix/onion-grater#16)

The same cases as the KVM run, repeated on Qubes-Whonix: a Whonix-Gateway 18 qube serving two
Whonix-Workstation 18 qubes on Qubes OS 4.3.2, on bare metal, with real Tor traffic. The results match the
KVM run. With the PR #16 head, workstation A sees the onion service workstation B publishes and the onions
B looks up. With the fix, A sees none of it, and B still gets every event it needs.

## Result (run 2; run 1 gave the same counts)

| Case | PR #16 head `9a658c5` (before) | PR #16 head + fix (after) |
|---|---|---|
| `40_bisq`: events A got about B's new onion | 16 `UPLOAD` + 16 `UPLOADED` | none |
| `40_bisq`: events A got about B's two `HSFETCH` lookups | `RECEIVED` + 6 `FAILED` | none |
| `40_bisq`: B's own events | 16 `UPLOAD`, 16 `UPLOADED`, `RECEIVED`, 6 `FAILED` | the same |
| `40_onionshare`: events A got about B's onion | 2 `CREATED`, 16 `UPLOAD`, 16 `UPLOADED` | none |
| `40_onionshare`: B's `create_ephemeral_hidden_service(await_publication=True)` | completed in 1.5 s | completed in 1.4 s (run 1: 1.5 s) |
| B visits an onion over SOCKS that A never looked up | A got `RECEIVED` | A got nothing |
| Known limit: A sends `HSFETCH X`, `SIGNAL NEWNYM`; B then visits X | A got `RECEIVED X` | A got `RECEIVED X` (limit reproduced) |
| `--complain` with `40_bisq` | A got all 39 events | A got all 39 events (unchanged) |
| Browsing from A and B (check.torproject.org API, www.torproject.org) | `IsTor: true`, HTTP 200 | `IsTor: true`, HTTP 200 |
| onion-grater tracebacks in the journal | 0 | 0 |

The template's own onion-grater (`3:14.4-1`, the same file as in the KVM image, sha256 `c62deb7f...`)
behaves like the PR #16 head (`run2/traces/shipped-bisq.txt`).

In run 1, A got 40 events instead of 39 with the shipped and PR #16 head code. The extra one was a
`RECEIVED` for an onion that neither test client looked up (a different address each time). Something else
on the gateway's Tor fetched it, most likely sdwdate, which uses onion time sources; we didn't check which
qube. With the fix, A got 0 events in both runs, so that lookup was hidden from A as well.

## Setup

Evidence tier: live, real Qubes-Whonix qubes, real Tor network, Qubes OS 4.3.2 on bare metal
(Xen 4.19.6, 6 CPUs, 32 GiB). KSM was off in dom0 (`/sys/kernel/mm/ksm/run` = 0); no timing or memory claims
are made anyway. Full versions are in `versions.out`.

| | |
|---|---|
| dom0 | Qubes 4.3.2, `xen-hypervisor-4.19.6-7.fc41`, `qubes-core-dom0-4.3.53`, `qubes-core-qrexec-dom0-4.3.15`, kernel `6.18.66-2` |
| Templates | `whonix-gateway-18` `4.3.0-202611100908` and `whonix-workstation-18` `4.3.0-202611111934`, the newest builds in `templates-community` on 12 Dec 2026 (`templates-community-testing` had nothing newer), installed with `qvm-template install`, signatures checked |
| Gateway qube `e2e-d4qw-gw` | AppVM of `whonix-gateway-18`, `provides_network=True`, tag `anon-gateway`, `onion-grater 3:14.4-1`, `tor <version>-0+deb13u1`, `qubes-whonix 1:25.7-1`, `whonix-firewall 3:19.5-1`, IP 10.137.0.5 |
| Workstation qubes `e2e-d4qw-wsa` (A), `e2e-d4qw-wsb` (B) | AppVMs of `whonix-workstation-18`, `netvm=e2e-d4qw-gw`, tag `anon-vm`, `python3-stem 1.8.2-1.1`, IPs 10.137.0.6 and 10.137.0.7 |

onion-grater ran as the shipped Qubes-Whonix service
(`/usr/lib/onion-grater --listen-interface eth1 --listen-port 9051`, merger in `ExecStartPre`). The workstations
reached it at the gateway's Qubes address 10.137.0.5:9051 (their default gateway). onion-grater
told the two workstations apart by their Qubes source addresses. Profiles were enabled with
`onion-grater-add 40_bisq` or `onion-grater-add 40_onionshare` and merged with `30_whonix-default.yml`.
Each variant was installed over the packaged files with `gw.sh install`. The tested files are the same as in the
KVM run (`../tested-files.sha256`): before = PR #16 head `b7219527...` (`/usr/lib/onion-grater`), after =
`cc7588b1...`.

One difference from a normal install: this host has no `sys-net`, so the gateway qube had no netvm. Tor's
only uplink was `Socks5Proxy 127.0.0.1:1080` inside the gateway. That port forwarded over qrexec to a small
SOCKS5 service in dom0 (`scripts/gw-uplink.sh`, `scripts/e2e_d4qw.Socks`), allowed for this one qube only.
It changes only how Tor reaches its relays. The workstation-to-gateway path that onion-grater filters is the
normal Qubes-Whonix one. The service, its policy file, the qubes and both templates were removed after the run.

## Commands

In dom0: `bash run-d4qw.sh all` (`scripts/run-d4qw.sh`), then `bash run-d4qw.sh cleanup`. Inside the
workstations, the client commands are the same as in the KVM run, with control host 10.137.0.5
(`run2/traces/*.txt` shows each one with its output).

## Files

- `run2/all.log`, `run1/all.log`: the whole run, including `gw.sh install` output (file hashes, active profile,
  `ExecStart`) for every case.
- `run*/traces/*.txt`: per case, the commands, client output and every `HS_DESC` event each workstation received.
- `run*/summary.json`: counts computed by `scripts/analyze.py`. `run*/*.A.json`, `*.B.json`: raw client records.
  `*.onion-grater.journal`: `journalctl -u onion-grater` for each case.
- `versions.out`: dom0, template and package versions, KSM state, and the uplink configuration.
- `templates.txt`: how the templates were installed.
- `main-lab-attempt/`: an earlier try on the nested lab the same day. There the gateway qube started, but
  qrexec calls took minutes and Tor stopped at 45% with TLS handshake failures, so the run was moved to bare metal.

## Not covered

- A normal `sys-net` / `sys-firewall` uplink for the gateway (see Setup).
- Real Bisq 2, Haveno, Cwtch or OnionShare applications. The clients send the same control commands.
- The 1-second hold under a slow Tor. Tor answered every command well within it here.

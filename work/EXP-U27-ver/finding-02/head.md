# qubes-core-agent-linux: forwarding is enabled although qubes-firewall failed to start (live test, with a fix)

**Result: confirmed on stock Qubes OS 4.3.2, and fixed by a 13-line change.** When `qubes-firewall` fails to start in
a net qube, `qubes-network` still turns IP forwarding on. The `qubes-firewall` tables do not exist then, so
everything a client's firewall rules forbid passes for as long as the service keeps failing. With the change,
forwarding stays off until the firewall is up and then comes up by itself. With the stock files written back, the
packets pass again.

No qube behind the net qube can cause this. The start has to fail inside the net qube itself: a missing Python
module (QubesOS/qubes-issues#9238), a failing `nft`, a broken update. It is one case of the open request
QubesOS/qubes-issues#2248 (fail closed when a firewall service fails). No security impact beyond that is claimed.

| Arm | Files in the template | Forbidden packets that reached the upstream qube (UDP .77 / UDP .78 / TCP SYN) | Allowed flow | `ip_forward` | `qubes-firewall` tables |
|---|---|---|---|---|---|
| Baseline | stock `qubes-core-agent-networking` 4.3.48-1 | @STOCK@ | @STOCK_OK@ | 1 | missing |
| Patched | the two changed files | @PATCHED@ | @PATCHED_OK@ | 0 | missing |
| Reverted | the stock files again | @REVERTED@ | @REVERTED_OK@ | 1 | missing |

Evidence tier: live, nested Qubes OS 4.3.2 lab (Xen in KVM, KSM on at L0). The result is whether packets pass at
all, not a timing. The changed files were installed over the packaged ones in a clone of the `fedora-44-xfce`
template; the RPM was not rebuilt, and a Debian template was not tested.

## What is tested

- Topology: client qube, firewall qube (runs `qubes-firewall`), upstream qube (provides network to the firewall
  qube). The client's rules are `accept udp 203.0.113.10:9999`, then `drop`.
- The client sends ten rounds per second: one UDP packet to the allowed address ("allowed flow"), one to
  198.51.100.77, one to 198.51.100.78, and every fifth round a TCP SYN to 198.51.100.77:80. The last three are
  forbidden by its rules. Every packet uses a new socket.
- The upstream qube captures with tcpdump (`upstream.pcap`) and decodes the same packets from an `AF_PACKET` socket;
  dom0 stamps each decoded line (`arrivals.log`). `pcap-check.txt` in each run compares the two records.
- The start failure: a `sitecustomize.py` in the firewall qube's `/usr/local` makes `import qubesdb` fail in
  `/usr/bin/qubes-firewall` only, while a flag file exists (`tools/sitecustomize.py`). The daemon exits before it
  creates its tables and before it reports READY, like a `qubes-firewall` with a missing Python module. With the
  flag set to `once`, only the first start fails.
- One run: the client is sending; the firewall qube is shut down and started again with the flag set. "The
  window" runs from the return of `qvm-start` until the test repairs the service 45 to 65 s later: it removes the
  flag, restarts `qubes-firewall`, starts `qubes-network`, and observes 13 s more. Snapshots of the service states,
  `ip_forward` and the nft tables are taken inside the firewall qube after boot, 20 s and 40 s later, and after the
  repair (`fw-state-*.txt`).

Run names: `stock` = packaged files, `final` = this change, `reverted2` = the packaged files written back after it.
The runs named `reviewed`, `requires` and `reverted` belong to two alternatives that were tested first and are not
proposed (last section).

## The change

`vm-systemd/network-proxy-setup.sh` does not enable forwarding while `qubes-firewall.service` is `failed` or waiting
for its automatic restart, and `vm-systemd/qubes-network.service` gets `Restart=on-failure` and `RestartSec=5s`, the
two lines `qubes-firewall.service` already has (`patch/`). A service that is turned off, was never started or was
stopped by hand is `inactive`, and nothing changes for it. The journal of the firewall qube in run `f2-final-once`
shows the sequence when only the first start fails:

```
@JOURNAL_ONCE@
```

## Runs with the stock files and with the change

Counts are packets that reached the upstream qube, from `arrivals.log`, between the events dom0 logged
(`tools/f2-readme-tables.py` prints these tables from the run folders).


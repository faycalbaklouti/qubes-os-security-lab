## Where it ran

Bare-metal Qubes OS 4.3.2 (real Xen, no nesting), KSM off in dom0 (`/sys/kernel/mm/ksm/run` = 0). Versions from `out/versions.txt`:
Xen 4.19.6 (`xen-hypervisor-4.19.6-7.fc41`), dom0 kernel `6.18.66-2.qubes.fc41`, `qubes-core-dom0-4.3.53-1`, `qubes-core-dom0-linux-4.3.26-1`, `qubes-core-qrexec-dom0-4.3.15-1`, `qubes-db-dom0-4.3.3-1`.
Test qubes use the Fedora 44 template (`python3-3.14.10`, `curl-8.18.0`, kernel `6.18.66-2`). dom0 package freshness against latest + security-testing was not re-checked for this run (the host's qubes have no network).

Throwaway qubes, all removed afterwards:

| Topology | Qubes |
|---|---|
| normal | `e2e-mv2t-cli` (client, 10.137.0.8) -> `e2e-mv2t-fw` (Mirage firewall, PVH, 64 MB, 10.137.0.7) -> `e2e-mv2t-net` (netvm without uplink, 10.137.0.6) |
| OpenBSD-like (README "Configure firewall with OpenBSD-like netvm") | `e2e-mv2t-cli2` (client, 10.137.0.12) -> `e2e-mv2t-fw2` (Mirage firewall, `netvm` empty, `kernelopts '--ipv4=10.137.0.10 --ipv4-gw=10.137.0.11'`) <- `e2e-mv2t-gw` (Fedora qube at 10.137.0.11 whose `netvm` is the firewall; it stands in for the OpenBSD HVM) |

The netvm (or the gateway qube) runs `responder.py`: DNS on 10.139.1.1:53 over UDP and TCP (`evil.example` -> 198.51.100.66, `nx.example` -> NXDOMAIN, `nodata.example` -> no A record, both with an SOA in the authority section, `nxnosoa.example` -> NXDOMAIN without an SOA, any other name -> 198.51.100.7; silent while `/run/dns-silent` exists; every query is logged), a UDP echo on 198.51.100.7:9999 and HTTP on 198.51.100.7:80. The three negative-answer names were added to the resolver before `plan3.txt` ran; no earlier case queries them. `sniff.py` in the same qube records every frame whose source is the firewall's address, so each case shows what actually left the firewall.

Each case (`case.sh`): set the firewall kernel, set the client's rules with `qvm-firewall`, boot the firewall (and the gateway qube for the OpenBSD-like topology) and the client, run the probes from the client (`client.py`), then save the capture, the resolver log and the firewall console. `reload.sh` changes the client's rules while the firewall runs. The cases are listed in `scripts/plan.txt`, `scripts/plan2.txt` (main + #243 + #244 merged) and `scripts/plan3.txt` (negative DNS answers); raw output per case is in `out/<case>/`.

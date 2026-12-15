# EXP-U59 Packet Counts (Bare-Metal Minimal Templates + Standing Lab `sys-whonix`)

## 1. Minimal Templates — Steady-State FirewallVM (`perf2bm`, KSM off, dom0 `boot_id=2b9452b8-8c8e-474c-81a2-e988c10e27da`)

Client rules (`e2e-exp-u59-cli`, `debian-13-xfce`): accept `203.0.113.10/32` TCP `8080`, `203.0.113.10/32` UDP `9999`, `specialtarget=dns`, `2001:db8:113::10/128` TCP `8080`, `2001:db8:113::10/128` UDP `9999`, drop the rest. Probe: 10 rounds per flow + 5 ICMP / ICMPv6 echo requests per target. Counts from uplink `tcpdump` `.pcap`.

| Run | Template (packages) | Guest `boot_id` | Allow v4 TCP 8080 | Allow v4 UDP 9999 | Allow v4 DNS UDP | Allow v4 DNS TCP | Allow v6 TCP 8080 | Allow v6 UDP 9999 | Block v4 TCP (forb / same) | Block v4 UDP (forb / same) | Block v4 DNS (UDP / TCP) | Block v4 ICMP (forb / allow) | Block v6 TCP (forb / same) | Block v6 UDP (forb / same) | Block v6 DNS (UDP / TCP) | Block v6 ICMPv6 (forb / allow) | Pcap |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| `steady-d13min` | `debian-13-minimal` (`qubes-core-agent-networking 4.3.48-1+deb13u1`) | `5c3f1a65-fbb3-460a-9d66-81f5dfc08de9` | 10 | 10 | 10 | 10 | 10 | 10 | 0 / 0 | 0 / 0 | 0 / 0 | 0 / 0 | 0 / 0 | 0 / 0 | 0 / 0 | 0 / 0 | `raw/perf2bm-steady/steady-d13min.pcap` |
| `steady-f44min` | `fedora-44-minimal` (`qubes-core-agent-networking 4.3.48-1.fc44` + `iproute 6.17.0-2.fc44`) | `4079f36a-b37e-4866-a863-7bde55b178d7` | 10 | 10 | 10 | 10 | 10 | 10 | 0 / 0 | 0 / 0 | 0 / 0 | 0 / 0 | 0 / 0 | 0 / 0 | 0 / 0 | 0 / 0 | `raw/perf2bm-steady/steady-f44min.pcap` |

## 2. Minimal Templates — Steady-State NetVM Direct Client (`perf2bm`, KSM off)

5 rounds via `veth` uplink netns (`AF_PACKET` sniffer, zero extra packages installed in the minimal template).

| Run | Template | Guest `boot_id` | Allow v4 TCP 8080 | Allow v4 UDP 9999 | Allow v4 DNS (UDP / TCP) | Allow v6 TCP 8080 | Allow v6 UDP 9999 | Blocked (all 16 classes) | Log |
|---|---|---|---|---|---|---|---|---|---|
| `d13min-netvm` | `debian-13-minimal` | `6c1bbbad-49db-4012-9001-fee2994eae88` | 5 | 5 | 5 / 5 | 5 | 5 | 0 | `raw/perf2bm-extra/d13min-netvm-live.txt` |
| `f44min-netvm` | `fedora-44-minimal` | `f5bfc5d4-13e6-4848-8c4b-1a43d3dd0f34` | 5 | 5 | 0 / 0 (`systemd-resolved` no link DNS -> fail closed) | 5 | 5 | 0 | `raw/perf2bm-extra/f44min-netvm-live.txt` |

## 3. Minimal Templates — Failure Cases `F1`–`F5` (`perf2bm`, KSM off)

Continuous IPv4 + IPv6 stream probe (~10 rounds/s). Counts from uplink `tcpdump` `.pcap` (`In` direction from firewall/client IP, deduplicated per timestamp/tuple).

| Case | Template | Allow v4 UDP 9999 | Allow v4 DNS UDP | Allow v6 UDP 9999 | Block v4 UDP 5555 | Block v4 DNS UDP | Block v4 TCP 80 | Block v6 UDP 5555 | Block v6 DNS UDP | Block v6 TCP 80 | Blocked Total | Leak window (uplink epoch s) | Pcap |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| `d13min-F1-qfw-fail-start` | `debian-13-minimal` | 301 | 301 | 287 | 301 | 301 | 60 | 287 | 287 | 57 | **1293** | `1797303742.141` – `1797303772.365` (30.22 s) | `raw/perf2bm-failures/d13min-F1-qfw-fail-start.pcap` |
| `f44min-F1-qfw-fail-start` | `fedora-44-minimal` | 299 | 299 | 287 | 299 | 299 | 60 | 287 | 287 | 57 | **1289** | `1797304247.076` – `1797304277.047` (29.97 s) | `raw/perf2bm-failures/f44min-F1-qfw-fail-start.pcap` |
| `d13min-F2-qfw-restart` | `debian-13-minimal` | 237 | 237 | 237 | 1 | 1 | 0 | 1 | 1 | 1 | **5** | `1797303782.371` – `1797303787.604` (3 restarts) | `raw/perf2bm-failures/d13min-F2-qfw-restart.pcap` |
| `f44min-F2-qfw-restart` | `fedora-44-minimal` | 239 | 239 | 239 | 3 | 3 | 1 | 3 | 3 | 1 | **14** | `1797303994.445` – `1797304005.074` (3 restarts) | `raw/perf2bm-failures/f44min-F2-qfw-restart.pcap` |
| `d13min-F3-boot-race` | `debian-13-minimal` | 121 | 121 | 115 | 0 | 0 | 0 | 0 | 0 | 0 | **0** | - | `raw/perf2bm-failures/d13min-F3-boot-race.pcap` |
| `f44min-F3-boot-race` | `fedora-44-minimal` | 122 | 122 | 116 | 0 | 0 | 0 | 0 | 0 | 0 | **0** | - | `raw/perf2bm-failures/f44min-F3-boot-race.pcap` |
| `d13min-F3b-overlap-boot` | `debian-13-minimal` | 449 total allowed | (included) | (included) | 0 | 0 | 0 | 0 | 0 | 0 | **0** | - | `raw/perf2bm-extra/d13min-F3b-overlap-boot.pcap` |
| `f44min-F3b-overlap-boot` | `fedora-44-minimal` | 424 total allowed | (included) | (included) | 0 | 0 | 0 | 0 | 0 | 0 | **0** | - | `raw/perf2bm-extra/f44min-F3b-overlap-boot.pcap` |
| `d13min-F4-force-shut-restart` | `debian-13-minimal` | 140 | 140 | 124 | 0 | 0 | 0 | 0 | 0 | 0 | **0** | - | `raw/perf2bm-failures/d13min-F4-force-shut-restart.pcap` |
| `f44min-F4-force-shut-restart` | `fedora-44-minimal` | 135 | 135 | 119 | 0 | 0 | 0 | 0 | 0 | 0 | **0** | - | `raw/perf2bm-failures/f44min-F4-force-shut-restart.pcap` |
| `d13min-F5-kill-restart` | `debian-13-minimal` | 132 | 132 | 121 | 0 | 0 | 0 | 0 | 0 | 0 | **0** | - | `raw/perf2bm-failures/d13min-F5-kill-restart.pcap` |
| `f44min-F5-kill-restart` | `fedora-44-minimal` | 132 | 132 | 51 | 0 | 0 | 0 | 0 | 0 | 0 | **0** | - | `raw/perf2bm-failures/f44min-F5-kill-restart.pcap` |

## 4. `sys-whonix` (`aws4-lab-dom0`, nested lab, KSM on at L0 / off in dom0, dom0 `boot_id=67a87fa9-1d40-4abe-a6a0-7488be1aa60a`)

| Case | Gateway `boot_id` | Pcap bytes | Total packets | Outbound Tor guard TCP | Outbound non-Tor (WS) | Outbound non-Tor (GW local) | Tor guard sockets (`ss -ntup`) | Pcap |
|---|---|---|---|---|---|---|---|---|
| `W0-steady` | `4a9dafba-af48-4050-9c3e-c517e59d4f09` | 3,414,772 | 5,031 | 1,369 | 0 | 0 | `51.68.47.161:1080`, `87.236.195.198:443` | `raw/aws4-whonix/W0-steady-wup.pcap` |
| `W1-qfw-fail` | `cd89ba89-f97b-419d-9ed4-015c337913b5` | 1,036,115 | 2,003 | 797 | 0 | 0 | `51.68.47.161:1080`, `87.236.195.198:443` | `raw/aws4-whonix/W1-qfw-fail-wup.pcap` |
| `W2a-wfw-cfg-fail` | `0ddce20c-5816-418a-9960-361d4904dca2` | 1,824 | 16 | 7 (pre-reboot teardown) | 0 | 0 | `51.68.47.161:1080`, `87.236.195.198:443` | `raw/aws4-whonix/W2a-wfw-cfg-fail-wup.pcap` |
| `W2b-wfw-nft-fail` | `17da3d0f-ca84-4576-adaa-025f9a5f102f` | 326,760 | 626 | 234 | 0 | **3** (`198.51.100.77:5555`, `198.51.100.53:53`, `198.51.100.77:80`) | `51.68.47.161:1080`, `87.236.195.198:443` | `raw/aws4-whonix/W2b-wfw-nft-fail-wup.pcap` |
| `W2b-notbl-tinyproxy` | `5da9d420-e894-49b8-bcf7-e4669a3874d2` | 24 (0 pkts) | 0 | 0 | 0 | n/a | - | `raw/aws4-whonix/W2b-notbl-pcap.txt` |

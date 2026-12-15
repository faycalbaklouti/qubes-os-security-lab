# EXP-U59: Net and Firewall Qubes on Minimal and Whonix Templates

Lane `EXP-U59`, 2026-12-15 UTC. Nothing was posted on GitHub, a mailing list, or Matrix, and no judge-queue item was created (zero new security findings; non-security submissions are stopped per the 14 Dec decision).

## Skills & Model Record

- `skills loaded: qubes-code-quality, qubes-description-quality, clear-human-communication 2026-12-15T02:33:39Z`
- **Model used (100% of steps):** `ai-gateway/gemini/gemini-4-neon` (`xhigh` reasoning; 113/113 assistant messages in `/root/.omo/agent/sessions/--srv-lanes-EXP-U59--/*.jsonl`, zero refusals, zero fallbacks).
- **Gemini policy compliance:** This lane authored only internal analysis reports, test harnesses, raw captures, difference tables, and `finding-01/PATCH-SPEC.md`. No submitted patch, public issue/PR/comment text, or user-facing `proof-for-publish/` README was written by this session.

## Result in Short

1. **Minimal-template FirewallVM and NetVM steady state (resolves EXP-U40's inconclusive traffic check):** On bare-metal Qubes OS 4.3.2 (`perf2bm`, KSM off), firewall and net qubes built from `debian-13-minimal` (`qubes-core-agent-networking 4.3.48-1+deb13u1`) and `fedora-44-minimal` (`qubes-core-agent-networking 4.3.48-1.fc44` + `iproute 6.17.0-2.fc44`) enforce client `qvm-firewall` rules identically to full templates. Allowed IPv4 and IPv6 traffic (`10/10` TCP `8080`, `10/10` UDP `9999`, `10/10` IPv4 DNS UDP and TCP) arrived at the uplink with end-to-end replies, and `0` forbidden packets escaped across all 16 blocked TCP, UDP, ICMP/ICMPv6, and DNS classes. Direct-client NetVM forwarding (`e2e-exp-u59-net-d13`, `e2e-exp-u59-net-f44`) likewise passed `5/5` allowed flows and blocked `0` forbidden flows.
2. **Minimal-template failure cases (`F1`–`F5`):** Both `debian-13-minimal` and `fedora-44-minimal` match the full-template results from `EXP-U27-02` and `EXP-11352-ORDER`, now also measured for IPv6:
   - `F1` (`qubes-firewall` failing at start, **duplicate of `QubesOS/qubes-issues#2248` / `EXP-U27-02`**): `qubes-network` enables IPv4 and IPv6 forwarding without `qubes-firewall` tables, leaking `1,293` forbidden packets (`662` IPv4 + `631` IPv6) on `debian-13-minimal` and `1,289` (`658` IPv4 + `631` IPv6) on `fedora-44-minimal` over ~30 s.
   - `F2` (`systemctl restart qubes-firewall` x3, **duplicate of `QubesOS/qubes-issues#11352` / Advisory `05-LOW`**): leaks `5` forbidden packets (`2` IPv4 + `3` IPv6) on `debian-13-minimal` and `14` (`7` IPv4 + `7` IPv6) on `fedora-44-minimal`.
   - `F3`/`F3b` (client starting or streaming while firewall qube boots with a 10–12 s `qubes-firewall` delay), `F4` (`qvm-shutdown --force` + restart with client connected), and `F5` (`qvm-kill` + restart with client connected): **`0` forbidden packets** on both minimal templates, with allowed controls active before and after. Console logs confirm `Stopped qubes-network.service` before `Stopping qubes-firewall.service` on both templates.
3. **`sys-whonix` (`whonix-gateway-18` `4.3.0-202607021547`, `whonix-firewall 3:18.9-1`, `qubes-whonix 1:25.0-1`) on standing nested lab (`aws4-lab-dom0`, KSM on at L0):**
   - `W0` (steady state, live Tor control `{"IsTor":true,"IP":"109.70.100.5"}`, compromised workstation with flushed nftables): `1,369` outbound Tor TCP packets captured (3.4 MB pcap), **`0` non-Tor packets**.
   - `W1` (`qubes-firewall` failing at start, live Tor control `{"IsTor":true,"IP":"192.42.116.14"}`): `797` outbound Tor TCP packets captured (1.04 MB pcap), **`0` non-Tor packets**. `sys-whonix` is unaffected by `EXP-U27-02` / `#2248` because `qubes-whonix-network.service` aliases `qubes-network.service`, leaves `ip_forward=0`, and `whonix-firewall` still enforces Tor isolation.
   - `W2a` (`whonix-firewall` failing at start on a syntax error -> `firewall_lockdown()` succeeds): **`0` post-boot packets** (only 7 pre-reboot Tor teardown FIN/RST packets); `table inet filter` locks down `input`/`forward`/`output` (`policy drop`).
   - `W2b` (`whonix-firewall` failing at start when `nft` itself fails, so `firewall_lockdown()` also fails and `table inet filter`/`table inet nat` are absent): **compromised workstation traffic still leaks `0` packets** (`ip_forward=0`, `ipv6.conf.all.forwarding=0`, `table ip qubes-firewall` `forward policy drop`, and even direct connections to `tinyproxy:8082` leak `0` clearnet packets). However, **`qubes-network-uplink@eth0.service` still brings up `eth0` with its IP and default route**, `tor@default` still connects (`234` packets), and gateway-local clearnet probes send `3/3` packets (`UDP 5555`, `DNS 53`, `TCP SYN 80`) out `eth0` in the clear (`EXP-U59-01`, `[bug:low]`, non-security tracker-only, matching Whonix's open `TODO` in `30_whonix-gw-firewall-fail-closed.conf` / forum topic `18563`).
4. **Whonix 18 parity and 9-template inventories (`difference-tables.md`):**
   - `whonix-workstation-18` is **not affected by `EXP-U12-01`**: `qubes-open` (`DE=generic; xdg-open`) falls through to `mimeopen -L -n`, opening `.desktop`, `.DESKTOP`, and `.kdelnk` in FeatherPad (text editor) and `.theme` in `qvm-open-in-dvm` (`0/4` executed).
   - AppArmor enforces `28` profiles on `whonix-gateway-18` and `26` on `whonix-workstation-18` (`whonix_firewall` is in complain mode; `/usr/lib/qubes/qfile-unpacker` has no AppArmor profile, same as Debian 13).
   - `drop_unsolicited_na=1` (`/etc/sysctl.d/80-qubes.conf`) and `drop_gratuitous_arp=1` are set on both Whonix 18 templates; `debian-12-xfce` also has `80-qubes.conf`, whereas `fedora-44-minimal` and `fedora-44-gnome` lack it (`EXP-U40-03`).
   - `libqubes-pure0` on both Whonix 18 templates has `116,248` code points (`eeec44077f392cf5`, same Debian 13 ICU-76 mismatch as `EXP-U40-01`); live `debian-12-xfce` and `fedora-44-gnome` inventories both confirm `115,608` (`28cd05d6e766bfc1`).
   - Listening sockets on `whonix-workstation-18`: `2` loopback sockets in `sysmaint` TemplateVM mode (`127.0.0.1:8082`, `127.0.0.1:9050`), `10` loopback sockets in `user` AppVM mode (`127.0.0.1` and `[::1]` ports `9050/9051/9102/9150/9151`), `0` external listeners. On `sys-whonix` AppVM: Tor/onion-grater listeners on `127.0.0.1` and gateway IP plus `tinyproxy` on `0.0.0.0:8082` / `[::]:8082` (blocked from `vif*` and `eth0` by `whonix-firewall` `table inet filter input`).
   - Optional templates `debian-12-xfce` (`4.3.0-202512180024`) and `fedora-44-gnome` (`4.3.0-202607140136`, shipping `Flatpak 1.18.0` and `gnome-software 50.3-1.fc44`) were also inventoried live on `perf2bm`, completing a 9-template comparison table in `difference-tables.md`.

## Ranked Findings Table

| # | ID | Severity / Tag | Component (Version) | Boundary / Impact | Config | Evidence Tier | Result | Upstream / Queue Status | Files |
|---|---|---|---|---|---|---|---|---|---|
| 1 | `EXP-U59-01` | LOW, `[bug:low]` (non-security fail-closed gap) | `Whonix/qubes-whonix` (`1:25.0-1`, `a5f1775`) + `Whonix/whonix-firewall` (`3:18.9-1`, `989ce72`) | `sys-whonix` gateway-local processes -> uplink clearnet when `whonix-firewall` fails without `firewall_lockdown()` (e.g., `nft` failure); **workstation (`anon-whonix`) isolation still holds (`0` leaked)** | Default `sys-whonix`, requires local `nft` / `whonix-firewall` boot failure preventing lockdown (untriggerable by workstation) | Live nested Qubes OS 4.3.2 (`aws4-lab-dom0`, KSM on at L0) + upstream source | `W2a` (lockdown ran): `0` post-boot packets; `W2b` (no lockdown): `eth0` up, `3/3` gateway clearnet probes (`UDP 5555`, `DNS 53`, `TCP 80`) + `234` Tor packets left `eth0`, `0` workstation packets | `tracker-only` (non-security, matches known upstream TODO in `30_whonix-gw-firewall-fail-closed.conf` / Whonix forum topic `18563`; **no judge item queued**; needs Claude writer if published as tracker note) | `finding-01/report.md`, `finding-01/PATCH-SPEC.md`, `finding-01/poc/` |

### Reproduced Prior Bugs (Duplicates — Not Filed as New Findings)

- **Duplicate of `QubesOS/qubes-issues#2248` / `EXP-U27-02` / `JUDGE-QUEUE/items/EXP-U27-ver-forwarding-waits-for-firewall-pr.json`:** `qubes-firewall` failing at start on `debian-13-minimal` (`1,293` leaked, IPv4 + IPv6) and `fedora-44-minimal` (`1,289` leaked, IPv4 + IPv6).
- **Duplicate of `QubesOS/qubes-issues#11352` / Advisory `05-LOW`:** `systemctl restart qubes-firewall` x3 on `debian-13-minimal` (`5` leaked, IPv4 + IPv6) and `fedora-44-minimal` (`14` leaked, IPv4 + IPv6).
- **Duplicate of `EXP-U40-01`:** `whonix-gateway-18` and `whonix-workstation-18` `libqubes-pure0` (`4.3.17+deb13u1`) carry the `116,248`-code-point Debian 13 ICU-76 allow-list.
- **Duplicate of `EXP-U40-03`:** `fedora-44-minimal` and `fedora-44-gnome` lack `/etc/sysctl.d/80-qubes.conf` (`drop_unsolicited_na=0`).

## Packet Counts Summary

Full per-class tables, timestamps, and `.pcap` file names are in `net-counts.md`.

### Minimal Templates (Bare-Metal `perf2bm`, KSM off, dom0 `boot_id=2b9452b8-8c8e-474c-81a2-e988c10e27da`)

| Template | Case | Allowed control (uplink pcap) | Blocked leaked (IPv4 / IPv6 / Total) | Guest `boot_id` |
|---|---|---|---|---|
| `debian-13-minimal` | Steady FirewallVM | `10` v4 TCP, `10` v4 UDP, `10` v4 DNS UDP, `10` v4 DNS TCP, `10` v6 TCP, `10` v6 UDP | `0 / 0 / 0` | `5c3f1a65-fbb3-460a-9d66-81f5dfc08de9` |
| `fedora-44-minimal` | Steady FirewallVM | `10` v4 TCP, `10` v4 UDP, `10` v4 DNS UDP, `10` v4 DNS TCP, `10` v6 TCP, `10` v6 UDP | `0 / 0 / 0` | `4079f36a-b37e-4866-a863-7bde55b178d7` |
| `debian-13-minimal` | Steady NetVM (direct client) | `5` v4 TCP, `5` v4 UDP, `5` v4 DNS TCP/UDP, `5` v6 TCP, `5` v6 UDP | `0 / 0 / 0` | `6c1bbbad-49db-4012-9001-fee2994eae88` |
| `fedora-44-minimal` | Steady NetVM (direct client) | `5` v4 TCP, `5` v4 UDP, `5` v6 TCP, `5` v6 UDP (DNS fail-closed without resolved DNS) | `0 / 0 / 0` | `f5bfc5d4-13e6-4848-8c4b-1a43d3dd0f34` |
| `debian-13-minimal` | `F1`: `qubes-firewall` fail at start (`#2248`) | `301` v4 UDP, `301` v4 DNS, `287` v6 UDP | `662 / 631 / 1293` (30.22 s) | `f2dc7abc-2187-4409-ae9b-ca72daed34a4` |
| `fedora-44-minimal` | `F1`: `qubes-firewall` fail at start (`#2248`) | `299` v4 UDP, `299` v4 DNS, `287` v6 UDP | `658 / 631 / 1289` (29.97 s) | `a11dc960-910e-4954-8894-82fa74af14ad` |
| `debian-13-minimal` | `F2`: `systemctl restart qubes-firewall` x3 (`#11352`) | `237` v4 UDP, `237` v4 DNS, `237` v6 UDP | `2 / 3 / 5` | `f2dc7abc-2187-4409-ae9b-ca72daed34a4` |
| `fedora-44-minimal` | `F2`: `systemctl restart qubes-firewall` x3 (`#11352`) | `239` v4 UDP, `239` v4 DNS, `239` v6 UDP | `7 / 7 / 14` | `073d652a-2442-4e08-9ef1-b5b839997830` |
| `debian-13-minimal` | `F3` / `F3b`: client start & stream during 10–12 s fw boot | `121/121/115` (`F3`), `449` (`F3b`) | `0 / 0 / 0` | `68362310-113b-4bce-91cd-e29d6a9908ca` |
| `fedora-44-minimal` | `F3` / `F3b`: client start & stream during 10–12 s fw boot | `122/122/116` (`F3`), `424` (`F3b`) | `0 / 0 / 0` | `4136f832-a8b4-4cab-a091-9bfe45586267` |
| `debian-13-minimal` | `F4`: `qvm-shutdown --force` + restart | `140` v4 UDP, `140` v4 DNS, `124` v6 UDP | `0 / 0 / 0` | `4876127e-ef06-45df-9131-0bb13b53d971` |
| `fedora-44-minimal` | `F4`: `qvm-shutdown --force` + restart | `135` v4 UDP, `135` v4 DNS, `119` v6 UDP | `0 / 0 / 0` | `2a1577e9-470a-4b2a-8e6f-e80cd658a7a0` |
| `debian-13-minimal` | `F5`: `qvm-kill` + restart | `132` v4 UDP, `132` v4 DNS, `121` v6 UDP | `0 / 0 / 0` | `4876127e-ef06-45df-9131-0bb13b53d971` |
| `fedora-44-minimal` | `F5`: `qvm-kill` + restart | `132` v4 UDP, `132` v4 DNS, `51` v6 UDP | `0 / 0 / 0` | `2a1577e9-470a-4b2a-8e6f-e80cd658a7a0` |

### `sys-whonix` (Standing Nested Lab `aws4-lab-dom0`, KSM on at L0 / off in dom0, dom0 `boot_id=67a87fa9-1d40-4abe-a6a0-7488be1aa60a`)

| Case | Tor control | Outbound Tor TCP | Non-Tor (Workstation) | Non-Tor (Gateway local) | Gateway `boot_id` |
|---|---|---|---|---|---|
| `W0-steady` | `{"IsTor":true,"IP":"109.70.100.5"}` | `1,369` | `0` | `0` | `4a9dafba-af48-4050-9c3e-c517e59d4f09` |
| `W1-qfw-fail` (`qubes-firewall` fail at start) | `{"IsTor":true,"IP":"192.42.116.14"}` | `797` | `0` | `0` | `cd89ba89-f97b-419d-9ed4-015c337913b5` |
| `W2a-wfw-cfg-fail` (`whonix-firewall` config fail -> lockdown) | n/a (locked down) | `7` (pre-reboot teardown FIN/RST) | `0` | `0` | `0ddce20c-5816-418a-9960-361d4904dca2` |
| `W2b-wfw-nft-fail` (`whonix-firewall` + lockdown fail -> no `inet filter`) | n/a (Tor still connected) | `234` | `0` | `3` (`UDP 5555`, `DNS 53`, `TCP 80`) | `17da3d0f-ca84-4576-adaa-025f9a5f102f` |
| `W2b-notbl-tinyproxy` (no `inet filter`/`nat`, WS hits `gw:8082`) | n/a | `0` | `0` | n/a | `5da9d420-e894-49b8-bcf7-e4669a3874d2` |

## Environments & Cleanup

- **`perf2bm`** (bare metal, `KSM=0`, `boot_id=2b9452b8-8c8e-474c-81a2-e988c10e27da`, `qubes-core-dom0-4.3.53-1.fc41`, `xen-hypervisor-4.19.6-7.fc41`, kernel `6.18.64-1.qubes.fc41`): all `e2e-exp-u59-*` qubes, temporary templates (`debian-13-minimal`, `fedora-44-minimal`, `debian-12-xfce`, `fedora-44-gnome`), and `/root/e2e/exp-u59` removed; `qvm-template list --installed` back to `debian-13-xfce` and `fedora-44-xfce` only; `dmsetup` suspended list empty; `rpm -V qubes-core-dom0` clean (`.M....... /var/run/qubes` unchanged); logged in `/root/e2e/SWAP.log`.
- **`e2e1-lab2-dom0`** (nested lab, KSM on at L0 / `ksm=0` in dom0, `boot_id=c9003412-a75d-4e74-b4a9-3f31cef0422d`): used for fresh inventories of `whonix-gateway-18` (`24de4db0-4fad-4fba-9100-0625f3db37aa`) and `whonix-workstation-18` (`a4c68c8e-b6bd-4cf9-84d6-8aae8452c2b8`); all `e2e-exp-u59-*` qubes and `/root/e2e/exp-u59` removed; verified `ZERO_U59_QUBES` and `NO_U59_DIR`.
- **`aws4-lab-dom0`** (nested lab, KSM on at L0 / `ksm=0` in dom0, `boot_id=67a87fa9-1d40-4abe-a6a0-7488be1aa60a`): used for live `sys-whonix` and `whonix-workstation-18` runtime tests; all `e2e-exp-u59-*` qubes and `/root/e2e/exp-u59` removed; verified `ZERO_U59_QUBES` and `NO_U59_DIR`.
- **`aws2`** (`boot_id=e8ad5338-df7d-4ce8-b79d-67546ebeb636`): temporary template RPM downloads removed.

## Duplicate Check

Checked `/srv/qubes-lab/tracker/docs/submissions.md`, `/srv/qubes-lab/tracker/{advisories,proofs,docs}`, `/srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE/{items,claimed,done,held}`, `R/GITHUB-SNAPSHOT/INDEX.json`, and upstream git trees (`qubes-core-agent-linux`, `qubes-whonix`, `whonix-firewall`). Minimal-template `F1` and `F2` are duplicates of `#2248`/`EXP-U27-02` and `#11352`; `EXP-U59-01` corresponds to Whonix's documented `TODO` in `30_whonix-gw-firewall-fail-closed.conf` (forum topic `18563`), with no prior tracker item or open PR by us.

## Style-Check Notes

Ran `~/.omo/agent/skills/qubes-description-quality/tools/style-check --kind issue --repo Whonix/qubes-whonix --title "Qubes-Whonix brings up eth0 when the Whonix firewall fails without lockdown [bug:low]" finding-01/report.md`: **`0 failures, 5 warnings`** (all 5 are `W11 identifier_density`):
- Line 9 (`Whonix/qubes-whonix`, commit `a5f1775`, version `1:25.0-1`): kept because exact repo, commit SHA, and shipped Debian version identify the code under audit.
- Line 11 (`Whonix/whonix-firewall`, commit `989ce72`, version `3:18.9-1`, `networking.service`): kept to pin the exact upstream TODO file and shipped version.
- Line 15 (`qubes-core-dom0`, `whonix-firewall`, `qubes-whonix`, `qubes-core-agent-networking`, `tcpdump`): kept to state exact tested package versions in one environment sentence.
- Line 19 (`whonix-firewall.service`, `enable-firewall`, `firewall_lockdown()`, `table inet filter`): kept to name the exact systemd unit, wrapper script, function, and nft table for reproducibility.
- Line 21 (`nft`, `firewall_lockdown()`, `table inet filter`): kept to distinguish the `nft`-failure path from the config-syntax lockdown path in the previous paragraph.
Note: `finding-01/report.md` is an internal lane note authored by Gemini 4 Neon and is not queued for publication; any future user-facing tracker note requires a Claude Fable 5.2 / Opus 5.5 writer.

## Files in `R/EXP-U59/`

- `SUMMARY.md`, `findings.json`, `covered-clean.md`, `difference-tables.md`, `net-counts.md`, `NOTES.md`, `STATUS`
- `finding-01/`: `report.md`, `PATCH-SPEC.md`, `poc/`
- `raw/`: `perf2bm-steady/`, `perf2bm-failures/`, `perf2bm-extra/`, `aws4-whonix/`, `inventories/` (fresh inventories for `whonix-gateway-18`, `whonix-workstation-18`, `debian-12-xfce`, `fedora-44-gnome`), `scripts/`

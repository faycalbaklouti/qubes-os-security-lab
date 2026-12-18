# OpenBSD flip with qubes-mirage-firewall: what it removes, what it adds, and what we fixed

In this audit, a compromised OpenBSD had no path to your AppVMs or Mirage's NAT and DNS state. Mirage routes its uplink through an OpenBSD HVM attached as a client: `AppVMs -> mirage-firewall <- OpenBSD`, with kernelopts `--ipv4=X --ipv4-gw=Y`. 13 kinds of crafted packets sent from the OpenBSD vif reached no AppVM. This finding covers only the packet tests and source review, not availability: a bogus ring index from any frontend, the OpenBSD vif included, can crash the firewall unless it carries the `shared-memory-ring` patch. The flip does break three things in stock Mirage (`1c582c82f6da`, still upstream `main` on 2026-12-10):

1. Every `dsthost=` rule stops working. Accept rules never match. Drop rules are silently skipped, so `drop dsthost=evil.example` above `accept` lets the traffic through.
2. Shutting down the OpenBSD HVM can crash the firewall. Its two vifs (OpenBSD itself and its stubdomain) share Y, and removing both in one XenStore event hits `assert` in `Client_eth.remove_client`.
3. Stock Mirage forwards AppVM-to-AppVM traffic. Linux `sys-firewall` drops it. This is not flip-specific.

The updated patch fixes all three. The mirage-net-xen backend loops indefinitely if any client frontend, including OpenBSD, writes a bogus ring index. **Corrected 12 Dec:** in a live run the firewall does not freeze; it runs out of memory and crashes, and its other clients lose network ([end-to-end record](../proofs/mirage__shared-memory-ring__46/README.md)). It also spins after 2^32 requests from a well-behaved frontend. A separate patch fixes the bug in `shared-memory-ring`.

> **Upstream Mirage issues and published patches:** [`mirage/qubes-mirage-firewall#239`](https://github.com/mirage/qubes-mirage-firewall/issues/239) (open, OpenBSD-flip `dsthost=` fail-open & `My_nat.free_udp_port` tuple fix) and [`mirage/shared-memory-ring#45`](https://github.com/mirage/shared-memory-ring/issues/45) (closed, `Ring.Rpc.Back`/`Front` `prod` bounds & 32-bit wraparound); patches: [`07-qubes-mirage-firewall-v2-openbsd-flip-and-dns-fail-closed.diff`](../patches/verified/full-tcb-20261210/07-qubes-mirage-firewall-v2-openbsd-flip-and-dns-fail-closed.diff) and [`08-mirage-shared-memory-ring-v2-prod-bounds.diff`](../patches/verified/full-tcb-20261210/08-mirage-shared-memory-ring-v2-prod-bounds.diff) in [`../patches/verified/full-tcb-20261210/`](../patches/verified/full-tcb-20261210/README.md); live booted PVH unikernel traces in [`../traces/51-live-booted-mirage-firewall-xen-unikernel-dns-proto-tcpdump.txt`](../traces/51-live-booted-mirage-firewall-xen-unikernel-dns-proto-tcpdump.txt) and bare-metal Xen 4.19.6 `v2_full` (`07`+`08`) [`../traces/61-baremetal-mirage-v2full-idle-cpu-and-openbsd-flip-239.txt`](../traces/61-baremetal-mirage-v2full-idle-cpu-and-openbsd-flip-239.txt) ([11 Dec verification summary](baremetal-xen-419-verification-2026-12-11.md)). The `shared-memory-ring` fix was also sent as PR [`mirage/shared-memory-ring#46`](https://github.com/mirage/shared-memory-ring/pull/46), which is closed.
None of this meets the QSB bar. Mirage is opt-in, and the issues are a policy bypass for a name-based deny rule and availability bugs. Everything belongs in `02-outside-threat-model-worth-fixing`.

Evidence tier for all Mirage results: the real firewall modules (`dispatcher.ml`, `rules.ml`, `client_eth.ml`, `my_nat.ml`, `my_dns.ml`, `dao.ml`) built with `dune -warn-error +A` against the pinned libraries from the reproducible-build duniverse (tcpip, mirage-nat 3.1.0, pf-qubes 0.1.2, dns-client, lwt). Netif, XenStore and QubesDB are in-memory stand-ins. These module tests used neither Xen nor a real OpenBSD system.

## How the flip is wired (checked in source)

`qubes-core-admin` (`origin/main` `cbc49fc8`, `qubes/vm/mix/net.py` and `qubes/vm/qubesvm.py`):

- mirage-firewall has `netvm=None` and `provides_network=True`. Its `ip` is `10.137.0.<qid>` from `get_ip_for_vm(self)`, and `visible_ip == ip` unless the `net.fake-ip` feature is set.
- Because `netvm` is None, dom0 removes `/qubes-ip`, `/qubes-gateway`, `/qubes-netmask` and the DNS keys from mirage's QubesDB. That is why Mirage needs kernelopts. dom0 still writes `/qubes-netvm-gateway` = mirage's own IP.
- Every AppVM and OpenBSD itself get `/qubes-gateway` = `mirage-firewall.visible_ip`. So `--ipv4` should equal `qvm-prefs mirage-firewall ip`.
- OpenBSD gets `/qubes-ip` = `10.137.0.<its qid>`. So `--ipv4-gw` must equal `qvm-prefs <openbsd> ip`.
- dom0 writes `/qubes-firewall/<ip>/` into mirage's QubesDB for every VM whose netvm is mirage, OpenBSD included. Mirage reads OpenBSD's rules but never applies them to traffic from Y (see D below).

Because IPs derive from qids, qubesd never assigns Mirage's IP to another VM. Only mistyped kernelopts cause a collision.

In Mirage (`unikernel.ml`), when either kernelopt is set the config comes only from the command line and `router.uplink` stays `None`. The OpenBSD vif is an ordinary client vif (`Netif.make_backend`). Packets to non-client addresses go to `Client_eth.lookup clients netvm_ip`.

## A. Xen ring and driver boundary

In the normal setup, Mirage is a netfront toward `sys-net`, and `sys-net` runs Linux `xen-netback`. In the flip, Mirage is the netback for OpenBSD's `xnf0`. Mirage already runs the same backend (mirage-net-xen 2.1.9, `lib/netif.ml`, `lib/assemble.ml`) for every AppVM. The flip changes which half of the ring code the internet-facing VM drives without adding code to Mirage.

What the backend does with peer-controlled data (mirage-net-xen 2.1.9):

- TX data is fetched with a grant copy (`Xen_os.Xen.Import.copy_from`), not a mapping. Xen checks offset and length against the page. `TX.Request.read` rejects offsets above 4096.
- Multi-slot frames: the first fragment size is `declared - sum(rest)`. `make_packet` drops the frame if it goes negative. Grant-copy failures answer `ERROR` and raise into `rx_poll`, which catches per packet.
- GSO toward Mirage is not offered (`gso_tcpv4 = false` in `create_backend_device`).
- Each client vif gets its own 256 KiB `Fragments.Cache` (`dispatcher.ml` `conf_vif`). The uplink has the same cache, so OpenBSD gets no more reassembly memory than `sys-net` had.

The bug is in `shared-memory-ring` 3.2.1 (current upstream `8278e6e`), which mirage-net-xen uses for both rings. `Ring.Rpc.Back.ack_requests` loops `while req_cons != req_prod`. `req_cons` is an OCaml int that never wraps. `req_prod` is the 32-bit value the frontend writes. The loop is synchronous and never yields. **Corrected 12 Dec** (this said the whole unikernel freezes): on bare-metal Qubes OS 4.3.2 the stock `qubes-mirage-firewall` allocates until Solo5 aborts (`Fatal error: allocation failure during minor GC`), the firewall domain disappears, and every AppVM behind it loses network, not only the vif in question. This was shown for both the backend and the frontend ring; with PR #46 the bad index is refused and the firewall keeps running ([end-to-end record](../proofs/mirage__shared-memory-ring__46/README.md)). We ran the real library over a 4 KiB buffer laid out like a netif TX ring:

| Test (`tests/ring/ring_test.ml`) | Stock `shared-memory-ring` | With `shared-memory-ring-v2.patch` |
|---|---|---|
| R1: Frontend posts `req_prod=5` | consumes 5, returns | consumes 5, returns |
| R1: Frontend rewrites `req_prod=2` (behind `req_cons=5`) | 50,000,000 slots of a 256-slot ring, still looping at the test guard | refused: `impossible req_prod 2 (req_cons 5, 256 slots)` |
| R1: Fresh ring, `req_prod=0xfffffff0` | 50,000,000 slots, still looping | refused |
| R2: Backend rewrites `rsp_prod=2` (behind `rsp_cons=5`) or `0xfffffff0` | 50,000,000 slots, still looping | refused: `impossible rsp_prod ...` |
| R3: Well-behaved frontend, 256-request batches, crosses 2^32 | after 4,294,967,040 requests, the wrapping batch loops forever | 4,294,967,296 requests consumed, wrap handled |
| R4: Well-behaved backend, 256-response batches, crosses 2^32 | after 4,294,967,040 responses, the wrapping batch loops forever | 4,294,967,296 responses consumed (free=256), wrap handled |

Who can trigger it: on `Rpc.Back`, any client of the Mirage firewall (AppVMs included, and OpenBSD in the flip); on `Rpc.Front`, `sys-net` on the uplink in the normal topology. All qubes behind that firewall lose network until it restarts. The legitimate wrap needs about 4.3 billion ring slots on one vif connection, while a hostile peer triggers it at once.

`shared-memory-ring-v2.patch` keeps private producer and consumer indices in 32 bits on both `Rpc.Back` and `Rpc.Front`, compares indices modulo 2^32 as Xen `RING_IDX` macros do, and fails `ack_requests` or `ack_responses` when the peer publishes more outstanding slots than the ring holds (`RING_REQUEST_PROD_OVERFLOW` and `RING_RESPONSE_PROD_OVERFLOW`). In mirage-net-xen, `rx_poll` catches `tx_ring` exceptions per poll, while `rx_ring` `ack_requests` runs inside `post_receive` outside `rx_poll` and fails `Netif.listen`. Commit 2 in `qubes-mirage-firewall-v2.patch` catches fatal per-client listener failures inside `Dispatcher.conf_vif` and disconnects that client vif instead of letting `Lwt.async` hit `Lwt.async_exception_hook` (`exit 2`). Upstream `shared-memory-ring` unit tests (`lib_test` 14/14, `lwt_test` 3/3) pass (`logs/smr-upstream-tests.log`). The initial tests omitted the unikernel rebuild with the patched ring library and the Xen boot. (Update 12 Dec: both were done later for PR #46 on bare-metal Qubes OS 4.3.2, [end-to-end record](../proofs/mirage__shared-memory-ring__46/README.md).)

## B. HVM dual vif: crash and blackhole

OpenBSD with a passed-through NIC is an HVM. libxl gives it two vifs with the same IP Y: one for OpenBSD's own `xnf0` and one for its stubdomain's emulated NIC. Mirage keeps one owner per IP. The first vif to register owns Y, and the second waits in `Client_eth.add_client`. In our model the stubdomain vif registered first, so AppVM traffic went to the emulated NIC. The model could not establish the real boot order or whether the stubdomain vif stays up after OpenBSD unplugs its emulated NIC.

Stock `remove_client` removes by IP and asserts the IP is present. Results (`logs/flip-pre.log` vs `logs/flip-v2.log`):

| Shutdown order | Stock `1c582c82f6da` | Patched (v1 and v2) |
|---|---|---|
| Both vifs gone in one XenStore event | `Assertion failed` at `client_eth.ml` line 49. Main loop dead, and OpenBSD restart does not recover | keeps running, Y unowned, restart as dom92 works |
| Stubdomain vif first, then `xnf0` | fine | fine |
| `xnf0` (the waiting vif) first | Y moves to the dead `xnf0` vif while the stubdomain vif is still up (blackhole) | Y stays on the live stubdomain vif |

In `unikernel.ml`, the client-watch loop is part of the `Lwt.choose` that `start` returns. An exception there ends the unikernel, so every AppVM loses network. That last step comes from source reading, not a live boot. The same bug hits any HVM client in the normal topology. The v1 patch already fixed it by removing only the exact interface that registered and cancelling a queued `add_client`. The 18+4-scenario suite (`M2-*`) covers that path too.

## C. `dsthost=` rules in the flip

- `Dispatcher.send_dns_client_query` only uses `t.uplink`. In the flip it is always `None`, so every lookup fails at once with "No uplink interface".
- Even if a query went out, replies arrive on the OpenBSD client vif. `client_handle_ipv4` sends them to `ipv4_from_netvm`, which drops them. Only `uplink_listen` hands replies to `My_dns`.
- `Rules.matches_dest` returns `No_match` on any resolution error, whatever the rule's action. A drop rule is skipped and the next rule decides.

 `qubesagent/firewall.py` `handle_addr` turns a resolution failure into "drop everything for this qube".

| Rules for AppVM A | Situation | Stock | v1 patch | v2 patch |
|---|---|---|---|---|
| `accept dsthost=example.org proto=tcp dstports=443`, `drop` | flip, OpenBSD answers DNS | SYN dropped, no DNS query sent | same as stock | query leaves on OpenBSD vif, SYN forwarded |
| same | answer from a wrong IP (port 53) or a wrong port (5353) | no query | no query | ignored, SYN dropped |
| `drop dsthost=evil.example`, `accept` | flip, nobody answers | SYN to evil forwarded after 0.2 s | forwarded | dropped after the 5 s DNS timeout |
| same | flip, evil.example resolves to the target | forwarded (never asked) | forwarded | dropped |
| same | flip, evil.example resolves elsewhere | forwarded | forwarded | forwarded (correct) |
| same | normal sys-net topology, DNS down | forwarded after 5.1 s | forwarded | dropped |

Am I affected? In dom0, for each qube using the Mirage firewall:

```sh
for vm in $(qvm-ls --raw-data -O NAME,NETVM | awk -F'|' '$2=="mirage-firewall"{print $1}'); do
  qvm-firewall "$vm" list | grep -q dsthost && echo "$vm uses dsthost rules"
done
```

Workaround until a fixed unikernel is installed: replace `dsthost=` rules with `dst4=` address rules, or end the list with an explicit `drop` and only use accept rules. An accept-only list already fails closed.

What v2 changes: `send_dns_client_query` builds the UDP query (src `--ipv4`, to the configured DNS server) and transmits it on the netvm client vif when there is no uplink. `client_handle_ipv4` hands a packet to the DNS client only when it arrives on the netvm vif and passes `is_dns_reply`: a port reserved by `My_dns`, source port 53, from `dns` or `dns2`, to our IP. `uplink_listen` uses the same check. When a name cannot be resolved, accept rules are still skipped, but drop rules now count as a match.

Mirage trusts OpenBSD for DNS just as it normally trusts `sys-net`.

## D. Isolation in every direction

OpenBSD to AppVMs and to Mirage (F3). Each crafted packet below was sent from the OpenBSD vif while AppVM A had a live UDP flow. On stock, v1 and v2 alike, each one produced 0 frames to A, 0 to B and 0 back to OpenBSD:

- direct to A's IP from an internet address
- `src=Y`, `src=X`, or `src=B`
- TCP SYN from Y or from an outside host to A:22 or B:22
- UDP from `10.139.1.1:53` to A
- ICMP echo from Y
- to X on the wrong port, or from the wrong peer on the right NAT port
- fake DNS to the NAT port
- SYN to X:22

The real NAT reply still reached A. A gratuitous ARP from OpenBSD claiming A's IP changed nothing, because Mirage sends to clients by fixed MAC.

Why this holds: on the OpenBSD vif, packets with `src=Y` go to `ipv4_from_client`, where `classify Y` returns `NetVM` and the packet moves on to `ipv4_from_netvm`. Any other source goes straight to `ipv4_from_netvm`. Internal sources are rejected there. Without a NAT match, `Rules.from_netvm` drops. OpenBSD's own `/qubes-firewall/Y/` rules are never consulted. OpenBSD can still send ICMP errors and forge replies for flows it carries, exactly like `sys-net` today.

AppVM to AppVM (F5): stock forwards TCP, UDP and ICMP between siblings when the sender's rules allow it (default `accept`). v1 and v2 drop all three, matching Linux `sys-firewall`.

AppVM to OpenBSD's own address (F5/F6): with default `accept`, an AppVM's SYN to `Y:22` is forwarded, NATed to X, on every tree. With `policy drop` it is dropped. This is the flip's only added exposure. Normally `sys-net`'s own services sit behind `qubes-ipv4.nft` (`chain input ... iifgroup 2 counter reject`). Mirage never filtered traffic to the netvm's address, so OpenBSD now has to do that job in `pf`. A stock OpenBSD install has `pass` in `/etc/pf.conf` and usually runs `sshd`.

IPv6 (F7): IPv6 frames on the OpenBSD vif and on an AppVM vif produce no output on any tree (`dispatcher.ml`: `` `IPv6 -> Lwt.return_unit ``). There is no IPv6 path through Mirage. OpenBSD itself can still use IPv6 on the physical LAN unless you block it.

kernelopts mistakes (F9). An AppVM whose IP equals `--ipv4` stays isolated: A to C dropped, OpenBSD to C dropped, A's replies still reach A. So we added no `add_client` guard. Only dom0 writes vif IPs, and the model shows no isolation break.

On every tree, setting `--ipv4-gw` to an AppVM's IP instead of OpenBSD's sends every other qube's internet traffic to that AppVM. It is a dom0 misconfiguration, so we document a check for it instead of patching.

## Hardening recommendations

dom0 checks (all read-only):

```sh
qvm-prefs mirage-firewall netvm          # must be empty
qvm-prefs mirage-firewall kernelopts     # --ipv4=X --ipv4-gw=Y
qvm-prefs mirage-firewall ip             # must equal X
qvm-prefs <openbsd-vm> ip                # must equal Y
qvm-prefs <openbsd-vm> netvm             # mirage-firewall
qvm-ls --raw-data -O NAME,IP | grep -F "|Y"   # only the OpenBSD VM may hold Y
```

Re-check after cloning, restoring or renaming the OpenBSD qube, because a new qid means a new IP. Give AppVMs explicit `qvm-firewall` rules that do not allow Y unless they need it.

Enable IPv4 forwarding on OpenBSD (`sysctl net.inet.ip.forwarding=1` and `net.inet.ip.forwarding=1` in `/etc/sysctl.conf`), and make sure `$int_if` has a route back to `$fw`.

OpenBSD 7.6 `pf.conf` configuration (verified on a real OpenBSD 7.6 GENERIC.MP kernel under QEMU/KVM with `pfctl -nvf`, `pfctl -f`, and live `pair(4)` rdomain packet tests for TCP `sshd` blocking, spoofed-source drops, IPv6 drops, and UDP/TCP DNS `rdr-to`). Adapt interface names and `$dns_srv` first, and if `dns_srv` is local OpenBSD `unbound` on `127.0.0.1`, add `access-control: <mirage_ip>/32 allow` (for example `access-control: 10.137.0.6/32 allow`) to `/var/unbound/etc/unbound.conf` because `rdr-to` preserves Mirage's source IP and stock OpenBSD `unbound` refuses non-localhost queries:

```
ext_if  = "em0"          # passed-through NIC (or "egress" once default route is up)
int_if  = "xnf0"         # vif to mirage-firewall (or stubdom NIC name if that carries traffic)
fw      = "10.137.0.6"   # mirage --ipv4, i.e. qvm-prefs mirage-firewall ip
dns_srv = "127.0.0.1"    # local unbound on 127.0.0.1, or an upstream resolver IP

set skip on lo
block return log all
block quick inet6                                   # Mirage never forwards IPv6; also keeps OpenBSD off LAN IPv6
block in quick on $int_if inet from ! $fw           # only Mirage's NAT address may enter on $int_if
pass in quick on $int_if inet proto { tcp, udp } from $fw \
     to { 10.139.1.1, 10.139.1.2 } port domain rdr-to $dns_srv
block in quick on $int_if to { ($int_if), ($ext_if), 127.0.0.0/8 }  # block sshd on both internal and LAN IPs
pass in on $int_if inet from $fw                    # allow forwarded qube traffic inbound
match out on $ext_if inet from $fw nat-to ($ext_if:0)
pass out on $ext_if inet
```

To verify after loading, run `pfctl -sr` on OpenBSD. Then, from an AppVM behind Mirage, `nc -vz -w 3 Y 22` should fail while `dig @10.139.1.1 qubes-os.org` and normal browsing work.

## Patch and tests

`qubes-mirage-firewall-v2.patch` is a two-commit series on `1c582c82f6da` that applies with `git am --whitespace=error`. It gives tree `544dda0ad2b9`, identical to the work branch.

- Commit 1 (`1a96cd1`) is the reviewed v1 patch, unchanged: inter-client drop, QubesDB rule gaps, `specialtarget=dns` port 53, dual-vif removal, NAT cleanup, `My_dns` reply binding, Salt installer.
- Commit 2 (`da90bbf`) adds DNS through the BSD netvm vif (with length/MTU bounds and fragmented IP ID randomization), inbound NAT tuple checks in `My_nat.free_udp_port` so firewall DNS lookups never collide with active AppVM NAT DNS ports, per-client `Lwt.async` crash isolation in `Dispatcher.conf_vif`, fail-closed `dsthost` drop rules without `assert false`, and the updated `qubes-firewall.sha256`.

`shared-memory-ring-v2.patch` is one commit (`6978d9e`) on upstream `8278e6e` fixing both `Ring.Rpc.Back` and `Ring.Rpc.Front`.

| Suite | Stock `1c582c82f6da` | v1 patch | v2 patch |
|---|---|---|---|
| Existing suite (Salt, `ocamlformat 0.27.0 --check`, 18 + 4 pipeline scenarios, hash file) | exit 1, 12 failed checks | exit 0, 21/21 checks | exit 0, 21/21 checks (hash check expects the v2 build) |
| OpenBSD-flip suite, 17 scenarios, `tests/check_flip.sh` | 16 of 23 checks fail | 10 fail (all F1/F2 DNS) | 23/23 pass |
| Ring test R1/R2/R3/R4 on stock `shared-memory-ring` | all 4 loop forever | n/a | n/a |
| Ring test R1/R2/R3/R4 with `shared-memory-ring-v2.patch` | n/a | n/a | hostile `req_prod`/`rsp_prod` refused, 2^32 wrap handled on Back and Front |
| `shared-memory-ring` upstream `dune runtest` | 1 + 14 OK | n/a | 3 + 14 OK (patched lib) |

One stock F1 check ("wrong source IP ignored") fails only because stock never sends a query at all.

Reproducible unikernel: the upstream Dockerfile CMD (`mirage configure -t xen ... && make depend && make unikernel`) was built twice in separate clean clones (`unikernel-runA` and `unikernel-runB`). Both builds used commit `19f41ba` and produced identical hashes. The final commit `da90bbf` differs only in `qubes-firewall.sha256`, which is not compiled in.

| Artifact | SHA-256 |
|---|---|
| `qubes-mirage-firewall-v2.patch` | `7ac16e4e99e113ed8cd322567a705f8745b64fbdb2e114ac7c5363aa804442a0` |
| `qubes-firewall-v2.xen` (= `dist/qubes-firewall.xen`, runA and runB) | `78935fec9a73d8d1469f29028630ae4c9384579f4e21122c896f5d684dacd45e` |
| `shared-memory-ring-v2.patch` | `8cba1b3c2da8fade211699b65f59830d24dffb2d7695474d6b40e42042ba4cf1` |
| `shared-memory-ring-v1.patch` (superseded Back-only patch) | `4469674b13f0e3532eac173372418df2ee42fb51f4f7a7e3efa4749703066fc3` |
| previous v1 patch (`tracker/.../qubes-mirage-firewall.patch`) | `22225766a4109b1065e5d83206316df3d14069e072a9823863de395d75e2e734` |

Re-run everything with `tests/run_all.sh`, then `tests/check_flip.sh logs/flip-<tree>.log`. Logs are in `logs/`: `suite22-{pre,v1,v2}.log`, `flip-{pre,v1,v2}.log`, `check-flip-*.log`, `ring-{pre,post}-all.log`, `smr-upstream-tests.log`, `unikernel-run{A,B}.log`.

## 11 December 2026 bare-metal Xen 4.19.6 `v2_full` boot & real OpenBSD 7.6 `pf` verification

On 11 December 2026 ([`baremetal-xen-419-verification-2026-12-11.md`](baremetal-xen-419-verification-2026-12-11.md), [`Trace 61`](../traces/61-baremetal-mirage-v2full-idle-cpu-and-openbsd-flip-239.txt)), three of the four gaps from the initial pass were tested directly:

1. Combined unikernel (`qubes_firewall_v2_full.xen`, SHA-256 `53d154ce89dc46a9ac72aa733dd47b0081b89d8083bf22702755647b725d4dae`): built by applying both [`07-qubes-mirage-firewall-v2-openbsd-flip-and-dns-fail-closed.diff`](../patches/verified/full-tcb-20261210/07-qubes-mirage-firewall-v2-openbsd-flip-and-dns-fail-closed.diff) and [`08-mirage-shared-memory-ring-v2-prod-bounds.diff`](../patches/verified/full-tcb-20261210/08-mirage-shared-memory-ring-v2-prod-bounds.diff) into `duniverse/shared-memory-ring` (`Ring.Rpc.Back.ack_requests` and `Ring.Rpc.Front.ack_responses` symbols and overflow error strings linked in).
2. Quiet bare-metal Qubes OS 4.3.2 (`xen-hypervisor-4.19.6-7.fc41`, host load `< 0.2`) idle CPU and live `#238` / `#239` tests ([`Trace 61`](../traces/61-baremetal-mirage-v2full-idle-cpu-and-openbsd-flip-239.txt)):
   - Idle CPU across four interleaved 60 s rounds: `0.000 s` and `0.000 s` on stock `1c582c8` versus `0.000 s` and `0.000 s` on `v2_full` (no idle CPU regression above `xl` counter resolution).
   - `mirage/qubes-mirage-firewall#238` (`accept dns` + `drop`): `3` DNS packets passed, `0` UDP `:9999` packets leaked.
   - `mirage/qubes-mirage-firewall#239` OpenBSD-flip topology (using an HVM gateway + stubdomain behind Mirage): on an unresolvable `drop dsthost=blocked.example.org` rule, stock `1c582c8` logged `Ignoring rule 0 ... could not resolve` and forwarded `10` UDP packets to the blocked port (`6` to the allowed port). `v2_full` forwarded `0` to the blocked port and `0` to the allowed port during the capture window (`No uplink interface` logged before `dropping as if it matched`), so the bare-metal run confirms blocked traffic stopped while the OCaml `check_flip.sh` suite (`23/23` pass) isolates the rule-level fail-closed drop from full forwarding suppression.
3. Real OpenBSD 7.6 `pfctl` and live `pf` verification under QEMU/KVM (`cd76.iso` `368018b06d18b79b07865a26f541eca21bbc9ee6934c5bf32c9960bce0928faf`, verified against `SHA256.sig` with `openbsd-76-base.pub`): `pfctl -nvf` and `pfctl -f` loaded the exact published `pf.conf` above with zero errors or warnings. Live packet tests across `pair(4)` rdomains confirmed `sshd` on both internal (`10.137.0.1:22`) and external (`10.0.2.15:22`) IPs is blocked, spoofed client IPs and IPv6 are dropped, forwarded TCP/HTTP works, and UDP/TCP DNS `rdr-to 127.0.0.1` works as soon as `access-control: 10.137.0.6/32 allow` (Mirage's `--ipv4` address) is added to `/var/unbound/etc/unbound.conf` (stock OpenBSD `unbound.conf` only permits `127.0.0.0/8` and otherwise returns `REFUSED`, failing closed).
4. The OpenBSD 7.6 image booted as a Xen HVM later that day (next section). Still not tested: a second independent build of `qubes_firewall_v2_full.xen` to cross-check hash reproducibility.

## Real OpenBSD 7.6 HVM behind Mirage `v2_full` on bare-metal Xen ([`Trace 65`](../traces/65-baremetal-openbsd76-hvm-mirage-v2full-flip.txt))

On bare-metal Xen 4.19.6, Mirage `v2_full` blocked the denied traffic and forwarded the allowed traffic to OpenBSD 7.6.

The OpenBSD 7.6 install (`GENERIC.MP #338`, image `ce1cc73f...`) was imported into an HVM whose `netvm` is the Mirage qube. It used the `pf.conf` published above and `unbound.conf` with `access-control: 10.137.0.50/32 allow` (Mirage's address in this run). Mirage ran `qubes_firewall_v2_full.xen` (`53d154ce...`, patches `07` + `08`) in PVH with `netvm=""`.

- OpenBSD found Xen (`pvbus0 at mainbus0: Xen 4.19`) and attached `xbf0` and `xnf0` to the Mirage backend. Its `xen0` driver unplugged the emulated `nic0` in the stubdomain.
- Mirage logged the dual-VIF handoff: it waited for the stubdomain's VIF to close, then accepted the HVM's own `xnf0`.
- The client's rules were `0 drop dsthost=blocked.example.org proto=udp` and `1 accept`. The client resolved `blocked.example.org` to `198.51.100.99` and `allowed.example.org` to `198.51.100.77` through Mirage, `pf rdr-to 127.0.0.1` and `unbound`.

| Client traffic | Result on OpenBSD |
|---|---|
| 5 UDP packets to `198.51.100.99:9999` (blocked name) | 0 packets and 0 `pf` states on `xnf0` |
| 3 UDP packets to `198.51.100.77:8888` (allowed) | 3 packets, 135 bytes, passed in on `xnf0` and NATed out of `vether0` |
| DNS from Mirage | 6 packets, 3 `rdr-to` states |

Unlike Trace 61, which saw 0 packets on the allowed port, this run confirms forwarding while the drop rule holds. The name in this run resolves, so the trace covers the normal `dsthost=` path. The unresolvable-name `#239` case is still covered by Trace 61 and the OCaml `check_flip.sh` suite only. There is no stock-firewall run in Trace 65.

---

## Second-pass review of the OpenBSD flip and `shared-memory-ring` v2

The review covers DNS port allocation, the frontend ring and OpenBSD 7.6 `pf.conf`.

The isolation conclusions above hold up: placing an OpenBSD HVM as `--ipv4-gw` behind `qubes-mirage-firewall` does not give OpenBSD a path into AppVMs, and none of these opt-in Mirage issues meet the QSB bar (`02-outside-threat-model-worth-fixing` is the right bucket). The v2 draft had three bugs (`My_nat.free_udp_port` checking the wrong NAT direction and hijacking active AppVM DNS replies, per-client `rx_ring` exceptions escaping `Lwt.async` to `exit 2`, and `pf.conf` leaving OpenBSD's external interface IP reachable from AppVMs), plus the unpatched `Ring.Rpc.Front` loop in `shared-memory-ring` and minor `send_dns_client_query` / `rules.ml` edge cases; all are now fixed, tested, and rebuilt reproducibly.

### 1. `send_dns_client_query` when `t.uplink = None`

Wire checksums are valid and non-zero. `transmit_ipv4` serializes the packet through `Nat_packet.into_cstruct` into a zeroed buffer (`Cstruct.memset cs 0` in `mirage-net-xen`). `Ipv4_packet.Marshal.into_cstruct` computes the RFC 791 IPv4 header checksum, and `Udp_packet.Marshal.into_cstruct` computes the full RFC 768 ones-complement checksum over `[pseudoheader; udp_header; payload]`, converting `0x0000` to `0xffff` so OpenBSD PF and upstream resolvers never see a zero checksum.

When OpenBSD (`t.config.netvm_ip`) is not connected yet, `Client_eth.lookup t.clients t.config.netvm_ip` returns `None`, `send_dns_client_query` returns `Error (`Msg "failure")` immediately without waiting 5 seconds, `My_dns.send_recv` removes the request key and releases the reserved UDP port, and `Dns_client` does not negatively cache transport errors. Once OpenBSD connects, the next packet triggers a fresh DNS lookup and succeeds.

Commit 2 made two changes to `send_dns_client_query`:

- `mirage-net-xen` reads `mtu` from the guest-writable frontend XenStore path (`device/vif/<id>/mtu`). If `pkt_len > 65535` or `iface#mtu < 36` (20-byte IPv4 header + 8-byte UDP header + 8-byte minimum fragment unit), `send_dns_client_query` now returns `Error (`Msg "DNS request not sent")` immediately instead of hitting `Nat_packet.into_cstruct`'s `assert (mtu > ip_header_len + transport_header_len)` inside `transmit_ipv4` and stalling 5 seconds on an unsent query.
- `id` was `0` unconditionally. It now picks a random 16-bit IP ID via `Mirage_crypto_rng.generate` whenever `pkt_len > iface#mtu` (matching `Static_ipv4.write` in `mirage-tcpip`) while keeping `0` for unfragmented queries.

### 2. DNS reply interception (`client_handle_ipv4` / `is_dns_reply`) and `My_nat.free_udp_port`

`is_dns_reply` checks all five required conditions before diverting a packet into `dns_responses` on `client_handle_ipv4`:

- `iface#other_ip = router.config.netvm_ip` (AppVM VIFs cannot inject replies into `My_dns`)
- `My_nat.dns_port router.nat udp.dst_port`
- `udp.src_port = 53`
- `Ipaddr.V4.compare ip.dst router.config.Dao.our_ip = 0` (a packet from `dns:53` addressed to an AppVM or external IP is not diverted)
- `ip.src = router.config.Dao.dns || ip.src = router.config.Dao.dns2`

`router.dns_responses` was previously left `None` until `Dispatcher.uplink_listen` ran. `My_dns.create` now calls `Dispatcher.set_dns_responses` directly so `router.dns_responses` is populated as soon as the DNS client is created.

Challenging the "what if an AppVM picked the same UDP port?" question exposed a real port-collision bug in `My_nat.free_udp_port` (present in stock Mirage and kept in v1/v2 draft). When an AppVM sends a UDP query `client_ip:sport -> 10.139.1.1:53` translated to external port `P` on `our_ip`, `mirage-nat` inserts the reply mapping under the inbound key `(10.139.1.1, our_ip, (53, P))`. `My_nat.free_udp_port` only checked `Nat.is_port_free t.table `Udp ~src:our_ip ~dst:10.139.1.1 ~src_port:P ~dst_port:53` (the outbound tuple, which is never in `t.table`). As a result, `free_udp_port` treated `P` as free even when an AppVM already held `P`, added `P` to `t.udp_dns`, and caused `is_dns_reply` to hijack the AppVM's incoming DNS reply (`10.139.1.1:53 -> our_ip:P`) into `dns_responses`. `My_nat.free_udp_port` now checks both the inbound reply tuple `(~src:dst, ~dst:src, ~src_port:dst_port, ~dst_port:src_port)` and the outbound tuple. New scenario `f1-nat-collision` reproduces the hijack before this fix and passes after it.

### 3. Fail-closed `dsthost=` rules in `rules.ml`

`Rules.Classifier.matches_dest` fails closed without mutating `iface#get_rules`, adding NAT state, or poisoning `Dns_cache` on transport errors:

- In a three-rule chain (`0000 accept dsthost=good.example`, `0001 drop dsthost=bad.example`, `0002 accept`), a packet to a test address when DNS is unreachable gets `No_match` on rule `0000`, hits fail-closed `Match rule` (`Drop`) on rule `0001`, and stops in `find_first_match` before reaching rule `0002`.
- When DNS is up and resolves both names, a packet to an address that neither name resolves to falls through `0000` and `0001` to `0002` (`FORWARDED`), while a packet to the address of `bad.example` matches `0001` (`DROPPED`). New scenario `f2-three-rules` verifies both states.
- The leftover `| Error _ -> assert false` branch in `matches_dest` was replaced with total `Error err` matching so no unexpected polymorphic error variant can crash the unikernel.
- `Dns_client.getaddrinfo` maps authoritative `NXDOMAIN` and `NODATA` responses to `Error (`Msg "DNS cache error ...")` and caches them for the SOA TTL. Like Linux `sys-firewall` (`socket.getaddrinfo` raising `gaierror` and dropping traffic for that qube), a `drop dsthost=...` rule naming a nonexistent or IPv6-only domain will also fail closed until it resolves to an IPv4 `A` record.

### 4. `shared-memory-ring-v2.patch` (`Rpc.Front` + `Rpc.Back`) and `conf_vif` isolation

In `shared-memory-ring`, `Ring.Rpc.Front` and `Ring.Rpc.Back` shared two bugs: `ack_responses` spun forever on a hostile `rsp_prod` (`rsp_prod` behind `rsp_cons` or more than `nr_ents` ahead), and 32-bit `req_prod`/`rsp_prod` wrap after 2^32 slots broke `ack_responses`, `get_free_requests`, `has_unconsumed_responses`, and `push_requests_and_check_notify`. `shared-memory-ring-v2.patch` fixes both `Rpc.Front` and `Rpc.Back` with 32-bit masked indices and `RING_RESPONSE_PROD_OVERFLOW` / `RING_REQUEST_PROD_OVERFLOW` checks (`pending > t.sring.nr_ents`), adds OUnit tests for both sides in `lwt_test/lwt_test.ml` (`dune runtest`: `3/3` in `lwt_test`, `14/14` in `lib_test`), and passes all four 4.3-billion-slot tests (`R1`, `R2`, `R3`, `R4` in `logs/ring-post-all.log`).

`REPORT.md` overstated which `Failure` exceptions `mirage-net-xen`'s `rx_poll` catches to keep other VIFs running:

- `rx_poll` only wraps `tx_ring` (`Unified_RX_Ops.read_packets`). On a client VIF's `rx_ring`, `Ring.Rpc.Back.ack_requests` is called inside `Unified_RX_Ops.post_receive` (`mirage-net-xen/lib/netif.ml` line 581) outside `rx_poll`, so `Failure` escapes `Netif.listen`.
- In `Dispatcher.conf_vif`, `Lwt.async (fun () -> Lwt.pick [ qubesdb_updater; listener ])` had no outer `Lwt.catch`, and neither `mirage/main.ml` nor `Xen_os.Main.run` overrides `Lwt.async_exception_hook` (whose default in `lwt.ml` calls `exit 2`). A hostile client corrupting `rx_ring.req_prod` would therefore still have terminated the entire firewall unikernel.
- Commit 2 in `qubes-mirage-firewall-v2.patch` now wraps `Lwt.pick [ qubesdb_updater; listener ]` inside `Lwt.catch`, logs the error, calls `remove_client router iface`, and disconnects `backend` so other qubes keep running.
- Remaining upstream `mirage-net-xen` note (not patched here): `Unified_RX_Ops.post_receive` appends `rx_ring` requests into `rx_grants` (`Lwt_dllist.t`) on every wake-up without checking `Lwt_dllist.length rx_grants < nr_ents`, so a hostile client advancing `rx_ring.req_prod` by `<= 256` per event without receiving traffic can still grow `rx_grants` in `mirage-net-xen`.

### 5. OpenBSD 7.6 `pf.conf` verification

`REPORT.md` uses the post-4.7 `rdr-to` and `nat-to` filter options, not the obsolete `rdr on ... ->` syntax. Review against the OpenBSD 7.6 `pf.conf(5)` manual and BNF grammar led to three fixes in `REPORT.md`:

- `block in quick on $int_if to ($int_if)` only blocked OpenBSD's internal VIF address (`Y`). If OpenBSD runs `sshd` on `0.0.0.0:22` (the default), an AppVM with default `accept` rules could still connect to OpenBSD's `sshd` via `$ext_if`'s LAN IP! The rule now blocks `{ ($int_if), ($ext_if), 127.0.0.0/8 }` (placed right below the `pass in quick ... port domain rdr-to $dns_srv` rule so DNS redirection to `127.0.0.1` still works while direct connections to OpenBSD's interfaces fail).
- `pass out on $ext_if inet nat-to ($ext_if)` NATed OpenBSD's own outbound traffic as well as forwarded traffic. Replaced with `match out on $ext_if inet from $fw nat-to ($ext_if:0)` plus `pass out on $ext_if inet`.
- Added explicit note that OpenBSD defaults to `net.inet.ip.forwarding=0` and requires `sysctl net.inet.ip.forwarding=1` (`/etc/sysctl.conf`) plus a return route to `$fw` on `$int_if`.

### Verification summary

| Check | Result |
|---|---|
| `git am --whitespace=error qubes-mirage-firewall-v2.patch` on `1c582c82f6da` | Clean apply, tree `544dda0ad2b9135576546e93ed02753be9b36c43` |
| `tests/run_all.sh` (`suite22` on `pre` / `v1` / `v2`) | `pre`: exit 1 (12 fails); `v1`: exit 0 (21/21); `v2`: exit 0 (21/21, `ocamlformat 0.27.0` 0 diffs) |
| `tests/check_flip.sh` (17 scenarios, 23 checks on `pre` / `v1` / `v2`) | `pre`: 16/23 fail; `v1`: 10/23 fail; `v2`: 23/23 pass |
| Reproducible `qubes-firewall-v2.xen` (`unikernel-runA` vs `unikernel-runB`) | Both builds `78935fec9a73d8d1469f29028630ae4c9384579f4e21122c896f5d684dacd45e` |
| `shared-memory-ring-v2.patch` (`dune runtest` + `ring_test` R1..R4) | `dune runtest`: 3/3 + 14/14 OK; R1..R4 all loop on stock, all 4 pass on v2 |

Not tested: live Xen boot of `qubes-firewall-v2.xen`, live OpenBSD HVM dual-VIF boot/unplug order, `pfctl -nf` on a running OpenBSD 7.6 VM, and rebuilding the Xen unikernel with `shared-memory-ring-v2.patch` vendored into `duniverse`. (Update 12 Dec: the ring fix was later rebuilt into the firewall and run live for PR #46, [end-to-end record](../proofs/mirage__shared-memory-ring__46/README.md). Later runs on bare-metal Xen booted the `v2_full` image, with a real OpenBSD 7.6 HVM behind it in [Trace 65](../traces/65-baremetal-openbsd76-hvm-mirage-v2full-flip.txt), as the sections above describe.)

Models used: text of this page rewritten by Claude Opus 5.5 from the earlier version. Review by GPT 6.3 Astra.

Written with AI assistance.

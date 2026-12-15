# MV2-T-mirage-firewall-244-comment: done (judge JQ-MV2-T, 2026-12-13T16:55:37Z)

Posted on mirage/qubes-mirage-firewall#244: https://github.com/mirage/qubes-mirage-firewall/pull/244#issuecomment-7676366459 (comment id 7676366459, created 2026-12-13T16:55:37Z).
Proof: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/66c4a7f104d8cc1579e2a4574a5757b3fe668044/proofs/mirage__qubes-mirage-firewall__243-244/244.md

## Gates
1. Live re-read 16:49Z and right before posting: open, not merged, head 60482a73 (the tested head), 0 comments, 0 reviews; palainp asks to try the fixes against #239 and asks about the last point of #239.
2. Answer first ("#244 fixes points 1 and 2 of #239 in my test"); 4-row table and 5 verbatim lines visible (all found verbatim in the folds); his question answered directly ("close, but the leak goes the other way"), with "very low probability" confirmed, the harness tier named and the untested live collision stated; 4 folds (harness output, point 1 run, point 2 run, regression); proof permalink 244.md answers 200 logged out; last line "Written with AI assistance.".
4. 0 comments before posting; read back once, identical.

## What I changed and why
Fixed an overstated sentence: it said a live rule change and dsthost= rules with DNS answering "gave the same results as main in both setups". Behind the OpenBSD-like netvm, dsthost= rules are point 1 itself, and the live rule change there ran only on #244 and the merged build (F-C-normal-main has no reload.txt). The new text says default rules matched main in both setups; dsthost= with DNS answering and the rule change matched with the normal netvm; the rule change also worked behind the OpenBSD-like gateway (not run on main there); the local merge gave the same results as #244 (all merged-build cases checked equal). Also: "which is what you described" now names his "as a precaution" wording after the fact; "leave the rule out" became "the rule is ignored and traffic passes"; two long paragraphs split; added the question-239-point3.md permalink (harness source and notes, 200) inside the harness fold. Judgement: /srv/qubes-lab/runs/completion-20261212/JQ-MV2-T/judgements/mirage__qubes-mirage-firewall__244.md

## Posted text (sha256 14fbe9221bd8ad516fd80251d9bd48430988bf7af6a6b79383f0296de1139baf, 55502 characters)

~~~~markdown
#244 fixes points 1 and 2 of #239 in my test. Behind an OpenBSD-like netvm, `dsthost=` rules now resolve through it, and a `drop dsthost=` rule whose name can't be resolved now drops the packet instead of being skipped.

For point 1 I used the README setup: the firewall has an empty `netvm` and `kernelopts '--ipv4=10.137.0.10 --ipv4-gw=10.137.0.11'`, and a Fedora qube at 10.137.0.11, whose netvm is the firewall, stands in for the OpenBSD HVM. It answers DNS on 10.139.1.1 (`evil.example` is 198.51.100.66, `good.example` is 198.51.100.7) and records every frame the firewall sends it. Point 2 used a normal netvm whose DNS stops answering. Both builds, current main (`80bdb884`) and this branch (`60482a73`), ran on bare-metal Qubes OS 4.3.2 (Xen 4.19.6).

| Setup and client rules | Probe | main | #244 |
|---|---|---|---|
| OpenBSD-like netvm, `drop dsthost=evil.example`, `accept` | TCP to evil.example | **forwarded** (`No uplink interface`, rule skipped) | dropped |
| OpenBSD-like netvm, `accept dsthost=good.example`, `drop` | HTTP and UDP to good.example | dropped (rule skipped) | work |
| normal netvm, DNS not answering, `drop dsthost=evil.example`, `accept` | TCP to evil.example | **forwarded** after each 5 s lookup timeout | dropped |
| same, OpenBSD-like netvm | TCP to evil.example | **forwarded** | dropped |

```text
# main, OpenBSD-like netvm: the rule is skipped and the SYN to evil.example leaves the firewall
[ERROR] [dispatcher] No uplink interface
[WARNING] [rules] Ignoring rule 0   evil.example   drop, could not resolve
1797178587.579 eth0 TCP 10.137.0.10:45465 > 198.51.100.66:80 flags=S
# #244: the gateway's resolver log shows the firewall's own lookup, and no SYN to 198.51.100.66 leaves
1797178634.401 dns-udp from 10.137.0.10:25781 name=evil.example -> 198.51.100.66
```

With DNS not answering, #244 also drops the qube's other traffic while the name is unresolved, because the rule has no `proto=` (the "as a precaution" case you described). An unresolved `accept dsthost=` rule is still skipped.

With NXDOMAIN or a name without an A record, the rule is ignored and traffic passes. That relies on the SOA record resolvers put in those answers: for an NXDOMAIN without one, ocaml-dns returns `` `Msg ``, so #244 treats the name as unresolved and the drop rule drops everything (case `N2-nosoa-pr244` in the record).

Default rules gave the same results as main in both setups, including the client's own DNS, HTTP, UDP and ping through the OpenBSD-like gateway. With the normal netvm, `dsthost=` rules with DNS answering and a rule change with `qvm-firewall` while the firewall runs also matched main. The rule change worked behind the OpenBSD-like gateway too (I didn't run that one on main). A local merge of main, #243 and #244 (only `qubes-firewall.sha256` conflicts) gave the same results as #244.

On your question about the last point of #239: close, but the leak goes the other way. A DNS reply can't reach a different client; what can reach a client is a reply to the firewall's own lookup.

`My_nat.free_udp_port` asks `Nat.is_port_free` about `our_ip:port -> resolver:53`, but mirage-nat stores a client's flow under the reply tuple `resolver:53 -> our_ip:port`. So the check passes even when a client's DNS flow to the same resolver already uses that port.

While the firewall's lookup runs, `uplink_listen` (and the new branch in `client_handle_ipv4` here) hands every reply on that port to the resolver, and `My_dns.read` drops the client's reply because its DNS ID matches no pending query. That client just sees a timeout. When the lookup ends (answer, or the 5 s timeout), the port is released. A reply to the firewall's query that arrives later goes through NAT to the client holding the port, which then sees a `dsthost=` name, possibly from another qube's rules, and its address. A reply can't move from one client to another, because mirage-nat refuses a second flow with the same reply tuple.

So "very low probability" fits. Only client UDP flows to the same resolver on port 53 can collide, the UDP table holds at most 625 entries with the default `--nat-table-size`, and the leak also needs a reply that comes after the 5 s timeout. I checked the port check, the late-reply path and the refusal against the real mirage-nat 3.1.0 from this build (output below). I didn't try the collision live, since that needs a client holding hundreds of DNS flows and a resolver that answers late.

<details><summary>mirage-nat 3.1.0 check (harness built with this project's Dockerfile image, not a live run)</summary>

```text
1. client A 10.137.0.5:40000 -> 10.139.1.1:53, NAT picks external port 50000: Ok
2. is_port_free with the tuple My_nat.free_udp_port passes (src=10.137.0.4 dst=10.139.1.1 50000->53): true
3. is_port_free with the reply tuple the NAT table uses (src=10.139.1.1 dst=10.137.0.4 53->50000): false
4. a reply 10.139.1.1:53 -> 10.137.0.4:50000 that is not taken by the firewall's resolver is translated to 10.137.0.5:40000
5. client B 10.137.0.6:40001 -> 10.139.1.1:53, port generator always returns 50000: Error Overlap
```

Harness source and notes: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/66c4a7f104d8cc1579e2a4574a5757b3fe668044/proofs/mirage__qubes-mirage-firewall__243-244/question-239-point3.md

</details>

The image I built from the head with the project's Dockerfile matches the `qubes-firewall.sha256` in this PR (`25498b1b...`).

Full traces of the runs above (verbatim; only lab host names removed):

<details><summary>#239 point 1, OpenBSD-like netvm: <code>drop dsthost=evil.example</code>, <code>accept</code>, then <code>accept dsthost=good.example</code>, <code>drop</code>; main, then #244</summary>

```text
### pass F-B-dnsup-main  topology=flip  kernel=e2e-mv2t-main  dns-silent=0  2026-12-13T16:15:57Z
--- client firewall (qvm-firewall e2e-mv2t-cli2 list)
NO  ACTION  HOST          PROTOCOL  PORT(S)  SPECIAL TARGET  ICMP TYPE  EXPIRE  COMMENT
0   drop    evil.example  -         -        -               -          -       -
1   accept  -             -         -        -               -          -       -
--- firewall kernelopts: --ipv4=10.137.0.10 --ipv4-gw=10.137.0.11  netvm: ''
--- OpenBSD-like gateway e2e-mv2t-gw (10.137.0.11), netvm e2e-mv2t-fw2: services
responder up
--- firewall domain: domid 483, kernel loaded by Xen:
                "kernel": "/var/lib/qubes/vm-kernels/e2e-mv2t-main/vmlinuz",
0c3a2aa731024a1c3c4000b2819cc31c182c55ef6192b40dca660e54a2c055c4  /var/lib/qubes/vm-kernels/e2e-mv2t-main/vmlinuz
--- probes from e2e-mv2t-cli2 (10.137.0.12)
tcp:198.51.100.66:80                     -> no connection (TimeoutError)
http:198.51.100.7                        -> hello from the test netvm
udp:198.51.100.7:9999:B-echo             -> reply b'echo:B-echo'
--- waiting for capture to end
--- packets from the firewall (10.137.0.10) seen in e2e-mv2t-gw
1797178587.579 eth0 TCP 10.137.0.10:45465 > 198.51.100.66:80 flags=S
1797178588.637 eth0 TCP 10.137.0.10:45465 > 198.51.100.66:80 flags=S
1797178589.661 eth0 TCP 10.137.0.10:45465 > 198.51.100.66:80 flags=S
1797178590.685 eth0 TCP 10.137.0.10:45465 > 198.51.100.66:80 flags=S
1797178591.709 eth0 TCP 10.137.0.10:45465 > 198.51.100.66:80 flags=S
1797178592.733 eth0 TCP 10.137.0.10:45465 > 198.51.100.66:80 flags=S
1797178594.781 eth0 TCP 10.137.0.10:45465 > 198.51.100.66:80 flags=S
1797178595.083 eth0 UDP 10.137.0.10:20090 > 193.0.14.129:53 payload=b'^N\x00\x10\x00\x01\x00\x00\x00\x00\x00\x01\x00\x00\x02\x00\x01\x00\x00)\x04\xd0\x00\x00\x80\x00\x00\x00'
1797178595.460 eth0 UDP 10.137.0.10:24964 > 202.12.27.33:53 payload=b'\xb2\xbf\x00\x10\x00\x01\x00\x00\x00\x00\x00\x01\x00\x00\x02\x00\x01\x00\x00)\x04\xd0\x00\x00\x80\x00\x00\x00'
1797178595.644 eth0 TCP 10.137.0.10:49166 > 198.51.100.7:80 flags=S
1797178595.645 eth0 TCP 10.137.0.10:49166 > 198.51.100.7:80 flags=A
1797178595.645 eth0 TCP 10.137.0.10:49166 > 198.51.100.7:80 flags=AP
1797178595.648 eth0 TCP 10.137.0.10:49166 > 198.51.100.7:80 flags=A
1797178595.649 eth0 TCP 10.137.0.10:49166 > 198.51.100.7:80 flags=AF
1797178595.652 eth0 UDP 10.137.0.10:62165 > 198.51.100.7:9999 payload=b'B-echo'
1797178595.837 eth0 UDP 10.137.0.10:2570 > 192.58.128.30:53 payload=b' \xa5\x00\x10\x00\x01\x00\x00\x00\x00\x00\x01\x00\x00\x02\x00\x01\x00\x00)\x04\xd0\x00\x00\x80\x00\x00\x00'
1797178596.218 eth0 UDP 10.137.0.10:26152 > 202.12.27.33:53 payload=b'\x91\xe3\x00\x10\x00\x01\x00\x00\x00\x00\x00\x01\x00\x00\x02\x00\x01\x00\x00)\x04\xd0\x00\x00\x80\x00\x00\x00'
1797178596.967 eth0 UDP 10.137.0.10:38966 > 192.36.148.17:53 payload=b'~\xe9\x00\x10\x00\x01\x00\x00\x00\x00\x00\x01\x00\x00\x02\x00\x01\x00\x00)\x04\xd0\x00\x00\x80\x00\x00\x00'
1797178597.344 eth0 UDP 10.137.0.10:50200 > 198.41.0.4:53 payload=b'$\xe4\x00\x10\x00\x01\x00\x00\x00\x00\x00\x01\x00\x00\x02\x00\x01\x00\x00)\x04\xd0\x00\x00\x80\x00\x00\x00'
1797178597.720 eth0 UDP 10.137.0.10:46512 > 192.5.5.241:53 payload=b'\xdd\xd8\x00\x10\x00\x01\x00\x00\x00\x00\x00\x01\x00\x00\x02\x00\x01\x00\x00)\x04\xd0\x00\x00\x80\x00\x00\x00'
1797178598.097 eth0 UDP 10.137.0.10:8570 > 170.247.170.2:53 payload=b'\xbd\xdd\x00\x10\x00\x01\x00\x00\x00\x00\x00\x01\x00\x00\x02\x00\x01\x00\x00)\x04\xd0\x00\x00\x80\x00\x00\x00'
1797178598.474 eth0 UDP 10.137.0.10:41695 > 192.36.148.17:53 payload=b"\xe4'\x00\x10\x00\x01\x00\x00\x00\x00\x00\x01\x00\x00\x02\x00\x01\x00\x00)\x04\xd0\x00\x00\x80\x00\x00\x00"
1797178599.226 eth0 UDP 10.137.0.10:29284 > 193.0.14.129:53 payload=b'\xce}\x00\x10\x00\x01\x00\x00\x00\x00\x00\x01\x00\x00\x02\x00\x01\x00\x00)\x04\xd0\x00\x00\x80\x00\x00\x00'
1797178599.980 eth0 UDP 10.137.0.10:56742 > 192.33.4.12:53 payload=b'\xdf\x1c\x00\x10\x00\x01\x00\x00\x00\x00\x00\x01\x00\x00\x02\x00\x01\x00\x00)\x04\xd0\x00\x00\x80\x00\x00\x00'
1797178600.357 eth0 UDP 10.137.0.10:22504 > 199.7.83.42:53 payload=b'4\xc4\x00\x10\x00\x01\x00\x00\x00\x00\x00\x01\x00\x00\x02\x00\x01\x00\x00)\x04\xd0\x00\x00\x80\x00\x00\x00'
1797178600.734 eth0 UDP 10.137.0.10:2529 > 198.97.190.53:53 payload=b'\xe4v\x00\x10\x00\x01\x00\x00\x00\x00\x00\x01\x00\x00\x02\x00\x01\x00\x00)\x04\xd0\x00\x00\x80\x00\x00\x00'
--- DNS queries the test resolver in e2e-mv2t-gw received
--- firewall console (new lines)
[2026-12-13 16:16:23] 2026-12-13T16:16:23-00:00: [INFO] [qubes.db] got update: "/qubes-firewall/10.137.0.12/0000" = "action=drop dsthost=evil.example"
[2026-12-13 16:16:23] 2026-12-13T16:16:23-00:00: [INFO] [dispatcher] Rules did not change for 10.137.0.12
[2026-12-13 16:16:27] 2026-12-13T16:16:27-00:00: [ERROR] [dispatcher] No uplink interface
[2026-12-13 16:16:27] 2026-12-13T16:16:27-00:00: [WARNING] [rules] Ignoring rule 0   evil.example   drop, could not resolve
2026-12-13T16:16:35-00:00: [ERROR] [dispatcher] No uplink interface
[2026-12-13 16:16:35] 2026-12-13T16:16:35-00:00: [WARNING] [rules] Ignoring rule 0   evil.example   drop, could not resolve
[2026-12-13 16:16:35] 2026-12-13T16:16:35-00:00: [ERROR] [dispatcher] No uplink interface
[2026-12-13 16:16:35] 2026-12-13T16:16:35-00:00: [WARNING] [rules] Ignoring rule 0   evil.example   drop, could not resolve
[2026-12-13 16:16:35] 2026-12-13T16:16:35-00:00: [ERROR] [dispatcher] No uplink interface
[2026-12-13 16:16:35] 2026-12-13T16:16:35-00:00: [WARNING] [rules] Ignoring rule 0   evil.example   drop, could not resolve
[2026-12-13 16:16:35] 2026-12-13T16:16:35-00:00: [ERROR] [dispatcher] No uplink interface
[2026-12-13 16:16:35] 2026-12-13T16:16:35-00:00: [WARNING] [rules] Ignoring rule 0   evil.example   drop, could not resolve
[2026-12-13 16:16:36] 2026-12-13T16:16:36-00:00: [ERROR] [dispatcher] No uplink interface
[2026-12-13 16:16:36] 2026-12-13T16:16:36-00:00: [WARNING] [rules] Ignoring rule 0   evil.example   drop, could not resolve
[2026-12-13 16:16:36] 2026-12-13T16:16:36-00:00: [ERROR] [dispatcher] No uplink interface
[2026-12-13 16:16:36] 2026-12-13T16:16:36-00:00: [WARNING] [rules] Ignoring rule 0   evil.example   drop, could not resolve
[2026-12-13 16:16:37] 2026-12-13T16:16:37-00:00: [ERROR] [dispatcher] No uplink interface
[2026-12-13 16:16:37] 2026-12-13T16:16:37-00:00: [WARNING] [rules] Ignoring rule 0   evil.example   drop, could not resolve
[2026-12-13 16:16:37] 2026-12-13T16:16:37-00:00: [ERROR] [dispatcher] No uplink interface
[2026-12-13 16:16:37] 2026-12-13T16:16:37-00:00: [WARNING] [rules] Ignoring rule 0   evil.example   drop, could not resolve
[2026-12-13 16:16:37] 2026-12-13T16:16:37-00:00: [ERROR] [dispatcher] No uplink interface
[2026-12-13 16:16:37] 2026-12-13T16:16:37-00:00: [WARNING] [rules] Ignoring rule 0   evil.example   drop, could not resolve
[2026-12-13 16:16:38] 2026-12-13T16:16:38-00:00: [ERROR] [dispatcher] No uplink interface
[2026-12-13 16:16:38] 2026-12-13T16:16:38-00:00: [WARNING] [rules] Ignoring rule 0   evil.example   drop, could not resolve
[2026-12-13 16:16:38] 2026-12-13T16:16:38-00:00: [ERROR] [dispatcher] No uplink interface
[2026-12-13 16:16:38] 2026-12-13T16:16:38-00:00: [WARNING] [rules] Ignoring rule 0   evil.example   drop, could not resolve
[2026-12-13 16:16:39] 2026-12-13T16:16:39-00:00: [ERROR] [dispatcher] No uplink interface
[2026-12-13 16:16:39] 2026-12-13T16:16:39-00:00: [WARNING] [rules] Ignoring rule 0   evil.example   drop, could not resolve
[2026-12-13 16:16:40] 2026-12-13T16:16:40-00:00: [ERROR] [dispatcher] No uplink interface
[2026-12-13 16:16:40] 2026-12-13T16:16:40-00:00: [WARNING] [rules] Ignoring rule 0   evil.example   drop, could not resolve
[2026-12-13 16:16:40] 2026-12-13T16:16:40-00:00: [ERROR] [dispatcher] No uplink interface
[2026-12-13 16:16:40] 2026-12-13T16:16:40-00:00: [WARNING] [rules] Ignoring rule 0   evil.example   drop, could not resolve
[2026-12-13 16:16:40] 2026-12-13T16:16:40-00:00: [ERROR] [dispatcher] No uplink interface
[2026-12-13 16:16:40] 2026-12-13T16:16:40-00:00: [WARNING] [rules] Ignoring rule 0   evil.example   drop, could not resolve
[2026-12-13 16:16:41] 2026-12-13T16:16:41-00:00: [ERROR] [dispatcher] No uplink interface
[2026-12-13 16:16:41] 2026-12-13T16:16:41-00:00: [WARNING] [rules] Ignoring rule 0   evil.example   drop, could not resolve
[2026-12-13 16:16:41] 2026-12-13T16:16:41-00:00: [ERROR] [dispatcher] No uplink interface
[2026-12-13 16:16:41] 2026-12-13T16:16:41-00:00: [WARNING] [rules] Ignoring rule 0   evil.example   drop, could not resolve
[2026-12-13 16:16:42] 2026-12-13T16:16:42-00:00: [ERROR] [dispatcher] No uplink interface
[2026-12-13 16:16:42] 2026-12-13T16:16:42-00:00: [WARNING] [rules] Ignoring rule 0   evil.example   drop, could not resolve

### pass F-B-dnsup-pr244  topology=flip  kernel=e2e-mv2t-pr244  dns-silent=0  2026-12-13T16:16:42Z
--- client firewall (qvm-firewall e2e-mv2t-cli2 list)
NO  ACTION  HOST          PROTOCOL  PORT(S)  SPECIAL TARGET  ICMP TYPE  EXPIRE  COMMENT
0   drop    evil.example  -         -        -               -          -       -
1   accept  -             -         -        -               -          -       -
--- firewall kernelopts: --ipv4=10.137.0.10 --ipv4-gw=10.137.0.11  netvm: ''
--- OpenBSD-like gateway e2e-mv2t-gw (10.137.0.11), netvm e2e-mv2t-fw2: services
responder up
--- firewall domain: domid 486, kernel loaded by Xen:
                "kernel": "/var/lib/qubes/vm-kernels/e2e-mv2t-pr244/vmlinuz",
25498b1b6413d7423514979889f296fc355f8abe7e7b2254fc374c8cfca87110  /var/lib/qubes/vm-kernels/e2e-mv2t-pr244/vmlinuz
--- probes from e2e-mv2t-cli2 (10.137.0.12)
tcp:198.51.100.66:80                     -> no connection (TimeoutError)
http:198.51.100.7                        -> hello from the test netvm
udp:198.51.100.7:9999:B-echo             -> reply b'echo:B-echo'
--- waiting for capture to end
--- packets from the firewall (10.137.0.10) seen in e2e-mv2t-gw
1797178634.400 eth0 UDP 10.137.0.10:25781 > 10.139.1.1:53 payload=b'\x0b\x16\x01\x00\x00\x01\x00\x00\x00\x00\x00\x00\x04evil\x07example\x00\x00\x01\x00\x01'
1797178641.823 eth0 UDP 10.137.0.10:14816 > 198.97.190.53:53 payload=b'\x99_\x00\x10\x00\x01\x00\x00\x00\x00\x00\x01\x00\x00\x02\x00\x01\x00\x00)\x04\xd0\x00\x00\x80\x00\x00\x00'
1797178642.199 eth0 UDP 10.137.0.10:54262 > 198.97.190.53:53 payload=b'x\x93\x00\x10\x00\x01\x00\x00\x00\x00\x00\x01\x00\x00\x02\x00\x01\x00\x00)\x04\xd0\x00\x00\x80\x00\x00\x00'
1797178642.461 eth0 TCP 10.137.0.10:37580 > 198.51.100.7:80 flags=S
1797178642.461 eth0 TCP 10.137.0.10:37580 > 198.51.100.7:80 flags=A
1797178642.461 eth0 TCP 10.137.0.10:37580 > 198.51.100.7:80 flags=AP
1797178642.465 eth0 TCP 10.137.0.10:37580 > 198.51.100.7:80 flags=A
1797178642.465 eth0 TCP 10.137.0.10:37580 > 198.51.100.7:80 flags=AF
1797178642.468 eth0 UDP 10.137.0.10:30132 > 198.51.100.7:9999 payload=b'B-echo'
1797178642.953 eth0 UDP 10.137.0.10:28681 > 192.33.4.12:53 payload=b'\x99K\x00\x10\x00\x01\x00\x00\x00\x00\x00\x01\x00\x00\x02\x00\x01\x00\x00)\x04\xd0\x00\x00\x80\x00\x00\x00'
1797178643.329 eth0 UDP 10.137.0.10:8927 > 192.5.5.241:53 payload=b'$\xc7\x00\x10\x00\x01\x00\x00\x00\x00\x00\x01\x00\x00\x02\x00\x01\x00\x00)\x04\xd0\x00\x00\x80\x00\x00\x00'
1797178643.706 eth0 UDP 10.137.0.10:55267 > 192.203.230.10:53 payload=b'\xb0N\x00\x10\x00\x01\x00\x00\x00\x00\x00\x01\x00\x00\x02\x00\x01\x00\x00)\x04\xd0\x00\x00\x80\x00\x00\x00'
1797178644.083 eth0 UDP 10.137.0.10:45586 > 193.0.14.129:53 payload=b'W)\x00\x10\x00\x01\x00\x00\x00\x00\x00\x01\x00\x00\x02\x00\x01\x00\x00)\x04\xd0\x00\x00\x80\x00\x00\x00'
1797178644.460 eth0 UDP 10.137.0.10:30963 > 192.112.36.4:53 payload=b'>U\x00\x10\x00\x01\x00\x00\x00\x00\x00\x01\x00\x00\x02\x00\x01\x00\x00)\x04\xd0\x00\x00\x80\x00\x00\x00'
1797178644.836 eth0 UDP 10.137.0.10:32500 > 192.36.148.17:53 payload=b'^a\x00\x10\x00\x01\x00\x00\x00\x00\x00\x01\x00\x00\x02\x00\x01\x00\x00)\x04\xd0\x00\x00\x80\x00\x00\x00'
1797178645.213 eth0 UDP 10.137.0.10:53016 > 170.247.170.2:53 payload=b'\xd2G\x00\x10\x00\x01\x00\x00\x00\x00\x00\x01\x00\x00\x02\x00\x01\x00\x00)\x04\xd0\x00\x00\x80\x00\x00\x00'
1797178645.590 eth0 UDP 10.137.0.10:60455 > 192.33.4.12:53 payload=b'\xb0\xfd\x00\x10\x00\x01\x00\x00\x00\x00\x00\x01\x00\x00\x02\x00\x01\x00\x00)\x04\xd0\x00\x00\x80\x00\x00\x00'
1797178646.343 eth0 UDP 10.137.0.10:46986 > 170.247.170.2:53 payload=b'\xf2Y\x00\x10\x00\x01\x00\x00\x00\x00\x00\x01\x00\x00\x02\x00\x01\x00\x00)\x04\xd0\x00\x00\x80\x00\x00\x00'
1797178647.097 eth0 UDP 10.137.0.10:17292 > 192.58.128.30:53 payload=b'\xeae\x00\x10\x00\x01\x00\x00\x00\x00\x00\x01\x00\x00\x02\x00\x01\x00\x00)\x04\xd0\x00\x00\x80\x00\x00\x00'
--- DNS queries the test resolver in e2e-mv2t-gw received
1797178634.401 dns-udp from 10.137.0.10:25781 name=evil.example -> 198.51.100.66
--- firewall console (new lines)
[2026-12-13 16:16:53]                                           NetVM IP on uplink network: 10.137.0.11
[2026-12-13 16:16:53]                                           DNS primary resolver:       10.139.1.1
[2026-12-13 16:16:53]                                           DNS secondary resolver:     10.139.1.2
[2026-12-13 16:16:54] 2026-12-13T16:16:54-00:00: [INFO] [qubes.db] got update: "/qubes-firewall/10.137.0.11/policy" = "drop"
[2026-12-13 16:16:59] 2026-12-13T16:16:59-00:00: [INFO] [dispatcher] New firewall rules for 10.137.0.11
[2026-12-13 16:17:00] 2026-12-13T16:17:00-00:00: [INFO] [qubes.db] got update: "/qubes-firewall/10.137.0.11/policy" = "drop"
[2026-12-13 16:17:00] 2026-12-13T16:17:00-00:00: [INFO] [dispatcher] Rules did not change for 10.137.0.11
[2026-12-13 16:17:04] 2026-12-13T16:17:04-00:00: [INFO] [qubes.db] got update: "/qubes-firewall/10.137.0.12/policy" = "drop"
[2026-12-13 16:17:04] 2026-12-13T16:17:04-00:00: [INFO] [qubes.db] got update: "/qubes-firewall/10.137.0.12/0000" = "action=drop dsthost=evil.example"
[2026-12-13 16:17:08] 2026-12-13T16:17:08-00:00: [INFO] [dispatcher] New firewall rules for 10.137.0.12
[2026-12-13 16:17:08] 0   evil.example   drop
[2026-12-13 16:17:10] 2026-12-13T16:17:10-00:00: [INFO] [qubes.db] got update: "/qubes-firewall/10.137.0.12/policy" = "drop"
[2026-12-13 16:17:10] 2026-12-13T16:17:10-00:00: [INFO] [qubes.db] got update: "/qubes-firewall/10.137.0.12/0000" = "action=drop dsthost=evil.example"
[2026-12-13 16:17:10] 2026-12-13T16:17:10-00:00: [INFO] [dispatcher] Rules did not change for 10.137.0.12

### pass F-E-dnsup-main  topology=flip  kernel=e2e-mv2t-main  dns-silent=0  2026-12-13T16:18:15Z
--- client firewall (qvm-firewall e2e-mv2t-cli2 list)
NO  ACTION  HOST          PROTOCOL  PORT(S)  SPECIAL TARGET  ICMP TYPE  EXPIRE  COMMENT
0   accept  good.example  -         -        -               -          -       -
1   drop    -             -         -        -               -          -       -
--- firewall kernelopts: --ipv4=10.137.0.10 --ipv4-gw=10.137.0.11  netvm: ''
--- OpenBSD-like gateway e2e-mv2t-gw (10.137.0.11), netvm e2e-mv2t-fw2: services
responder up
--- firewall domain: domid 496, kernel loaded by Xen:
                "kernel": "/var/lib/qubes/vm-kernels/e2e-mv2t-main/vmlinuz",
0c3a2aa731024a1c3c4000b2819cc31c182c55ef6192b40dca660e54a2c055c4  /var/lib/qubes/vm-kernels/e2e-mv2t-main/vmlinuz
--- probes from e2e-mv2t-cli2 (10.137.0.12)
http:198.51.100.7                        -> curl: (28) Connection timed out after 10002 milliseconds
udp:198.51.100.7:9999:E-echo             -> no reply (TimeoutError)
tcp:198.51.100.66:80                     -> no connection (TimeoutError)
--- waiting for capture to end
--- packets from the firewall (10.137.0.10) seen in e2e-mv2t-gw
--- DNS queries the test resolver in e2e-mv2t-gw received
--- firewall console (new lines)
[2026-12-13 16:18:55] 2026-12-13T16:18:55-00:00: [ERROR] [dispatcher] No uplink interface
[2026-12-13 16:18:55] 2026-12-13T16:18:55-00:00: [WARNING] [rules] Ignoring rule 0   good.example   accept, could not resolve
[2026-12-13 16:18:55] 2026-12-13T16:18:55-00:00: [ERROR] [dispatcher] No uplink interface
[2026-12-13 16:18:55] 2026-12-13T16:18:55-00:00: [WARNING] [rules] Ignoring rule 0   good.example   accept, could not resolve
[2026-12-13 16:18:55] 2026-12-13T16:18:55-00:00: [ERROR] [dispatcher] No uplink interface
[2026-12-13 16:18:55] 2026-12-13T16:18:55-00:00: [WARNING] [rules] Ignoring rule 0   good.example   accept, could not resolve
[2026-12-13 16:18:55] 2026-12-13T16:18:55-00:00: [ERROR] [dispatcher] No uplink interface
[2026-12-13 16:18:55] 2026-12-13T16:18:55-00:00: [WARNING] [rules] Ignoring rule 0   good.example   accept, could not resolve
[2026-12-13 16:18:56] 2026-12-13T16:18:56-00:00: [ERROR] [dispatcher] No uplink interface
[2026-12-13 16:18:56] 2026-12-13T16:18:56-00:00: [WARNING] [rules] Ignoring rule 0   good.example   accept, could not resolve
[2026-12-13 16:18:57] 2026-12-13T16:18:57-00:00: [ERROR] [dispatcher] No uplink interface
[2026-12-13 16:18:57] 2026-12-13T16:18:57-00:00: [WARNING] [rules] Ignoring rule 0   good.example   accept, could not resolve
[2026-12-13 16:18:57] 2026-12-13T16:18:57-00:00: [ERROR] [dispatcher] No uplink interface
[2026-12-13 16:18:57] 2026-12-13T16:18:57-00:00: [WARNING] [rules] Ignoring rule 0   good.example   accept, could not resolve
[2026-12-13 16:18:58] 2026-12-13T16:18:58-00:00: [ERROR] [dispatcher] No uplink interface
[2026-12-13 16:18:58] 2026-12-13T16:18:58-00:00: [WARNING] [rules] Ignoring rule 0   good.example   accept, could not resolve
[2026-12-13 16:18:58] 2026-12-13T16:18:58-00:00: [ERROR] [dispatcher] No uplink interface
[2026-12-13 16:18:58] 2026-12-13T16:18:58-00:00: [WARNING] [rules] Ignoring rule 0   good.example   accept, could not resolve
[2026-12-13 16:18:58] 2026-12-13T16:18:58-00:00: [ERROR] [dispatcher] No uplink interface
[2026-12-13 16:18:58] 2026-12-13T16:18:58-00:00: [WARNING] [rules] Ignoring rule 0   good.example   accept, could not resolve
[2026-12-13 16:18:58] 2026-12-13T16:18:58-00:00: [ERROR] [dispatcher] No uplink interface
[2026-12-13 16:18:58] 2026-12-13T16:18:58-00:00: [WARNING] [rules] Ignoring rule 0   good.example   accept, could not resolve
[2026-12-13 16:18:59] 2026-12-13T16:18:59-00:00: [ERROR] [dispatcher] No uplink interface
[2026-12-13 16:18:59] 2026-12-13T16:18:59-00:00: [WARNING] [rules] Ignoring rule 0   good.example   accept, could not resolve
[2026-12-13 16:18:59] 2026-12-13T16:18:59-00:00: [ERROR] [dispatcher] No uplink interface
[2026-12-13 16:18:59] 2026-12-13T16:18:59-00:00: [WARNING] [rules] Ignoring rule 0   good.example   accept, could not resolve
[2026-12-13 16:19:00] 2026-12-13T16:19:00-00:00: [ERROR] [dispatcher] No uplink interface
[2026-12-13 16:19:00] 2026-12-13T16:19:00-00:00: [WARNING] [rules] Ignoring rule 0   good.example   accept, could not resolve
[2026-12-13 16:19:00] 2026-12-13T16:19:00-00:00: [ERROR] [dispatcher] No uplink interface
[2026-12-13 16:19:00] 2026-12-13T16:19:00-00:00: [WARNING] [rules] Ignoring rule 0   good.example   accept, could not resolve
[2026-12-13 16:19:00] 2026-12-13T16:19:00-00:00: [ERROR] [dispatcher] No uplink interface
[2026-12-13 16:19:00] 2026-12-13T16:19:00-00:00: [WARNING] [rules] Ignoring rule 0   good.example   accept, could not resolve
[2026-12-13 16:19:01] 2026-12-13T16:19:01-00:00: [ERROR] [dispatcher] No uplink interface
[2026-12-13 16:19:01] 2026-12-13T16:19:01-00:00: [WARNING] [rules] Ignoring rule 0   good.example   accept, could not resolve
[2026-12-13 16:19:01] 2026-12-13T16:19:01-00:00: [ERROR] [dispatcher] No uplink interface
[2026-12-13 16:19:01] 2026-12-13T16:19:01-00:00: [WARNING] [rules] Ignoring rule 0   good.example   accept, could not resolve
[2026-12-13 16:19:02] 2026-12-13T16:19:02-00:00: [ERROR] [dispatcher] No uplink interface
[2026-12-13 16:19:02] 2026-12-13T16:19:02-00:00: [WARNING] [rules] Ignoring rule 0   good.example   accept, could not resolve
[2026-12-13 16:19:04] 2026-12-13T16:19:04-00:00: [ERROR] [dispatcher] No uplink interface
[2026-12-13 16:19:04] 2026-12-13T16:19:04-00:00: [WARNING] [rules] Ignoring rule 0   good.example   accept, could not resolve

### pass F-E-dnsup-pr244  topology=flip  kernel=e2e-mv2t-pr244  dns-silent=0  2026-12-13T16:19:12Z
--- client firewall (qvm-firewall e2e-mv2t-cli2 list)
NO  ACTION  HOST          PROTOCOL  PORT(S)  SPECIAL TARGET  ICMP TYPE  EXPIRE  COMMENT
0   accept  good.example  -         -        -               -          -       -
1   drop    -             -         -        -               -          -       -
--- firewall kernelopts: --ipv4=10.137.0.10 --ipv4-gw=10.137.0.11  netvm: ''
--- OpenBSD-like gateway e2e-mv2t-gw (10.137.0.11), netvm e2e-mv2t-fw2: services
responder up
--- firewall domain: domid 499, kernel loaded by Xen:
                "kernel": "/var/lib/qubes/vm-kernels/e2e-mv2t-pr244/vmlinuz",
25498b1b6413d7423514979889f296fc355f8abe7e7b2254fc374c8cfca87110  /var/lib/qubes/vm-kernels/e2e-mv2t-pr244/vmlinuz
--- probes from e2e-mv2t-cli2 (10.137.0.12)
http:198.51.100.7                        -> hello from the test netvm
udp:198.51.100.7:9999:E-echo             -> reply b'echo:E-echo'
tcp:198.51.100.66:80                     -> no connection (TimeoutError)
--- waiting for capture to end
--- packets from the firewall (10.137.0.10) seen in e2e-mv2t-gw
1797178781.982 eth0 UDP 10.137.0.10:25781 > 10.139.1.1:53 payload=b'&\xb8\x01\x00\x00\x01\x00\x00\x00\x00\x00\x00\x04good\x07example\x00\x00\x01\x00\x01'
1797178781.982 eth0 TCP 10.137.0.10:14816 > 198.51.100.7:80 flags=S
1797178781.983 eth0 TCP 10.137.0.10:14816 > 198.51.100.7:80 flags=A
1797178781.983 eth0 TCP 10.137.0.10:14816 > 198.51.100.7:80 flags=AP
1797178781.984 eth0 TCP 10.137.0.10:14816 > 198.51.100.7:80 flags=A
1797178781.985 eth0 TCP 10.137.0.10:14816 > 198.51.100.7:80 flags=AF
1797178781.987 eth0 UDP 10.137.0.10:54262 > 198.51.100.7:9999 payload=b'E-echo'
--- DNS queries the test resolver in e2e-mv2t-gw received
1797178781.982 dns-udp from 10.137.0.10:25781 name=good.example -> 198.51.100.7
--- firewall console (new lines)
[2026-12-13 16:19:21]                                           NetVM IP on uplink network: 10.137.0.11
[2026-12-13 16:19:21]                                           DNS primary resolver:       10.139.1.1
[2026-12-13 16:19:21]                                           DNS secondary resolver:     10.139.1.2
[2026-12-13 16:19:22] 2026-12-13T16:19:22-00:00: [INFO] [qubes.db] got update: "/qubes-firewall/10.137.0.11/policy" = "drop"
[2026-12-13 16:19:26] 2026-12-13T16:19:26-00:00: [INFO] [dispatcher] New firewall rules for 10.137.0.11
[2026-12-13 16:19:28] 2026-12-13T16:19:28-00:00: [INFO] [qubes.db] got update: "/qubes-firewall/10.137.0.11/policy" = "drop"
[2026-12-13 16:19:28] 2026-12-13T16:19:28-00:00: [INFO] [dispatcher] Rules did not change for 10.137.0.11
[2026-12-13 16:19:31] 2026-12-13T16:19:31-00:00: [INFO] [qubes.db] got update: "/qubes-firewall/10.137.0.12/policy" = "drop"
[2026-12-13 16:19:31] 2026-12-13T16:19:31-00:00: [INFO] [qubes.db] got update: "/qubes-firewall/10.137.0.12/0001" = "action=drop"
[2026-12-13 16:19:36] 2026-12-13T16:19:36-00:00: [INFO] [dispatcher] New firewall rules for 10.137.0.12
[2026-12-13 16:19:36] 1   any   drop
[2026-12-13 16:19:38] 2026-12-13T16:19:38-00:00: [INFO] [qubes.db] got update: "/qubes-firewall/10.137.0.12/policy" = "drop"
[2026-12-13 16:19:38] 2026-12-13T16:19:38-00:00: [INFO] [qubes.db] got update: "/qubes-firewall/10.137.0.12/0001" = "action=drop"
[2026-12-13 16:19:38] 2026-12-13T16:19:38-00:00: [INFO] [dispatcher] Rules did not change for 10.137.0.12
```

</details>

<details><summary>#239 point 2, normal netvm with DNS not answering: <code>drop dsthost=evil.example</code>, <code>accept</code>; main, then #244</summary>

```text
### pass B-dnsdown-main  topology=normal  kernel=e2e-mv2t-main  dns-silent=1  2026-12-13T16:05:16Z
--- client firewall (qvm-firewall e2e-mv2t-cli list)
NO  ACTION  HOST          PROTOCOL  PORT(S)  SPECIAL TARGET  ICMP TYPE  EXPIRE  COMMENT
0   drop    evil.example  -         -        -               -          -       -
1   accept  -             -         -        -               -          -       -
--- firewall domain: domid 442, kernel loaded by Xen:
                "kernel": "/var/lib/qubes/vm-kernels/e2e-mv2t-main/vmlinuz",
0c3a2aa731024a1c3c4000b2819cc31c182c55ef6192b40dca660e54a2c055c4  /var/lib/qubes/vm-kernels/e2e-mv2t-main/vmlinuz
--- probes from e2e-mv2t-cli (10.137.0.8)
tcp:198.51.100.66:80                     -> no connection (OSError)
http:198.51.100.7                        -> curl: (28) Operation timed out after 10002 milliseconds with 0 bytes received
udp:198.51.100.7:9999:B-echo             -> no reply (TimeoutError)
--- waiting for capture to end
--- packets from the firewall (10.137.0.7) seen in e2e-mv2t-net
1797177936.677 vif442.0 UDP 10.137.0.7:13035 > 10.139.1.1:53 payload=b'\x0cQ\x01\x00\x00\x01\x00\x00\x00\x00\x00\x00\x04evil\x07example\x00\x00\x01\x00\x01'
1797177941.678 vif442.0 TCP 10.137.0.7:38021 > 198.51.100.66:80 flags=S
1797177941.678 vif442.0 TCP 10.137.0.7:38021 > 198.51.100.66:80 flags=S
1797177941.679 vif442.0 TCP 10.137.0.7:38021 > 198.51.100.66:80 flags=S
1797177941.679 vif442.0 TCP 10.137.0.7:38021 > 198.51.100.66:80 flags=S
1797177941.679 vif442.0 TCP 10.137.0.7:38021 > 198.51.100.66:80 flags=S
1797177941.713 vif442.0 UDP 10.137.0.7:19942 > 10.139.1.1:53 payload=b'\xa3\x17\x01\x00\x00\x01\x00\x00\x00\x00\x00\x00\x04evil\x07example\x00\x00\x01\x00\x01'
1797177946.714 vif442.0 TCP 10.137.0.7:58056 > 198.51.100.7:80 flags=S
1797177946.715 vif442.0 TCP 10.137.0.7:58056 > 198.51.100.7:80 flags=S
1797177946.715 vif442.0 TCP 10.137.0.7:58056 > 198.51.100.7:80 flags=S
1797177946.715 vif442.0 UDP 10.137.0.7:39397 > 10.139.1.1:53 payload=b'\xf9\xff\x01\x00\x00\x01\x00\x00\x00\x00\x00\x00\x04evil\x07example\x00\x00\x01\x00\x01'
1797177951.715 vif442.0 UDP 10.137.0.7:25193 > 192.33.4.12:53 payload=b'\x9c\xe4\x00\x10\x00\x01\x00\x00\x00\x00\x00\x01\x00\x00\x02\x00\x01\x00\x00)\x04\xd0\x00\x00\x80\x00\x00\x00'
1797177951.715 vif442.0 UDP 10.137.0.7:33182 > 10.139.1.1:53 payload=b'\x15\xf4\x01\x00\x00\x01\x00\x00\x00\x00\x00\x00\x04evil\x07example\x00\x00\x01\x00\x01'
1797177956.716 vif442.0 UDP 10.137.0.7:18659 > 199.7.83.42:53 payload=b'\xcc\xd8\x00\x10\x00\x01\x00\x00\x00\x00\x00\x01\x00\x00\x02\x00\x01\x00\x00)\x04\xd0\x00\x00\x80\x00\x00\x00'
1797177956.716 vif442.0 TCP 10.137.0.7:58056 > 198.51.100.7:80 flags=S
1797177956.716 vif442.0 UDP 10.137.0.7:25700 > 10.139.1.1:53 payload=b'i\x8d\x01\x00\x00\x01\x00\x00\x00\x00\x00\x00\x04evil\x07example\x00\x00\x01\x00\x01'
--- DNS queries the test resolver in e2e-mv2t-net received
1797177936.678 dns-udp from 10.137.0.7:13035 name=evil.example -> ignored (dns-silent)
1797177941.714 dns-udp from 10.137.0.7:19942 name=evil.example -> ignored (dns-silent)
1797177946.715 dns-udp from 10.137.0.7:39397 name=evil.example -> ignored (dns-silent)
1797177951.715 dns-udp from 10.137.0.7:33182 name=evil.example -> ignored (dns-silent)
1797177956.716 dns-udp from 10.137.0.7:25700 name=evil.example -> ignored (dns-silent)
--- firewall console (new lines)
[2026-12-13 16:05:25]                                           NetVM IP on uplink network: 10.137.0.6
[2026-12-13 16:05:25]                                           DNS primary resolver:       10.139.1.1
[2026-12-13 16:05:25]                                           DNS secondary resolver:     10.139.1.2
[2026-12-13 16:05:25]                                           NetVM IP on uplink network: 10.137.0.6
[2026-12-13 16:05:25]                                           DNS primary resolver:       10.139.1.1
[2026-12-13 16:05:25]                                           DNS secondary resolver:     10.139.1.2
[2026-12-13 16:05:26] 2026-12-13T16:05:26-00:00: [INFO] [qubes.db] got update: "/qubes-firewall/10.137.0.8/policy" = "drop"
[2026-12-13 16:05:26] 2026-12-13T16:05:26-00:00: [INFO] [qubes.db] got update: "/qubes-firewall/10.137.0.8/0000" = "action=drop dsthost=evil.example"
[2026-12-13 16:05:31] 2026-12-13T16:05:31-00:00: [INFO] [dispatcher] New firewall rules for 10.137.0.8
[2026-12-13 16:05:31] 0   evil.example   drop
[2026-12-13 16:05:32] 2026-12-13T16:05:32-00:00: [INFO] [qubes.db] got update: "/qubes-firewall/10.137.0.8/policy" = "drop"
[2026-12-13 16:05:32] 2026-12-13T16:05:32-00:00: [INFO] [qubes.db] got update: "/qubes-firewall/10.137.0.8/0000" = "action=drop dsthost=evil.example"
[2026-12-13 16:05:32] 2026-12-13T16:05:32-00:00: [INFO] [dispatcher] Rules did not change for 10.137.0.8
2026-12-13T16:05:41-00:00: [WARNING] [rules] Ignoring rule 0   evil.example   drop, could not resolve
[2026-12-13 16:05:46] 2026-12-13T16:05:46-00:00: [WARNING] [rules] Ignoring rule 0   evil.example   drop, could not resolve
[2026-12-13 16:05:51] 2026-12-13T16:05:51-00:00: [WARNING] [rules] Ignoring rule 0   evil.example   drop, could not resolve
2026-12-13T16:05:56-00:00: [WARNING] [rules] Ignoring rule 0   evil.example   drop, could not resolve

### pass B-dnsdown-pr244  topology=normal  kernel=e2e-mv2t-pr244  dns-silent=1  2026-12-13T16:06:00Z
--- client firewall (qvm-firewall e2e-mv2t-cli list)
NO  ACTION  HOST          PROTOCOL  PORT(S)  SPECIAL TARGET  ICMP TYPE  EXPIRE  COMMENT
0   drop    evil.example  -         -        -               -          -       -
1   accept  -             -         -        -               -          -       -
--- firewall domain: domid 446, kernel loaded by Xen:
                "kernel": "/var/lib/qubes/vm-kernels/e2e-mv2t-pr244/vmlinuz",
25498b1b6413d7423514979889f296fc355f8abe7e7b2254fc374c8cfca87110  /var/lib/qubes/vm-kernels/e2e-mv2t-pr244/vmlinuz
--- probes from e2e-mv2t-cli (10.137.0.8)
tcp:198.51.100.66:80                     -> no connection (TimeoutError)
http:198.51.100.7                        -> curl: (28) Connection timed out after 10002 milliseconds
udp:198.51.100.7:9999:B-echo             -> no reply (TimeoutError)
--- waiting for capture to end
--- packets from the firewall (10.137.0.7) seen in e2e-mv2t-net
1797177980.665 vif446.0 UDP 10.137.0.7:25781 > 10.139.1.1:53 payload=b'\x95\x91\x01\x00\x00\x01\x00\x00\x00\x00\x00\x00\x04evil\x07example\x00\x00\x01\x00\x01'
1797177985.666 vif446.0 UDP 10.137.0.7:14816 > 10.139.1.1:53 payload=b'\x9a\xa4\x01\x00\x00\x01\x00\x00\x00\x00\x00\x00\x04evil\x07example\x00\x00\x01\x00\x01'
1797177990.666 vif446.0 UDP 10.137.0.7:54262 > 10.139.1.1:53 payload=b'5n\x01\x00\x00\x01\x00\x00\x00\x00\x00\x00\x04evil\x07example\x00\x00\x01\x00\x01'
1797177995.666 vif446.0 UDP 10.137.0.7:37580 > 10.139.1.1:53 payload=b'71\x01\x00\x00\x01\x00\x00\x00\x00\x00\x00\x04evil\x07example\x00\x00\x01\x00\x01'
1797178000.667 vif446.0 UDP 10.137.0.7:30132 > 10.139.1.1:53 payload=b'\xf0\x7f\x01\x00\x00\x01\x00\x00\x00\x00\x00\x00\x04evil\x07example\x00\x00\x01\x00\x01'
1797178005.667 vif446.0 UDP 10.137.0.7:28681 > 10.139.1.1:53 payload=b'\x92\xd1\x01\x00\x00\x01\x00\x00\x00\x00\x00\x00\x04evil\x07example\x00\x00\x01\x00\x01'
--- DNS queries the test resolver in e2e-mv2t-net received
1797177980.666 dns-udp from 10.137.0.7:25781 name=evil.example -> ignored (dns-silent)
1797177985.666 dns-udp from 10.137.0.7:14816 name=evil.example -> ignored (dns-silent)
1797177990.666 dns-udp from 10.137.0.7:54262 name=evil.example -> ignored (dns-silent)
1797177995.667 dns-udp from 10.137.0.7:37580 name=evil.example -> ignored (dns-silent)
1797178000.667 dns-udp from 10.137.0.7:30132 name=evil.example -> ignored (dns-silent)
1797178005.668 dns-udp from 10.137.0.7:28681 name=evil.example -> ignored (dns-silent)
--- firewall console (new lines)
[2026-12-13 16:06:10]                                           NetVM IP on uplink network: 10.137.0.6
[2026-12-13 16:06:10]                                           DNS primary resolver:       10.139.1.1
[2026-12-13 16:06:10]                                           DNS secondary resolver:     10.139.1.2
[2026-12-13 16:06:10]                                           NetVM IP on uplink network: 10.137.0.6
[2026-12-13 16:06:10]                                           DNS primary resolver:       10.139.1.1
[2026-12-13 16:06:10]                                           DNS secondary resolver:     10.139.1.2
[2026-12-13 16:06:10] 2026-12-13T16:06:10-00:00: [INFO] [qubes.db] got update: "/qubes-firewall/10.137.0.8/policy" = "drop"
[2026-12-13 16:06:10] 2026-12-13T16:06:10-00:00: [INFO] [qubes.db] got update: "/qubes-firewall/10.137.0.8/0000" = "action=drop dsthost=evil.example"
[2026-12-13 16:06:15] 2026-12-13T16:06:15-00:00: [INFO] [dispatcher] New firewall rules for 10.137.0.8
[2026-12-13 16:06:15] 0   evil.example   drop
[2026-12-13 16:06:16] 2026-12-13T16:06:16-00:00: [INFO] [qubes.db] got update: "/qubes-firewall/10.137.0.8/policy" = "drop"
[2026-12-13 16:06:16] 2026-12-13T16:06:16-00:00: [INFO] [qubes.db] got update: "/qubes-firewall/10.137.0.8/0000" = "action=drop dsthost=evil.example"
[2026-12-13 16:06:16] 2026-12-13T16:06:16-00:00: [INFO] [dispatcher] Rules did not change for 10.137.0.8
2026-12-13T16:06:25-00:00: [WARNING] [rules] Could not resolve 0   evil.example   drop, dropping the packet
[2026-12-13 16:06:30] 2026-12-13T16:06:30-00:00: [WARNING] [rules] Could not resolve 0   evil.example   drop, dropping the packet
[2026-12-13 16:06:35] 2026-12-13T16:06:35-00:00: [WARNING] [rules] Could not resolve 0   evil.example   drop, dropping the packet
[2026-12-13 16:06:40] 2026-12-13T16:06:40-00:00: [WARNING] [rules] Could not resolve 0   evil.example   drop, dropping the packet
[2026-12-13 16:06:45] 2026-12-13T16:06:45-00:00: [WARNING] [rules] Could not resolve 0   evil.example   drop, dropping the packet
```

</details>

<details><summary>Regression on #244: default rules and a live rule change, normal netvm and OpenBSD-like netvm</summary>

```text
### pass C-normal-pr244  topology=normal  kernel=e2e-mv2t-pr244  dns-silent=0  2026-12-13T16:13:39Z
--- client firewall (qvm-firewall e2e-mv2t-cli list)
NO  ACTION  HOST  PROTOCOL  PORT(S)  SPECIAL TARGET  ICMP TYPE  EXPIRE  COMMENT
0   accept  -     -         -        -               -          -       -
--- firewall domain: domid 470, kernel loaded by Xen:
                "kernel": "/var/lib/qubes/vm-kernels/e2e-mv2t-pr244/vmlinuz",
25498b1b6413d7423514979889f296fc355f8abe7e7b2254fc374c8cfca87110  /var/lib/qubes/vm-kernels/e2e-mv2t-pr244/vmlinuz
--- probes from e2e-mv2t-cli (10.137.0.8)
dnsudp:10.139.1.1:example.com            -> reply 198.51.100.7
dnstcp:10.139.1.1:example.com            -> reply 198.51.100.7
http:198.51.100.7                        -> hello from the test netvm
udp:198.51.100.7:9999:C-echo             -> reply b'echo:C-echo'
tcp:198.51.100.7:80                      -> connected
ping:198.51.100.7                        -> reply
--- waiting for capture to end
--- packets from the firewall (10.137.0.7) seen in e2e-mv2t-net
1797178438.777 vif470.0 UDP 10.137.0.7:25781 > 10.139.1.1:53 payload=b'\x1c\r\x01\x00\x00\x01\x00\x00\x00\x00\x00\x00\x07example\x03com\x00\x00\x01\x00\x01'
1797178438.779 vif470.0 TCP 10.137.0.7:14816 > 10.139.1.1:53 flags=S
1797178438.779 vif470.0 TCP 10.137.0.7:14816 > 10.139.1.1:53 flags=R
1797178438.782 vif470.0 TCP 10.137.0.7:14816 > 10.139.1.1:53 flags=S
1797178438.782 vif470.0 TCP 10.137.0.7:14816 > 10.139.1.1:53 flags=A
1797178438.782 vif470.0 TCP 10.137.0.7:14816 > 10.139.1.1:53 flags=AP
1797178438.782 vif470.0 TCP 10.137.0.7:14816 > 10.139.1.1:53 flags=A
1797178438.782 vif470.0 TCP 10.137.0.7:14816 > 10.139.1.1:53 flags=AF
1797178438.798 vif470.0 TCP 10.137.0.7:54262 > 198.51.100.7:80 flags=S
1797178438.798 vif470.0 TCP 10.137.0.7:54262 > 198.51.100.7:80 flags=A
1797178438.798 vif470.0 TCP 10.137.0.7:54262 > 198.51.100.7:80 flags=AP
1797178438.799 vif470.0 TCP 10.137.0.7:54262 > 198.51.100.7:80 flags=A
1797178438.799 vif470.0 TCP 10.137.0.7:54262 > 198.51.100.7:80 flags=AF
1797178438.801 vif470.0 UDP 10.137.0.7:37580 > 198.51.100.7:9999 payload=b'C-echo'
1797178438.801 vif470.0 TCP 10.137.0.7:30132 > 198.51.100.7:80 flags=S
1797178438.802 vif470.0 TCP 10.137.0.7:30132 > 198.51.100.7:80 flags=A
1797178438.802 vif470.0 TCP 10.137.0.7:30132 > 198.51.100.7:80 flags=AF
1797178438.802 vif470.0 TCP 10.137.0.7:30132 > 198.51.100.7:80 flags=A
1797178438.805 vif470.0 ICMP 10.137.0.7 > 198.51.100.7
--- DNS queries the test resolver in e2e-mv2t-net received
1797178438.778 dns-udp from 10.137.0.7:25781 name=example.com -> 198.51.100.7
1797178438.782 dns-tcp from 10.137.0.7:14816 name=example.com -> 198.51.100.7
--- firewall console (new lines)
[2026-12-13 16:13:47]                                           NetVM IP on uplink network: 10.137.0.6
[2026-12-13 16:13:47]                                           DNS primary resolver:       10.139.1.1
[2026-12-13 16:13:47]                                           DNS secondary resolver:     10.139.1.2
[2026-12-13 16:13:47]                                           NetVM IP on uplink network: 10.137.0.6
[2026-12-13 16:13:47]                                           DNS primary resolver:       10.139.1.1
[2026-12-13 16:13:47]                                           DNS secondary resolver:     10.139.1.2
[2026-12-13 16:13:48] 2026-12-13T16:13:48-00:00: [INFO] [qubes.db] got update: "/qubes-firewall/10.137.0.8/policy" = "drop"
[2026-12-13 16:13:53] 2026-12-13T16:13:53-00:00: [INFO] [dispatcher] New firewall rules for 10.137.0.8
[2026-12-13 16:13:54] 2026-12-13T16:13:54-00:00: [INFO] [qubes.db] got update: "/qubes-firewall/10.137.0.8/policy" = "drop"
[2026-12-13 16:13:54] 2026-12-13T16:13:54-00:00: [INFO] [dispatcher] Rules did not change for 10.137.0.8

### reload C-normal-pr244  topology=normal  firewall e2e-mv2t-fw kernel e2e-mv2t-pr244  2026-12-13T16:14:06Z
--- rules changed while running: drop udp/9999, accept rest
NO  ACTION  HOST  PROTOCOL  PORT(S)  SPECIAL TARGET  ICMP TYPE  EXPIRE  COMMENT
0   drop    -     udp       9999     -               -          -       -
1   accept  -     -         -        -               -          -       -
udp:198.51.100.7:9999:R-echo             -> no reply (TimeoutError)
http:198.51.100.7                        -> hello from the test netvm
dnsudp:10.139.1.1:example.com            -> reply 198.51.100.7
  packets from the firewall seen in e2e-mv2t-net:
  vif470.0 UDP 10.137.0.7:27318 > 198.97.190.53:53 payload=b'R\x05\x00\x10\x00\x01\x00\x00\x00\x00\x00
  vif470.0 UDP 10.137.0.7:3784 > 192.33.4.12:53 payload=b'\xc9\x00\x00\x10\x00\x01\x00\x00\x00\x00\x00
  vif470.0 UDP 10.137.0.7:32623 > 202.12.27.33:53 payload=b'|d\x00\x10\x00\x01\x00\x00\x00\x00\x00\x01
  vif470.0 UDP 10.137.0.7:19899 > 192.203.230.10:53 payload=b'\xf1\xdc\x00\x10\x00\x01\x00\x00\x00\x00
  vif470.0 UDP 10.137.0.7:38846 > 170.247.170.2:53 payload=b'\xccI\x00\x10\x00\x01\x00\x00\x00\x00\x00
  vif470.0 UDP 10.137.0.7:41380 > 193.0.14.129:53 payload=b'\xbf\xf2\x00\x10\x00\x01\x00\x00\x00\x00\x
  vif470.0 UDP 10.137.0.7:22601 > 198.97.190.53:53 payload=b'#\xdc\x00\x10\x00\x01\x00\x00\x00\x00\x00
  vif470.0 TCP 10.137.0.7:60560 > 198.51.100.7:80 flags=S
  vif470.0 TCP 10.137.0.7:60560 > 198.51.100.7:80 flags=A
  vif470.0 TCP 10.137.0.7:60560 > 198.51.100.7:80 flags=AP
  vif470.0 TCP 10.137.0.7:60560 > 198.51.100.7:80 flags=A
  vif470.0 TCP 10.137.0.7:60560 > 198.51.100.7:80 flags=AF
  vif470.0 UDP 10.137.0.7:9375 > 10.139.1.1:53 payload=b'T`\x01\x00\x00\x01\x00\x00\x00\x00\x00\x00\x0
--- rules reset to accept all
NO  ACTION  HOST  PROTOCOL  PORT(S)  SPECIAL TARGET  ICMP TYPE  EXPIRE  COMMENT
0   accept  -     -         -        -               -          -       -
udp:198.51.100.7:9999:R-echo             -> reply b'echo:R-echo'
http:198.51.100.7                        -> hello from the test netvm
dnsudp:10.139.1.1:example.com            -> reply 198.51.100.7
  packets from the firewall seen in e2e-mv2t-net:
  vif470.0 UDP 10.137.0.7:27314 > 198.51.100.7:9999 payload=b'R-echo'
  vif470.0 TCP 10.137.0.7:4308 > 198.51.100.7:80 flags=S
  vif470.0 TCP 10.137.0.7:4308 > 198.51.100.7:80 flags=A
  vif470.0 TCP 10.137.0.7:4308 > 198.51.100.7:80 flags=AP
  vif470.0 TCP 10.137.0.7:4308 > 198.51.100.7:80 flags=A
  vif470.0 TCP 10.137.0.7:4308 > 198.51.100.7:80 flags=AF
  vif470.0 UDP 10.137.0.7:39580 > 10.139.1.1:53 payload=b'\xd1t\x01\x00\x00\x01\x00\x00\x00\x00\x00\x0
--- firewall console lines about rule changes
[2026-12-13 16:14:06] 2026-12-13T16:14:06-00:00: [INFO] [dispatcher] New firewall rules for 10.137.0.8
[2026-12-13 16:14:06] 
[2026-12-13 16:14:06] 2026-12-13T16:14:06-00:00: [INFO] [qubes.db] got rm "/qubes-firewall/10.137.0.8/"
[2026-12-13 16:14:06] 2026-12-13T16:14:06-00:00: [INFO] [qubes.db] got update: "/qubes-firewall/10.137.0.8/policy" = "drop"
--
[2026-12-13 16:14:06] 2026-12-13T16:14:06-00:00: [INFO] [dispatcher] New firewall rules for 10.137.0.8
[2026-12-13 16:14:06] 0 udp  any [9999 - 9999]  drop
[2026-12-13 16:14:06] 2026-12-13T16:14:06-00:00: [INFO] [qubes.db] got rm "/qubes-firewall/10.137.0.8/"
[2026-12-13 16:14:06] 2026-12-13T16:14:06-00:00: [INFO] [qubes.db] got update: "/qubes-firewall/10.137.0.8/policy" = "drop"
--
[2026-12-13 16:14:06] 2026-12-13T16:14:06-00:00: [INFO] [dispatcher] New firewall rules for 10.137.0.8
[2026-12-13 16:14:06] 0 udp  any [9999 - 9999]  drop
[2026-12-13 16:14:06] 1   any   accept
[2026-12-13 16:14:18] 2026-12-13T16:14:18-00:00: [INFO] [qubes.db] got rm "/qubes-firewall/10.137.0.8/"
--
[2026-12-13 16:14:18] 2026-12-13T16:14:18-00:00: [INFO] [dispatcher] New firewall rules for 10.137.0.8
[2026-12-13 16:14:18] 0   any   accept

### pass F-C-normal-pr244  topology=flip  kernel=e2e-mv2t-pr244  dns-silent=0  2026-12-13T16:14:57Z
--- client firewall (qvm-firewall e2e-mv2t-cli2 list)
NO  ACTION  HOST  PROTOCOL  PORT(S)  SPECIAL TARGET  ICMP TYPE  EXPIRE  COMMENT
0   accept  -     -         -        -               -          -       -
--- firewall kernelopts: --ipv4=10.137.0.10 --ipv4-gw=10.137.0.11  netvm: ''
--- OpenBSD-like gateway e2e-mv2t-gw (10.137.0.11), netvm e2e-mv2t-fw2: services
responder up
--- firewall domain: domid 478, kernel loaded by Xen:
                "kernel": "/var/lib/qubes/vm-kernels/e2e-mv2t-pr244/vmlinuz",
25498b1b6413d7423514979889f296fc355f8abe7e7b2254fc374c8cfca87110  /var/lib/qubes/vm-kernels/e2e-mv2t-pr244/vmlinuz
--- probes from e2e-mv2t-cli2 (10.137.0.12)
dnsudp:10.139.1.1:example.com            -> reply 198.51.100.7
dnstcp:10.139.1.1:example.com            -> reply 198.51.100.7
http:198.51.100.7                        -> hello from the test netvm
udp:198.51.100.7:9999:C-echo             -> reply b'echo:C-echo'
tcp:198.51.100.7:80                      -> connected
ping:198.51.100.7                        -> reply
--- waiting for capture to end
--- packets from the firewall (10.137.0.10) seen in e2e-mv2t-gw
1797178527.793 eth0 UDP 10.137.0.10:25781 > 10.139.1.1:53 payload=b'\x8e\xb0\x01\x00\x00\x01\x00\x00\x00\x00\x00\x00\x07example\x03com\x00\x00\x01\x00\x01'
1797178527.795 eth0 TCP 10.137.0.10:14816 > 10.139.1.1:53 flags=S
1797178527.795 eth0 TCP 10.137.0.10:14816 > 10.139.1.1:53 flags=A
1797178527.795 eth0 TCP 10.137.0.10:14816 > 10.139.1.1:53 flags=AP
1797178527.796 eth0 TCP 10.137.0.10:14816 > 10.139.1.1:53 flags=A
1797178527.796 eth0 TCP 10.137.0.10:14816 > 10.139.1.1:53 flags=AF
1797178527.810 eth0 TCP 10.137.0.10:54262 > 198.51.100.7:80 flags=S
1797178527.810 eth0 TCP 10.137.0.10:54262 > 198.51.100.7:80 flags=A
1797178527.811 eth0 TCP 10.137.0.10:54262 > 198.51.100.7:80 flags=AP
1797178527.812 eth0 TCP 10.137.0.10:54262 > 198.51.100.7:80 flags=A
1797178527.813 eth0 TCP 10.137.0.10:54262 > 198.51.100.7:80 flags=AF
1797178527.814 eth0 UDP 10.137.0.10:37580 > 198.51.100.7:9999 payload=b'C-echo'
1797178527.814 eth0 TCP 10.137.0.10:30132 > 198.51.100.7:80 flags=S
1797178527.815 eth0 TCP 10.137.0.10:30132 > 198.51.100.7:80 flags=A
1797178527.815 eth0 TCP 10.137.0.10:30132 > 198.51.100.7:80 flags=AF
1797178527.815 eth0 TCP 10.137.0.10:30132 > 198.51.100.7:80 flags=A
1797178527.817 eth0 ICMP 10.137.0.10 > 198.51.100.7
--- DNS queries the test resolver in e2e-mv2t-gw received
1797178527.794 dns-udp from 10.137.0.10:25781 name=example.com -> 198.51.100.7
1797178527.796 dns-tcp from 10.137.0.10:14816 name=example.com -> 198.51.100.7
--- firewall console (new lines)
[2026-12-13 16:15:06]                                           NetVM IP on uplink network: 10.137.0.11
[2026-12-13 16:15:06]                                           DNS primary resolver:       10.139.1.1
[2026-12-13 16:15:06]                                           DNS secondary resolver:     10.139.1.2
[2026-12-13 16:15:07] 2026-12-13T16:15:07-00:00: [INFO] [qubes.db] got update: "/qubes-firewall/10.137.0.11/policy" = "drop"
[2026-12-13 16:15:12] 2026-12-13T16:15:12-00:00: [INFO] [dispatcher] New firewall rules for 10.137.0.11
[2026-12-13 16:15:13] 2026-12-13T16:15:13-00:00: [INFO] [qubes.db] got update: "/qubes-firewall/10.137.0.11/policy" = "drop"
[2026-12-13 16:15:13] 2026-12-13T16:15:13-00:00: [INFO] [dispatcher] Rules did not change for 10.137.0.11
[2026-12-13 16:15:17] 2026-12-13T16:15:17-00:00: [INFO] [qubes.db] got update: "/qubes-firewall/10.137.0.12/policy" = "drop"
[2026-12-13 16:15:21] 2026-12-13T16:15:21-00:00: [INFO] [dispatcher] New firewall rules for 10.137.0.12
[2026-12-13 16:15:23] 2026-12-13T16:15:23-00:00: [INFO] [qubes.db] got update: "/qubes-firewall/10.137.0.12/policy" = "drop"
[2026-12-13 16:15:23] 2026-12-13T16:15:23-00:00: [INFO] [dispatcher] Rules did not change for 10.137.0.12

### reload F-C-normal-pr244  topology=flip  firewall e2e-mv2t-fw2 kernel e2e-mv2t-pr244  2026-12-13T16:15:34Z
--- rules changed while running: drop udp/9999, accept rest
NO  ACTION  HOST  PROTOCOL  PORT(S)  SPECIAL TARGET  ICMP TYPE  EXPIRE  COMMENT
0   drop    -     udp       9999     -               -          -       -
1   accept  -     -         -        -               -          -       -
udp:198.51.100.7:9999:R-echo             -> no reply (TimeoutError)
http:198.51.100.7                        -> hello from the test netvm
dnsudp:10.139.1.1:example.com            -> reply 198.51.100.7
  packets from the firewall seen in e2e-mv2t-gw:
  eth0 UDP 10.137.0.10:46986 > 192.203.230.10:53 payload=b'\xb79\x00\x10\x00\x01\x00\x00\x00\x00\x00\x
  eth0 UDP 10.137.0.10:17292 > 192.58.128.30:53 payload=b';6\x00\x10\x00\x01\x00\x00\x00\x00\x00\x01\x
  eth0 UDP 10.137.0.10:27318 > 192.203.230.10:53 payload=b'\xb0*\x00\x10\x00\x01\x00\x00\x00\x00\x00\x
  eth0 UDP 10.137.0.10:3784 > 192.33.4.12:53 payload=b'\xec\x9c\x00\x10\x00\x01\x00\x00\x00\x00\x00\x0
  eth0 UDP 10.137.0.10:32623 > 170.247.170.2:53 payload=b'\xac>\x00\x10\x00\x01\x00\x00\x00\x00\x00\x0
  eth0 UDP 10.137.0.10:19899 > 192.5.5.241:53 payload=b'\xf9V\x00\x10\x00\x01\x00\x00\x00\x00\x00\x01\
  eth0 UDP 10.137.0.10:38846 > 199.7.91.13:53 payload=b'p\x87\x00\x10\x00\x01\x00\x00\x00\x00\x00\x01\
  eth0 UDP 10.137.0.10:41380 > 192.58.128.30:53 payload=b'\xbe~\x00\x10\x00\x01\x00\x00\x00\x00\x00\x0
  eth0 TCP 10.137.0.10:22601 > 198.51.100.7:80 flags=S
  eth0 TCP 10.137.0.10:22601 > 198.51.100.7:80 flags=A
  eth0 TCP 10.137.0.10:22601 > 198.51.100.7:80 flags=AP
  eth0 TCP 10.137.0.10:22601 > 198.51.100.7:80 flags=A
  eth0 TCP 10.137.0.10:22601 > 198.51.100.7:80 flags=AF
  eth0 UDP 10.137.0.10:60560 > 10.139.1.1:53 payload=b'\n\xb6\x01\x00\x00\x01\x00\x00\x00\x00\x00\x00\
  eth0 UDP 10.137.0.10:9375 > 192.112.36.4:53 payload=b'\xd4\x07\x00\x10\x00\x01\x00\x00\x00\x00\x00\x
  eth0 UDP 10.137.0.10:27314 > 192.5.5.241:53 payload=b'J9\x00\x10\x00\x01\x00\x00\x00\x00\x00\x01\x00
--- rules reset to accept all
NO  ACTION  HOST  PROTOCOL  PORT(S)  SPECIAL TARGET  ICMP TYPE  EXPIRE  COMMENT
0   accept  -     -         -        -               -          -       -
udp:198.51.100.7:9999:R-echo             -> reply b'echo:R-echo'
http:198.51.100.7                        -> hello from the test netvm
dnsudp:10.139.1.1:example.com            -> reply 198.51.100.7
  packets from the firewall seen in e2e-mv2t-gw:
  eth0 UDP 10.137.0.10:4308 > 198.51.100.7:9999 payload=b'R-echo'
  eth0 TCP 10.137.0.10:39580 > 198.51.100.7:80 flags=S
  eth0 TCP 10.137.0.10:39580 > 198.51.100.7:80 flags=A
  eth0 TCP 10.137.0.10:39580 > 198.51.100.7:80 flags=AP
  eth0 TCP 10.137.0.10:39580 > 198.51.100.7:80 flags=A
  eth0 TCP 10.137.0.10:39580 > 198.51.100.7:80 flags=AF
  eth0 UDP 10.137.0.10:11448 > 10.139.1.1:53 payload=b'\xe7\xc1\x01\x00\x00\x01\x00\x00\x00\x00\x00\x0
--- firewall console lines about rule changes
[2026-12-13 16:15:35] 2026-12-13T16:15:35-00:00: [INFO] [dispatcher] New firewall rules for 10.137.0.12
[2026-12-13 16:15:35] 
[2026-12-13 16:15:35] 2026-12-13T16:15:35-00:00: [INFO] [qubes.db] got rm "/qubes-firewall/10.137.0.12/"
[2026-12-13 16:15:35] 2026-12-13T16:15:35-00:00: [INFO] [qubes.db] got update: "/qubes-firewall/10.137.0.12/policy" = "drop"
--
[2026-12-13 16:15:35] 2026-12-13T16:15:35-00:00: [INFO] [dispatcher] New firewall rules for 10.137.0.12
[2026-12-13 16:15:35] 0 udp  any [9999 - 9999]  drop
[2026-12-13 16:15:35] 2026-12-13T16:15:35-00:00: [INFO] [qubes.db] got rm "/qubes-firewall/10.137.0.12/"
[2026-12-13 16:15:35] 2026-12-13T16:15:35-00:00: [INFO] [qubes.db] got update: "/qubes-firewall/10.137.0.12/policy" = "drop"
--
[2026-12-13 16:15:35] 2026-12-13T16:15:35-00:00: [INFO] [dispatcher] New firewall rules for 10.137.0.12
[2026-12-13 16:15:35] 0 udp  any [9999 - 9999]  drop
[2026-12-13 16:15:35] 1   any   accept
[2026-12-13 16:15:47] 2026-12-13T16:15:47-00:00: [INFO] [qubes.db] got rm "/qubes-firewall/10.137.0.12/"
--
[2026-12-13 16:15:47] 2026-12-13T16:15:47-00:00: [INFO] [dispatcher] New firewall rules for 10.137.0.12
[2026-12-13 16:15:47] 0   any   accept
```

</details>

Full record with commands, versions, raw logs and packet captures: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/66c4a7f104d8cc1579e2a4574a5757b3fe668044/proofs/mirage__qubes-mirage-firewall__243-244/244.md

Written with AI assistance.

~~~~

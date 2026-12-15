# L4 (NetVM / firewall / VPN / USB): end-to-end proofs, 12 Dec 2026

Every PR head was re-read live at the end (all heads unchanged since the morning, no new maintainer comments
or reviews). Agent PRs were built as `qubes-core-agent` 4.3.48 RPMs (Fedora 44 container) and installed with
`dnf upgrade` in throwaway template clones; dom0 PRs as `qubes-core-dom0` 4.3.53 / `qubes-usb-proxy-dom0`
RPMs installed with `rpm -Uvh` under `/root/e2e/LOCK`, stock signed packages restored and logged in the
host's swap log. PRs target `main` (4.4); the 4.3.2 systems can't run `main`, so each PR commit was
cherry-picked onto the installed 4.3 release. For every agent PR except #703 and #709 (and for all dom0
runtime files) the files under test are byte-identical to the PR head; `backport-equivalence.txt` in each
proof shows the per-file comparison and `git range-diff`.

| PR | Head | Status | Proof | Result |
|---|---|---|---|---|
| QubesOS/qubes-core-admin#999 | `cbb0d313` | FULL | [proof](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/ff0aa22d5a7c5e353633dd0a1e071cc5b27d59d7/proofs/QubesOS__qubes-core-admin__999/README.md) | live nested lab, release4.3 backport RPM; stock: expired accept rule still in NetVM QubesDB and ping passes after qubesd restart; PR: removed. Disposable-clone timer path not shown live (unit tests). |
| QubesOS/qubes-core-admin#1000 | `50ef69c4` | FULL | [proof](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/f6515d33d66fd6cc8967e0c3789ef486ec9d4463/proofs/QubesOS__qubes-core-admin__1000/README.md) | live nested lab + bare-metal backup/restore; stock: disposables lose firewall after qubesd restart, traffic out; PR: firewall.xml saved, drop kept. |
| QubesOS/qubes-core-admin#1011 | `a64b06fa` | FULL | [proof](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/3b7df6851104cfac038f3d70ed2baee8dc825422/proofs/QubesOS__qubes-core-admin__1011/README.md) | live nested lab; stock: clone with same IP starts and replaces original firewall with accept; PR: start refused, clone starts after original halts. |
| QubesOS/qubes-core-admin#1015 | `cf724bf8` | FULL | [proof](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/746360e143b384d4eac136cd1883124e0c865d82/proofs/QubesOS__qubes-core-admin__1015/README.md) | live nested lab; stock: stale preload (accept, old tags) handed out; PR: preload replaced. Side effect seen: discarding a still-starting preload logs a "Task exception was never retrieved" traceback in qubesd (flag for the maintainer-view reviewer). |
| QubesOS/qubes-core-admin#997 | `6a5c0d0a` | FULL | [proof](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/96ebb97936247408b6c9b046cd33b8de439a3790/proofs/QubesOS__qubes-core-admin__997/README.md) | bare metal; with a late wildcard allow, stock policy allows real qubes.ConnectUDP, PR refuses; explicit +53 rule still works. |
| QubesOS/qubes-core-agent-linux#703 | `47c7d183` | FULL | [proof](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/eceb2105240e03d545037b34fd298424d7b021b6/proofs/QubesOS__qubes-core-agent-linux__703/README.md) | bare metal, Fedora 44 RPMs (Makefile adapted for 4.3): DNS 200/200, WireGuard handshake + 5/5 pings through qvm-connect-udp, refusal without rule, connect-tcp regression. Debian packages and real upstream DNS not tested. |
| QubesOS/qubes-core-agent-linux#704 | `4278ce10` | FULL | [proof](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/d47653634b869a7b2feed68804ae33acbd801bfe/proofs/QubesOS__qubes-core-agent-linux__704/README.md) | bare metal; stock: old TCP/18080 and ICMP flows survive tightening (3300 B, 33 pings); PR: 0. IPv6 zone / virtual-DNS parts unit tests only. |
| QubesOS/qubes-core-agent-linux#705 | `64d6fd7d` | FULL | [proof](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/2f62d357427cafe4b8283f1458affb3e3011b54a/proofs/QubesOS__qubes-core-agent-linux__705/README.md) | bare metal, emulated uplinks/bridge/NM shared on veth; stock forwards unsolicited 4/4, PR 0/4; regressions 4/4, hotspot group 3. Real Wi-Fi/Docker/VPN not used. |
| QubesOS/qubes-core-agent-linux#706 | `dc20f23b` | NEEDS_ATTENTION | [proof](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/0b76d743eef51cda9650b83d8362fd463b2e44bc/proofs/QubesOS__qubes-core-agent-linux__706/README.md) | bare metal KSM off; buffer selection and integrity correct, but end-to-end qvm-connect-tcp gain is only ~0-17% (median 10649 vs 10496 send, 11914 vs 10181 recv Mbit/s), not the 2.0-2.6x in the PR body. The body claim needs correcting (or the PR reconsidered: 3.9x grant pages for ~10%). |
| QubesOS/qubes-core-agent-linux#709 | `594b7e6f` | FULL | [proof](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/50e99ad3d62f9957575f96ec7b649424de2fda17/proofs/QubesOS__qubes-core-agent-linux__709/README.md) | bare metal; stock 1 reload per boot, PR 0; unit states identical; mounts/custom-persist same. Fedora only. |
| QubesOS/qubes-core-agent-linux#710 | `a70960a7` | FULL | [proof](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/93dc0d123fed1a986d58c7b78d8b26780d1f90ff/proofs/QubesOS__qubes-core-agent-linux__710/README.md) | nested lab, RPM; stock IPv6-off NetVM takes RA address + route; PR loads qbs-filter, link-local only; IPv6-on regression identical to stock. |
| QubesOS/qubes-core-agent-linux#711 | `672cdac4` | FULL | [proof](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/45bb8ffe83c50a19f3171df1a3eb1cefc30ea542/proofs/QubesOS__qubes-core-agent-linux__711/README.md) | bare metal; UDP and TCP/53: stock keeps old resolver (21/20 queries, 24/24 TCP msgs); PR moves/stops flows and resets TCP. |
| QubesOS/qubes-app-linux-usb-proxy#65 | `a6c13960` | FULL | [proof](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/7dca3f82a69859c73bf7ed7678829d788f2cfe9f/proofs/QubesOS__qubes-app-linux-usb-proxy__65-rerun-l4/README.md) | bare metal, dummy_hcd USB gadget; main 4591e95: device listed under frontend after qubesd restart, detach fails; PR: detaches. Second independent run: the PR body already links lane JQ5-B2B proof 3804572 (same method); no body change needed beyond what JQ5-B2B did. |
| ben-grande/qusal#148 | `5d329b7a` | SKIPPED | - | covered by lane I (E2E on perf2bm, proof 51103dc; body edited by CJ-148). |
| James333666999/qubes-core-wg#2 | `a4e4b884` | NEEDS_ATTENTION | - | not rerun on head a4e4b884: needs the Tiny Core gateway image built from the PR head and the bare-metal PVH gateway scenario of Traces 60/63 (WireGuard peer, conntrack switch, symlink tar); no slot left in this lane. Previous evidence (Traces 60/63) is for earlier images. |

## Environments
- Main nested lab (Qubes OS 4.3.2 in KVM on AWS, KSM on in the host; dom0 boot_id `7f0f933a`): #999, #1000,
  #1011, #1015, #710. Very slow and shared (qube boots of 10-20 min, vCPU saturation), so the rest moved to
- bare-metal `perf3bm` (Qubes OS 4.3.2, Xen 4.19.6, KSM off, dom0 boot_id `ef0697c8`): #703, #704, #705,
  #706, #709, #711, #997, #65 and the #1000 backup/restore regression.

## Things to know
- #706: the speed-up claim in the body is not reproduced end to end (see table). Needs a decision by the
  orchestrator/maintainer-view reviewer: correct the body to the measured numbers or drop the PR.
- #1015: discarding a preload that is still starting logs `Task exception was never retrieved` with a
  `QubesVMError` traceback in qubesd (journal excerpt in the proof). Functionally correct; worth a look by the
  maintainer-view reviewer before it is presented as clean.
- #65: another lane (JQ5-B2B) had already proven and edited #65 at 15:26 UTC. The L4 publish (`a695540`)
  replaced that lane's proof folder in the tracker HEAD; fixed in `7dca3f8` (their folder restored byte for
  byte, the L4 run moved to `proofs/QubesOS__qubes-app-linux-usb-proxy__65-rerun-l4`). Their permalink in the
  PR body was never broken.
- Alias incident: until about 12:35 UTC `e2e1-dom0` pointed at the main lab's connection. An L4 pipeline
  started at 12:26 UTC through that alias ran in lane L8's `qubes-l8-reboot` dom0 (L8 stopped and removed it).
  No result from that run or from the 09:17-10:45 lab2 runs (lab2 was reset by INFRA) is used; every proof
  names the boot_id of the dom0 it ran on.
- Cleanup: all `e2e-l4-*` qubes and templates removed on the main lab, lab2 and perf3bm; stock
  `qubes-core-dom0` 4.3.53 and `qubes-usb-proxy-dom0` 4.3.6 installed on both swap hosts (`rpm -V` shows only
  the usual `/var/run/qubes` mtime). No temporary policy files left.
- PR bodies were not edited by this lane (lanes can't start the clarity judge). `planned-edits.md` lists, per
  PR, the Tested paragraph, the traces file and the stale sentences to replace.

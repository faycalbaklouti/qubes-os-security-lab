# Evidence excerpts checked on 15 Dec for round 6 (copied from the proof folder and the pinned sources)

Paths are relative to the proof folder `QubesOS__qubes-issues__11352__start-up-and-shutdown/` unless named.
dom0 lines carry dom0's clock; journal lines carry the firewall qube's clock (the qubes' clocks differ by up to
about 0.2 s, FACTS R1).

## Rows 8 and 9: start requests, start results, service failure

`runs/A5-fail-once-d0/events.log`:

    1797257953.783 14:19:13.785 A5-fail-once-d0 qvm-start firewall (background)
    1797257955.303 14:19:15.306 A5-fail-once-d0 domain of firewall exists (xl domid 248), state Paused
    1797257955.418 14:19:15.422 A5-fail-once-d0 qvm-start client (firewall qube state Transient)
    1797257960.523 14:19:20.527 A5-fail-once-d0 qvm-start firewall returned rc=0
    1797257963.045 14:19:23.048 A5-fail-once-d0 qvm-start client returned rc=0

`runs/A5-fail-once-d0/fw-end.txt` (journal):

    2026-12-14T14:19:20.228759+00:00 firewall systemd[1]: Starting qubes-firewall.service - Qubes firewall updater...
    2026-12-14T14:19:20.344790+00:00 firewall qubes-firewall[641]: ModuleNotFoundError: No module named 'qubesdb' (earlier-proof injected start failure)
    2026-12-14T14:19:20.357612+00:00 firewall systemd[1]: Failed to start qubes-firewall.service - Qubes firewall updater.
    2026-12-14T14:19:20.361406+00:00 firewall systemd[1]: Starting qubes-network.service - Qubes network forwarding setup...
    2026-12-14T14:19:20.426881+00:00 firewall systemd[1]: Finished qubes-network.service - Qubes network forwarding setup.
    2026-12-14T14:19:25.649090+00:00 firewall systemd[1]: Started qubes-firewall.service - Qubes firewall updater.

`runs/A5-fail-always-d0/events.log`:

    1797258004.779 14:20:04.782 A5-fail-always-d0 qvm-start firewall (background)
    1797258006.308 14:20:06.310 A5-fail-always-d0 domain of firewall exists (xl domid 254), state Transient
    1797258006.466 14:20:06.469 A5-fail-always-d0 qvm-start client (firewall qube state Transient)
    1797258011.814 14:20:11.818 A5-fail-always-d0 qvm-start firewall returned rc=0
    1797258014.365 14:20:14.370 A5-fail-always-d0 qvm-start client returned rc=0

The journal in `runs/A5-fail-always-d0/fw-end.txt` starts at 14:20:32 with the restart counter at 5; its four
"Failed to start qubes-firewall.service" lines are at 14:20:32.8, 14:20:38.2, 14:20:43.5 and 14:20:48.8. RECOUNT
section 7: NRestarts 7 at the end, no `qubes-firewall` table at the end, 1768 / 1768 / 353 blocked packets passed.

## Versions

`template-env.txt`: qubes-core-agent-4.3.48-1.fc44, qubes-core-agent-networking-4.3.48-1.fc44, nftables-1.1.6-2.fc44,
systemd-259.10-1.fc44.

`dom0-env.txt` (main runs): qubes-core-dom0-4.3.53-1.fc41, qubes-core-admin-client-4.3.36-1.fc41,
qubes-core-qrexec-dom0-4.3.15-1.fc41, xen-runtime-4.19.6-7.fc41, ksm_run=0.
`second-check/dom0-env.txt`: qubes-core-dom0-4.3.53-1.fc41, qubes-core-admin-client-4.3.36-1.fc41,
qubes-core-qrexec-dom0-4.3.15-1.fc41, xen-runtime-4.19.6-7.fc41, KSM run 0.

## Injector

`injector-once.txt` and `injector-always.txt`: sha256 1514b646d508055094b7179e12cee5567d9ce2d844437f46352d059b8e764597
for the file that ran. The earlier proof's `tools/sitecustomize.py` at tracker commit c890846c has the same sha256.
The copy in this folder (`tools/sitecustomize.py`, sha256 23ef4bd9...) differs from it only in an internal label in
the first comment line and the error message, and in the flag path (`/rw/config/fail-flag` here); the run logs show
the same plain label and path.

## Sniffer comparison of the earlier proof (tracker commit c890846c)

29 `pcap-check.txt` files in `proofs/QubesOS__qubes-core-agent-linux__forwarding-waits-for-firewall/`; all 29 end
"RECORDS AGREE" and say "only in the pcap: 0". Example (`runs/f2-stock-once/pcap-check.txt`): "upstream.pcap ...
749 packets (749 probe packets, 0 others) ...; arrivals.log 774 probe packets. In both records: 749; only in the
pcap: 0; only in the log: 25 (25 of them at or after the pcap's last round ...). RECORDS AGREE".

## dom0 code (qubes-core-admin 16d5a733, qubes/vm/qubesvm.py)

    1456:                         if not self.netvm.is_running():
    1457:                             await self.netvm.start(
    2526:         return bool(self.libvirt_domain.isActive())

## Counts page base

The page at tracker main 14dd354b (15 Dec) has the same sha256 as at 078ae753 (5ea22898...), so DIFF.txt applies.

## Thread (anonymous API, 15 Dec 11:05 UTC)

11 comments; the last is ryrona2's 7728618887 (created 08:30:05Z, edited 08:31:52Z, text as in context-thread.md);
open, not locked.

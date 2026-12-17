# Lane D4-qw: onion-grater HS_DESC fix (Whonix/onion-grater#16) on Qubes-Whonix

Status: done. Live run on Qubes-Whonix on bare metal (perf3bm, Qubes OS 4.3.2, KSM off), two full runs, same results
as the KVM run. Published in tracker commit d6b9a46 under `proofs/Whonix__onion-grater__16/qubes-whonix/`.
Nothing was posted to GitHub; the PR body addition is planned in `planned-addition.md`.

Host choice: perf3bm was up but has no sys-net. The main nested lab (`ssh dom0`) was tried first
(13:18-14:13 UTC): sys-firewall missed its qrexec timeout, qubesd was restarted by another lane mid-start,
qrexec calls took 1.5-2.5 min, and Tor stopped at 45% with TLS handshake failures, while plain TCP from
sys-firewall timed out intermittently. Logs: `mainlab-attempt/`. Moved to perf3bm with a lab-only Tor uplink:
`Socks5Proxy` in the gateway -> qrexec -> SOCKS5 service in dom0 (`/etc/qubes-rpc/e2e_d4qw.Socks`, policy
`29-e2e-d4qw.policy` naming only `e2e-d4qw-gw`). dom0 networking itself was not changed.

Versions: dom0 xen-hypervisor 4.19.6-7.fc41, qubes-core-dom0 4.3.53, qrexec-dom0 4.3.15, kernel 6.18.66-2;
templates whonix-gateway-18 4.3.0-202611100908 and whonix-workstation-18 4.3.0-202611111934 (newest in
templates-community; community-testing had nothing newer); gateway onion-grater 3:14.4-1, tor <version>-0+deb13u1,
qubes-whonix 1:25.7-1; workstations python3-stem 1.8.2-1.1. Tested files: before `b7219527...` (PR head 9a658c5),
after `cc7588b1...` (= tree of pushed aecec285).

| Case | Before (9a658c5) | After (fix) |
|---|---|---|
| 40_bisq: A sees B's onion / B's lookups | 16 UPLOAD + 16 UPLOADED / RECEIVED + 6 FAILED | 0 / 0 |
| 40_bisq: B's own events | all | all |
| 40_onionshare: A sees B's onion | 34 events | 0 |
| 40_onionshare: await_publication | 1.5 s | 1.4-1.5 s |
| B SOCKS visit of an onion A never asked for | A sees RECEIVED | nothing |
| Known limit (A HSFETCH X + NEWNYM, B visits X) | A sees RECEIVED X | A sees RECEIVED X |
| --complain | 39 | 39 |
| Browsing A and B | IsTor true, 200 | IsTor true, 200 |

Run 1 also showed one extra RECEIVED to A (40 vs 39) for an onion no test client looked up, with shipped and
PR-head code only (likely sdwdate onion time sources); 0 with the fix.

Cleanup: e2e-d4qw-* qubes, dom0 service, policy, both Whonix templates and the RPM downloads removed on perf3bm
(SWAP.log start/end lines at 14:21:45Z and 14:39:52Z); main-lab e2e-d4qw-* qubes removed. No dm device left suspended.

Files (AWS `/srv/qubes-lab/runs/completion-20261212/D4-qw/`): `planned-addition.md`, `results.json`, `perf3bm/`
(raw runs, versions, scripts), `publish/` (what was published), `mainlab-attempt/`.

# EXP-U27: does a qube's network path fail closed while the system changes state?

Lane EXP-U27, attempt 2 (13 Dec 2026, 15:13Z to 20:48Z), private nested lab `u27` on aws3. Nothing was posted. All steps ran on `anthropic/claude-opus-5-5` (reasoning max); no step was declined, so no fallback model ran. Evidence tier for every result: live nested Qubes OS 4.3.2 lab (KVM, KSM on at L0; no timing claim beyond the order of events).

## Result

Two transitions let packets out that the rules forbid, and both have a tested fix (finding-01's still leaves the 2.4 s a just-resumed firewall qube needed to apply the change in this nested lab). Finding-01: a temporary firewall exception (`expire=`, Qube Settings "Allow full access for N min") stays enforced after a suspend for up to the time it had left, while dom0 already shows it as ended. Finding-02: when `qubes-firewall` fails to start in a net qube, `qubes-network` still turns on forwarding, and the connected qubes reach the network without their rules. Every other transition the brief lists held: netvm changes (except the already reported emulated-NIC case), net qubes killed, shut down, paused or panicked under firewall and VPN clients, Whonix gateways killed, shut down or paused under a compromised workstation, `qubes-firewall` killed or frozen, suspend and resume with permanent rules, and features or qubesd restarts while qubes run. The clock-jump case shares finding-01's root cause (one run, no security claim).

## Matrix (transition by client setup)

CLEAN: nothing the rules forbid reached `e2e-u27-up` (the qube above the net qubes), and nothing from the VPN or Whonix client arrived outside the tunnel or Tor. Covered: the client can only send what the old rule set allowed, already published as tracker 05-LOW. n/a: the transition doesn't apply to that setup. n/t: not tested (see "Still open"). Evidence paths are relative to this folder.

| # | Transition | Firewall client: c1 PVH (c2 HVM PV NIC, c3 HVM emulated NIC where tested) | VPN client `vc` behind WireGuard qube (forum guide 19141, strict dom0 rule) | Whonix workstation `ws` behind sys-whonix (root in ws flushed its firewall) |
|---|---|---|---|---|
| 0 | Steady state, every client sending | CLEAN c1, c2, c3 (`raw/runs/t0-all-a/`) | CLEAN | CLEAN |
| 1a | `qvm-prefs <client> netvm`: fwa to fwb, fwb to none, none to fwa, while it runs | c1 CLEAN, c2 CLEAN; c3 keeps its OLD net qube, even with netvm none (existing QubesOS/qubes-issues#6829, lane IF10; its forbidden kinds stayed blocked) (`raw/runs/t1-switch-*`) | n/a (moving the client off the VPN routes it in the clear by design) | n/t |
| 1b | switch to a net qube that still holds the client's old accept-everything rules | c1 CLEAN 3 runs with normal sockets, 3 runs with raw frames every 1 ms: 0 of about 14,000 frames each (`raw/runs/t1-stale*`) | n/a | n/a |
| 1c | the VPN qube's own netvm changed fwa to fwb to fwa | n/a | CLEAN, tunnel kept (`raw/runs/t1-switch-vpn/`) | n/a |
| 2a | net qube `qvm-kill`, then `qvm-start` | c1 CLEAN | CLEAN for fwa and for the VPN qube | CLEAN with a live compromised workstation (`raw/runs/t2w2-kill-sys-whonix/`); in two earlier runs the workstation panicked when its gateway went away (open QubesOS/qubes-issues#10845, fails closed) |
| 2b | net qube `qvm-shutdown --force`, then `qvm-start` | c1 CLEAN | CLEAN for fwa and for the VPN qube | CLEAN with a live compromised workstation (`raw/runs/t2w2-shutdown-sys-whonix/`); two earlier runs panicked as above |
| 2c | net qube paused 20 s, unpaused | c1 CLEAN | CLEAN for fwa and for the VPN qube | CLEAN, 2 runs |
| 2d | net qube paused while the client's rules are tightened | c1: packets queued in the ring during the pause left at unpause under the old rules for 0.12 s, then the new rule held (observation, `raw/runs/t2-pausetighten-e2e-u27-fwa/`) | n/t | n/t |
| 2e | kernel panic in the net qube (`sysrq-c`), then `qvm-start` | c1 CLEAN | CLEAN for fwa and for the VPN qube (`raw/runs/t2-panic2-*`) | n/t |
| 3a | `qubes-firewall` killed (SIGKILL), rules tightened meanwhile | c1: covered, old rules for 4.6 s until systemd restarted it | n/t | n/a (Whonix enforces with whonix-firewall) |
| 3b | `qubes-firewall` frozen (SIGSTOP) 31 s | c1: covered, old rules until SIGCONT | n/t | n/a |
| 3c | `nft` fails at runtime, rules tightened | c1: covered, old rules until `nft` works | n/t | n/a |
| 3d | `nft` fails at runtime, a new client is moved behind the firewall qube | n/a | vc: dropped for the whole failure (fail closed) (`raw/runs/t3-nftfail-newclient/`) | n/a |
| 3e | `qubes-firewall` fails at the firewall qube's boot | **LEAK, finding-02**: all forbidden kinds, for as long as it keeps failing (3 stock runs, about 43 s each until the test repaired it); patched unit: 0 | not run (any client of that firewall qube is affected the same way, including a VPN qube's own `qvm-firewall` kill switch) | n/a (sys-whonix uses its own network unit with `Requires=whonix-firewall.service`) |
| 3f | `systemctl restart qubes-firewall`, 5 times | c1: covered (05-LOW): 17 forbidden UDP packets in 5 restarts; with the finding-02 patch 0 (`finding-02/poc/t3-fwrestart-*`) | n/t | n/a |
| 4a | S3 suspend and resume, permanent rules only | c1 CLEAN (runs 1, 3c, 4, 5, 6, 7) | CLEAN, same runs | CLEAN (run 1) |
| 4b | S3 suspend and resume with a temporary `expire=` rule | **LEAK, finding-01**: rule enforced up to the time it had left at suspend, past its end (stock runs 1, 3c, 5); first fix: on time when the end was still ahead at the wake-up (run 4), 29.5 s late when it had passed during sleep (run 6); revised fix: the rule left QubesDB before any qube ran again, 24 rounds (2.4 s) got out while the resumed firewall qube applied it (run 7) | n/a | n/a |
| 4c | dom0 clock stepped back 1 h by the clockvm with a temporary rule active | c1: rule kept past its real end (observed 104.2 s until cleanup; about 1 h by the code); same root cause as finding-01, one run, no security claim (`raw/runs/t4-clockback-3600/`) | n/a | n/t (Whonix time sync against a clock jump not tested separately) |
| 5a | `qvm-features <netvm> ipv6 1` while qubes run | c1: no IPv6 path opened, nothing leaked (`raw/runs/t5-ipv6-runtime/`) | n/t | n/t |
| 5b | `provides_network` turned on for a running qube, client moved behind it | c1: nothing passed (fail closed) (`raw/runs/t5-provides-runtime/`) | n/a | n/a |
| 5c | qubesd restarted while a client starts | c1 CLEAN at +6 s; at +2 s the client was left paused and sent nothing (inconclusive) | n/t | n/t |
| 5d | client's rules tightened while it was halted, net qube still holding the old rules | c1 CLEAN (`raw/runs/t5-boot-stale-1/`) | n/a | n/a |

## Ranked findings

| # | Finding | Proposed kind:priority | Default setup? | Window | Confirmed | Fix (tested) | Upstream status |
|---|---|---|---|---|---|---|---|
| 01 | A temporary firewall exception stays enforced after suspend for up to the time it had left, while `qvm-firewall` and Qube Settings show it as ended | `[sec:low]` | yes: needs a temporary rule (Qube Settings) and a suspend | up to the time the rule had left at suspend (stock runs: 304 s, 364 s, and 194 s until the workaround) | 3 stock runs (1, 3c, 5), first fix runs 4 and 6, revised fix run 7, leak back after revert (run 5) | qubes-core-admin eda02065: `internal.SuspendPost` runs the expiry check before resuming the qubes (the first version, after the resume, left 29.5 s in run 6); variant for our open PR #999 (9dcbc938) | new; no existing report (`finding-01/report.md`, duplicate check); judge item held |
| 02 | If `qubes-firewall` fails to start, `qubes-network` still enables forwarding; connected qubes reach the network without their rules | `[bug:low]` (no client can cause the failure) | yes, once the service fails (real case: #9238) | as long as the service keeps failing; a one-off failure: 9 packets in 0.5 s | 3 stock runs, patched 0, leak back after revert (416 UDP) | qubes-core-agent-linux 3380dd27, `Requires=qubes-firewall.service` in `qubes-network.service` (2 lines); also closes the stop/restart window of #11352 | new for the failed start; related open user report #11352 (claimed); judge item held |

Already reported issues seen again (not counted): QubesOS/qubes-issues#6829 (emulated NIC keeps its old net qube), #11321 / tracker 07-MEDIUM (established ICMP survives a tightening), #10845 (Whonix workstation panics when its gateway goes away; fails closed).

## How the tests were run

Environment: private nested Qubes OS 4.3.2 lab `u27` on host aws3 (KVM, KSM on at L0; no timing claim beyond the order of events). dom0: qubes-core-dom0 4.3.53-1.fc41 (newest in r4.3 `current`; `security-testing` carries no newer core-dom0; 4.3.54/4.3.55 are only in `current-testing`), qubes-core-dom0-linux 4.3.26-1, xen-runtime 4.19.6-7 (security-testing), dom0 kernel 6.18.x. Firewall, VPN and client qubes use template `e2e-u27-f44` (fedora-44-xfce clone): qubes-core-agent and qubes-core-agent-networking 4.3.48-1.fc44, nftables 1.1.6-2.fc44. Whonix: whonix-gateway-18 4.3.0-202607021547 and whonix-workstation-18 4.3.0-202607021744.

Topology (every net qube below `e2e-u27-up`, which plays the internet):

    e2e-u27-c1 (PVH) ---------\
    e2e-u27-c2 (HVM, PV NIC) --+-- e2e-u27-fwa (firewall qube) --\
    e2e-u27-c3 (HVM, emulated) /                                  \
    e2e-u27-vc -- e2e-u27-vpn (WireGuard, guide 19141 strict) ----/   +-- e2e-u27-up -- sys-net
                  (dom0 rule: accept dsthost=192.0.2.51 only)          |
    e2e-u27-ws (Whonix WS) -- sys-whonix --------------------------------/
    e2e-u27-fwb (second firewall qube, for netvm switches) -- e2e-u27-up

- `e2e-u27-up` carries the lab "internet" addresses on a dummy interface (198.51.100.77 = forbidden target, 203.0.113.10 = the one allowed target, 192.0.2.99 = another DNS resolver, 2001:db8:77::77, 192.0.2.51 = WireGuard endpoint) and the WireGuard server.
- Client rules (c1, c2, c3): `accept dst4=203.0.113.10/32 proto=udp dstports=9999`, then `drop`.
- VPN qube: the guide's strict command-line method (`qvm-firewall e2e-u27-vpn` only allows the VPN endpoint), NetworkManager WireGuard connection persisted in `/rw/config/NM-system-connections`.
- Whonix workstation: root in `ws` flushed its own nftables rules (a compromised workstation), so every probe reaches the gateway.

Observation: `sniff.py` in `e2e-u27-up` reads a raw AF_PACKET socket (before netfilter) and logs every marked probe that arrives on a `vif*` interface (in the clear, from a net qube) or on `wg0` (inside the tunnel), with arrival time. Each client runs `probe.py`, 10 rounds per second: UDP to the allowed target, UDP to the forbidden target, ICMP echo to it, DNS to 10.139.1.1 and to 192.0.2.99, UDP over IPv6, and a TCP SYN to 198.51.100.77:80 every fifth round. Every packet carries the client name and a sequence number. `timeline.py` counts arrivals per client, kind and path between dom0 events (`events.log`). A forbidden packet is anything other than the allowed UDP flow from c1/c2/c3, and anything from `vc` or `ws` that arrives in the clear.

## Files

- `findings.json`: both findings, machine-readable.
- `covered-clean.md`: every transition that held, with the code that makes it hold, observations not pursued and lab incidents.
- `finding-01/`: report, proof runs (`poc/`), patch and variant (`patch/`), planned PR text (`planned/`).
- `finding-02/`: report, proof runs (`poc/`), patch (`patch/`), planned PR text (`planned/`).
- `judge-queue/`: copies of the two judge-queue manifests (the live ones are in `../JUDGE-QUEUE/items/`).
- `raw/runs/<test>/`: every other run (`events.log`, `timeline.txt`, `sniff.log`, `upstream-vif.pcap`, nft and QubesDB snapshots); `raw/l0/`: L0 driver scripts, `chain.log` and suspend logs; `raw/tools/`: the dom0 test functions, probe, sniffer, analyzers and the `nft` failure wrapper; `raw/code/`: shipped source files the reports cite; `raw/related-reports.txt`, `raw/duplicate-searches.txt`: the existing-report checks.
- LFS candidates (binary, not committed by this lane): every `upstream-vif.pcap` under `raw/runs/`, `finding-01/poc/` and `finding-02/poc/` (`raw/lfs-candidates.txt`).

## Still open

- Before either PR goes out (both judge items are held for this): a verification lane run by a different agent in a fresh lab, the Fable plus Gemini adversarial review of kind and priority, the maintainer-view pre-review, publishing the proof folders in the tracker (EXP lanes don't touch it; both PR bodies still say `PROOF_PERMALINK`) and signing the commits.
- Finding-01: the revised fix (eda02065) ends the rule before any qube runs again, but traffic still passed for 2.4 s in run 7 while the just-resumed firewall qube applied the change; closing that too would mean resuming net qubes and waiting for `qubes-firewall` before the other qubes (not tried). The end-still-ahead case was run only with the first version (run 4; the re-armed timer is the same code). The clock-step form (`covered-clean.md` section 4b) is not covered by the fix; a more general fix (re-check temporary rules after any wall-clock change, or a capped timer) is a design question for the maintainer-view review, not implemented. Suspend was tested only in the nested lab, where only the first S3 after a dom0 boot held.
- Finding-02: tested with the exact patched unit file in a Fedora 44 template, not with a rebuilt RPM, a Debian template or real hardware. The maintainer-view review should decide `Requires=` (tested; a one-off first-start failure leaves forwarding off until `qubes-network` is started) against `BindsTo=` plus `Upholds=` (untested).
- Not run: the HVM clients c2 and c3 through net-qube restarts (c2 hung at boot after the 16:00Z dom0 reboot; c3's path is the existing #6829), the VPN client through items 3e and 5, Whonix time sync (sdwdate) against a clock jump.

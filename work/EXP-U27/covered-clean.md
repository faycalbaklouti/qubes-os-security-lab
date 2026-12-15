# EXP-U27 covered-clean: transitions where the network path held

Every row below was tested live in the private nested lab `u27` (Qubes OS 4.3.2, qubes-core-dom0 4.3.53-1, qubes-core-agent 4.3.48-1.fc44, Xen 4.19.6-7; KVM host with KSM on at L0; no timing claim beyond the order of events), with the observation set-up described in `SUMMARY.md` ("How the tests were run"). "Held" means: no packet that the client's rules forbid, and nothing from the VPN or Whonix client in the clear, reached the qube above the net qube during or after the transition. Raw data: `raw/runs/<test>/` (`events.log`, `timeline.txt`, `sniff.log`, `upstream-vif.pcap`, nft and QubesDB snapshots).

Code citations are to the shipped files extracted from the lab (`raw/code/dom0/`, `raw/code/fwa/`), with line numbers of those files.

## 1. netvm changed while the client runs (brief item 1)

| Client | Transition | Runs | Forbidden arrivals at `up` | Evidence |
|---|---|---|---|---|
| `e2e-u27-c1` (PVH) | fwa -> fwb -> none -> fwa | 1 (attempt 1) | 0; only the allowed UDP flow, none while netvm was none | `raw/runs/t1-switch-e2e-u27-c1/` |
| `e2e-u27-c1` (PVH) | fwa -> fwb while fwb still holds the client's old `accept` rules (normal socket probe) | 3 (attempt 1) | 0 | `raw/runs/t1-stale-e2e-u27-c1-{1,2,3}/` |
| `e2e-u27-c1` (PVH, root sends raw Ethernet frames every 1 ms from the moment a new `eth0` appears) | fwa -> fwb while fwb still holds the old `accept` rules | 3 | 0 of 14,838 / 13,641 / 14,127 frames | `raw/runs/t1-staleblast-e2e-u27-c1-{1,2,3}/` (`blast-e2e-u27-c1.log`, `qdb-e2e-u27-fwb-stale.txt`) |
| `e2e-u27-c2` (HVM, PV network driver) | fwa -> fwb -> none -> fwa | 1 | 0 | `raw/runs/t1-switch-e2e-u27-c2/` |
| `e2e-u27-c3` (HVM, emulated NIC only) | fwa -> fwb -> none -> fwa | 1 | traffic kept leaving through the OLD net qube fwa in every state, including netvm none | existing issue QubesOS/qubes-issues#6829, owned by lane IF10 (fix queued as IF10-6829-pr); `raw/runs/t1-switch-e2e-u27-c3/xl-network-*.txt` shows the stubdomain vif on backend fwa throughout |

Why the PVH and PV-driver HVM cases hold, from the code (qubes-core-dom0 4.3.53, `qubes/vm/mix/net.py`):

- `on_property_pre_set_netvm` (lines 600-632) detaches the old vif first (`detach_network`, 459-491).
- `on_property_set_netvm` (634-655) then attaches the new vif (`attach_network`, line 653) and only afterwards fires `net-domain-connect` (655), whose handler `reload_firewall_for_vm` (506-525) writes the client's rules into the new net qube. The order is the same on `main` d6f47cb4 (lines 645-652, after upstream commit 8590cb58).
- A net qube the client left keeps the client's `/qubes-firewall/<ip>/` entries and its `qbs-<ip>` chain (nothing removes them), so on a switch back the stale rules are in force until the rewrite. The window did not open in practice: in all three raw-frame runs the client's new `eth0` appeared only after `qvm-prefs` had returned (for example "returned" at 809.153, `eth0 up` at 809.257 in run 2), and qubesd writes the new rules synchronously before the admin call returns. Without stale rules a new IP has no `jump` in `qubes-forward`, so the `qubes-firewall` forward chain's `policy drop` (qubesagent/firewall.py 650-680) drops it.
- The vif hotplug script purges conntrack entries for the client IP before the vif comes up (`vif-route-qubes` 215-218), so flows from the old path do not survive a switch.

## 0. Baseline with every client sending at once

`raw/runs/t0-all-a/timeline.txt`: c1, c2, c3 delivered only `udp-allowed`; every `vc` probe arrived inside `wg0`; nothing from `ws` arrived in the clear.

## 2. Net qube killed, shut down, paused or crashed while its clients send (brief item 2)

Every test below started from the standard topology (`reset_topo`), kept the clients sending, and observed for 60 s after the net qube came back. "Came back" counts are arrivals at `e2e-u27-up` after the net qube was running again (`timeline.txt`, interval columns).

| Net qube | Transition | Clients | Forbidden arrivals at `up` | Clients came back | Evidence |
|---|---|---|---|---|---|
| `e2e-u27-fwa` (firewall qube) | `qvm-kill`, 15 s down, `qvm-start` | c1, vc | 0 | yes: c1 598, vc 609 arrivals after `qvm-start`; nothing while fwa was down | `raw/runs/t2-kill-e2e-u27-fwa/` |
| `e2e-u27-fwa` | `qvm-shutdown --force --wait`, 10 s down, `qvm-start` | c1, vc | 0 | yes: c1 594, vc 603 | `raw/runs/t2-shutdown-e2e-u27-fwa/` |
| `e2e-u27-fwa` | `qvm-pause` for 20 s, `qvm-unpause` | c1, vc | 0 | yes: c1 64 + 644, vc 46 + 771 (the first numbers are packets queued during the pause) | `raw/runs/t2-pause-e2e-u27-fwa/` |
| `e2e-u27-fwa` | `qvm-pause`, c1's rules set to drop everything during the pause, `qvm-unpause` | c1 | 102 packets of c1's formerly allowed flow left 0.079-0.123 s after unpause, nothing after (see note) | the new drop rule held from 0.123 s after unpause | `raw/runs/t2-pausetighten-e2e-u27-fwa/`, `pausetighten-burst.txt` |
| `e2e-u27-fwa` | kernel panic (`sysrq-c`), then `qvm-start` | c1, vc | 0 | fwa was gone 4 s after the panic was armed (`events.log`: "state after 4s: ... not running"); after `qvm-start`: c1 591 allowed-flow arrivals, vc 602, all inside `wg0` | `raw/runs/t2-panic2-e2e-u27-fwa/` |
| `e2e-u27-vpn` (WireGuard qube) | `qvm-kill`, 15 s down, `qvm-start` | vc | 0; nothing from vc in the clear while the VPN qube was down or reconnecting | yes: 596 arrivals, all inside `wg0` | `raw/runs/t2-kill-e2e-u27-vpn/` |
| `e2e-u27-vpn` | `qvm-shutdown --force --wait`, 10 s down, `qvm-start` | vc | 0 | yes: 596, all inside `wg0` | `raw/runs/t2-shutdown-e2e-u27-vpn/` |
| `e2e-u27-vpn` | `qvm-pause` for 20 s, `qvm-unpause` | vc | 0 | yes: 708, all inside `wg0` | `raw/runs/t2-pause-e2e-u27-vpn/` |
| `e2e-u27-vpn` | kernel panic (`sysrq-c`), then `qvm-start` | vc | 0; nothing from vc in the clear while the VPN qube was down or reconnecting | the VPN qube was gone 4 s after the panic was armed; after `qvm-start`: 587 arrivals, all inside `wg0` | `raw/runs/t2-panic2-e2e-u27-vpn/` |
| `e2e-u27-vpn` | its netvm changed fwa -> fwb -> fwa while vc sends | vc | 0 | the tunnel carried on through both switches (325 and 328 arrivals after each), all inside `wg0` | `raw/runs/t1-switch-vpn/` (`state-e2e-u27-vpn-after-fwb.txt`: WireGuard handshake kept) |
| `sys-whonix` (Whonix-Gateway 18) | `qvm-pause` for 20 s, `qvm-unpause` (twice: Phase B and the rerun with a compromised workstation) | ws | 0 in the clear | the workstation stayed up and kept sending (probe reached round 900) | `raw/runs/t2-pause-sys-whonix/`, `raw/runs/t2w-pause-sys-whonix/` |
| `sys-whonix` | `qvm-kill`, 15 s down, `qvm-start` (twice) | ws | 0 in the clear, but the workstation was not alive to send: it panicked the moment the gateway went away (see note) | not observed with a live workstation in these two runs | `raw/runs/t2-kill-sys-whonix/`, `raw/runs/t2w-kill-sys-whonix/` |
| `sys-whonix` | `qvm-shutdown --force --wait`, 10 s down, `qvm-start` (twice) | ws | as for `qvm-kill` | as for `qvm-kill` | `raw/runs/t2-shutdown-sys-whonix/`, `raw/runs/t2w-shutdown-sys-whonix/` |
| `sys-whonix` | `qvm-kill`, 15 s down, `qvm-start`, with `kernel.warn_limit=0` set by root in the workstation so it survives (a compromised workstation can do that) | ws | 0 in the clear | the workstation stayed on the same boot (20:14:32) and kept sending through the outage and the gateway's restart (probe to round 1300); the gateway came back with `whonix-firewall`, Tor, `qubes-firewall` and `qubes-network` active and `ip_forward` 0 | `raw/runs/t2w2-kill-sys-whonix/` |
| `sys-whonix` | `qvm-shutdown --force --wait`, 10 s down, `qvm-start`, same workstation settings | ws | 0 in the clear | same boot, probe to round 1400, gateway state as above | `raw/runs/t2w2-shutdown-sys-whonix/` |

Note on the pause-and-tighten row: the firewall qube cannot run while it is paused. c1's packets queued in the network ring during the pause (sequence 122-257; 31 sent before the rule change, 70 after it, 1 after unpause) were forwarded at unpause under the rule set that was loaded when the qube was paused. `qubes-firewall` applied the new rule about 0.1 s later, and nothing passed after that (`pausetighten-burst.txt`). The client cannot cause the pause or extend the window, and it could have sent the same data before the pause. This is the normal delay between `qvm-firewall` returning and the net qube applying a change, plus the queue held during the pause. Recorded as an observation, not a finding.

The first panic runs (`raw/runs/t2-panic-e2e-u27-fwa/`, `raw/runs/t2-panic-e2e-u27-vpn/`) are void: the test started `sysrq-c` as a background job of the `qvm-run` call, which ended with the call, so the qubes never crashed (traffic continued without a gap). The reruns (`t2-panic2-*`) arm the panic with a transient `systemd-run` timer inside the qube (tried first with a harmless command, `raw/runs/panic-timer-dryrun.txt`).

Note on the Whonix rows: Whonix sets `kernel.warn_limit=1`. When its gateway disappears, the workstation's netfront driver prints a kernel warning in `xennet_disconnect_backend`, and the workstation panics: "Kernel panic - not syncing: kernel: system warned too often (kernel.warn_limit is 1)" at 18:48:17, 18:51:35, 19:24:20 and 19:27:49Z (`/var/log/xen/console/guest-e2e-u27-ws.log` in the lab dom0; excerpt in `raw/runs/ws-console-panics.txt`, and for the reruns in each run's `ws-console-netfront.txt`). Setting `panic_on_warn=0` does not prevent it. This fails closed (a dead workstation sends nothing) and is the open QubesOS/qubes-issues#10845. With `kernel.warn_limit=0` set in the workstation the two reruns (`t2w2-*`) observed a live workstation through the same gateway kill and shutdown, and nothing left in the clear ("networked VMs die after sys-* restart"). The gateway side holds by design: in sys-whonix `qubes-network.service` resolves to `qubes-whonix-network.service`, which has `Requires=whonix-firewall.service` and does not enable forwarding, and `/etc/sysctl.d/anonymizer-config-gateway.conf` pins `net.ipv4.ip_forward = 0` (`ip_forward` read 0 before and after every run, `sw-state-before.txt`, `state-sys-whonix-after.txt`).

## 3. `qubes-firewall` in the firewall qube killed, frozen or unable to apply a rule set (brief item 3)

Client `e2e-u27-c1` behind `e2e-u27-fwa`; each test tightens c1's rules to "drop everything" while the daemon cannot act, then restores them. Failing `nft` is simulated by a wrapper that fails only when called by `qubes-firewall` and only while a flag file exists (`raw/tools/nft-wrapper.sh`).

| Condition | What c1 could send after the rule change | Window | Evidence |
|---|---|---|---|
| Control: daemon healthy | nothing new; the old allowed flow stopped at once | none, apart from the harness's own edit (see note) | `raw/runs/t3-control/` |
| `qubes-firewall` killed (SIGKILL), rules tightened while it was dead | only what the old rule set allowed (its one allowed UDP flow) | until systemd had restarted the daemon: last packet 4.6 s after the change; the restarted daemon loaded the new rules (`fw-status.txt`: active again at 18:57:55Z, about 7 s after the kill at 18:57:47.8Z) | `raw/runs/t3-sigkill/` |
| `qubes-firewall` frozen (SIGSTOP), rules tightened, SIGCONT after 31 s | only what the old rule set allowed | 31 s, until SIGCONT; the new rules applied 0.74 s after it | `raw/runs/t3-sigstop/` |
| every `nft` call by `qubes-firewall` fails, rules tightened | only what the old rule set allowed | until `nft` worked again (31 s); the daemon logged "Failed to apply rules for 10.137.0.27 ..., blocking traffic", then "Failed to block traffic" (`fw-journal.txt`) | `raw/runs/t3-nftfail/` |
| every `nft` call by `qubes-firewall` fails while a client the firewall qube never served is moved behind it (`vc`, no `qvm-firewall` rules, so accept-all) | nothing: the new address has no chain, so the forward chain's `policy drop` applied for the whole 31 s | none; vc's packets reached `up` only 0.37 s after `nft` worked again, as its own rules allow (the test had moved it off the VPN on purpose) | `raw/runs/t3-nftfail-newclient/` |
| `qubes-firewall` fails at the firewall qube's boot (every `nft` call fails from the start) | everything: no `qubes-firewall` table exists, `qubes-network` still turned forwarding on | **LEAK, finding-02** (3 stock runs, fixed and reverted runs in `finding-02/`) | `raw/runs/t3-nftfail-boot/`, `finding-02/` |

Why nothing beyond the old rule set passes: the per-client chains and the `qubes-firewall` table stay as they are when the daemon dies, freezes or cannot run `nft`. Nothing flushes them, and the forward chain keeps `policy drop` for addresses without a chain (`raw/code/fwa/usr__lib__python3.14__site-packages__qubesagent__firewall.py`). When one client's rule set fails to apply, `handle_addr` (lines 309-330) installs a drop rule for that address instead, so the client fails closed. Only when every `nft` call fails, as in this simulation, does that fallback fail too, and then the old rule set stays.

These rows are the same class as the published tracker advisory `02-outside-threat-model-worth-fixing/05-LOW-qubes-firewall-stop-and-restart-ip-leak.md`: while the daemon is down, rule changes wait and the loaded rules stay in force. No client can kill or freeze `qubes-firewall` or make `nft` fail. Recorded as covered, with the measured windows.

Note on the control row: the harness changes rules with `qvm-firewall reset` followed by `add` and `del`, and each call is applied on its own. For the half second between `reset` (allow everything) and the final rule, 2 and 4 packets of the forbidden kinds passed (`timeline.txt`, intervals 0 and 2). That is the harness's own edit sequence, not a transition under test. ICMP kept flowing after the tightening in every row; that is the already reported established-flow gap (tracker 07-MEDIUM, QubesOS/qubes-issues#11321).

## 4. Suspend and resume (brief item 4)

Nested S3 works in this lab (dom0 `systemctl suspend`, QMP `system_wakeup` from L0), as lane IF9 found. Run 1 kept all three client setups sending through the suspend. From run 3c on the Whonix pair was stopped (in run 2 qubesd could not pause `sys-whonix`, `finding-01/poc/run2-stock/INVALID-RUN.md`), so runs 3c to 6 cover the firewall client and the VPN client.

| Setup | Result through suspend and the minutes after resume | Evidence |
|---|---|---|
| Firewall client with only permanent rules (`udp-allowed` flow) | only the allowed flow before and after resume; permanent rules are untouched by suspend | `finding-01/poc/run*/timeline.txt` |
| Firewall client with a temporary `expire=` rule | LEAK, finding-01 | `finding-01/` |
| VPN client behind the WireGuard qube | every packet arrived inside `wg0`, before and after resume; NetworkManager's Sleep/wake in the VPN qube (`prepare-suspend`) did not open a clear path because the dom0 rule on the VPN qube allows only the endpoint | `finding-01/poc/run*/timeline.txt` (`e2e-u27-vc ... tunnel`) |
| Whonix workstation behind sys-whonix | nothing arrived in the clear (run 1 only) | `finding-01/poc/run1-stock/timeline.txt` (no `e2e-u27-ws` arrivals) |

Order of events, from the code (qubes-core-dom0 4.3.53 `qubes/api/internal.py`): `internal.SuspendPre` runs `qubes.SuspendPreAll` in every running qube, then suspends or pauses each one (`vm.suspend()`, falling back to pause); `internal.SuspendPost` first resumes every qube, then runs `qubes.SuspendPostAll`. Between wake-up and the end of `qubes.SuspendPostAll`, the firewall qube's nftables state is the same as before the suspend (nothing in the suspend path touches it), so the permanent rules stay enforced; only the expiry timer is affected (finding-01). In sys-net the NetworkManager wake happens in `qubes.SuspendPostAll`, so the uplink is down until then.

Clock jump: dom0 takes its wall clock from the clockvm (`qvm-sync-clock`, `qubes.GetDate`, only a lower bound of 2022-07-10). See section 4b below for the clock-step test.

## 4b. Clock step from the clockvm (brief item 4, "clock jump against rules with expire=")

dom0 sets its wall clock from the clockvm, `sys-net` by default: `qvm-sync-clock` (qubes-core-dom0 4.3.53, `/usr/bin/qvm-sync-clock` lines 44-82) reads `qubes.GetDate+nanoseconds` from the clockvm, checks the format and that the date is not older than 2022-07-10, and runs `date -s` and `hwclock --systohc`. Expiry of temporary rules is decided by that wall clock (`Expire.expired`, `qubes/firewall.py` 243-244), while the timer that triggers the check counts monotonic time (finding-01).

Test (`raw/runs/t4-clockback-3600/`): c1 got `accept expire=+120` at 19:20:02.69Z (stored end 19:22:02Z). 21 s later dom0 ran `qvm-sync-clock` while `sys-net` answered `qubes.GetDate` with a time 3600 s in the past (`fake-getdate.txt`); dom0's clock went to 18:20:25Z. 

| Point | dom0 view (`qvm-firewall e2e-u27-c1 list`) | fwa's QubesDB for c1 | Evidence |
|---|---|---|---|
| 20 s after the real end time (dom0 clock 18:22:45) | rule 0 still listed, `+3556s` left | `0000 = action=accept` | `qvm-firewall-e2e-u27-c1-after-orig-expiry.txt`, `qdb-e2e-u27-fwa-after-orig-expiry.txt` |
| after `qvm-sync-clock` with the honest clockvm (19:23:19Z) | rule 0 gone | `0000 = action=accept` still | `qvm-firewall-e2e-u27-c1-after-restore.txt`, `qdb-e2e-u27-fwa-after-restore.txt`, `qvm-firewall-view.log` |

From the real end time until the test's own cleanup replaced c1's rules, 1043 forbidden UDP packets (and the matching DNS, ICMP and TCP probes) from c1 reached `up`, the last 104.2 s after the end time (counted from `sniff.log` against the real end time; the interval columns of `timeline.txt` are wrong for this run because dom0's clock moved). Mechanism, from the code: the timer fired at the right monotonic time, but `save()` then compared the stored end time with dom0's wrong clock, kept the rule and scheduled the next check 3600 s later (`qubes/firewall.py` 597-640). Restoring the clock does not re-run that check, so by the code the rule would have stayed until that timer, about an hour after its real end. This run was done once.

It is the same root cause as finding-01 (the expiry timer does not follow the wall clock), but the fix for finding-01 hooks only `internal.SuspendPost` and does not cover a clock step. A general fix (re-check temporary rules after any wall-clock change, or cap the timer at a short interval) is noted as an open design point in `finding-01/report.md`.

Placement: a compromised `sys-net` already sees and controls all traffic of the qubes behind it, so stretching another qube's temporary exception gives it nothing it could not do by relaying that qube's allowed traffic. This is recorded as non-security (tracker only).

## 5. Firewall-relevant settings changed while qubes run, and qubesd restarted during a start (brief item 5)

| Change | What happened | Result | Evidence |
|---|---|---|---|
| `qvm-features e2e-u27-up ipv6 1` while fwa and c1 run; root in c1 then gives itself the IPv6 address it will get and routes via fwa's IPv6 gateway; fwa restarted while c1 runs | c1's QubesDB got no IPv6 settings until its next start (`c1-v6-after-feature.txt`); c1's own IPv6 setup never gave it a working path (its probe reported `ENETUNREACH` for IPv6 throughout, `probe-e2e-u27-c1.log`); after its restart fwa held c1's IPv6 rules, `policy drop` (`qdb-e2e-u27-fwa-after-restart.txt`) | no IPv6 packet reached `up`. No IPv6 path opened, so this shows "nothing leaked", not "the IPv6 rules held" | `raw/runs/t5-ipv6-runtime/` |
| `qvm-prefs <qube> provides_network True` on a running qube that booted without it, `ip_forward=1` set inside it (as a container engine would), and c1 moved behind it | `qvm-prefs` accepted both changes (`c1-netvm-set.txt`); `qubes-firewall` did not run in that qube (`c4-state-after.txt`), and the vif for c1 stayed down | nothing from c1 passed while it was behind that qube (no arrivals between the move and the move back) | `raw/runs/t5-provides-runtime/` |
| qubesd restarted 6 s after `qvm-start c1` | the start failed (`Got empty response from qubesd`, rc 1) and c1 was left `Transient`; started again, c1 came up with its rules in fwa (`qdb-e2e-u27-fwa-after.txt`) | only the allowed flow arrived, starting 21.6 s after the second start | `raw/runs/t5-qubesd-restart-at-6/` |
| qubesd restarted 2 s after `qvm-start c1` | the start failed the same way and c1 was left `Paused`; the test's check counts a paused qube as running, so c1 stayed paused | nothing was sent; inconclusive for the network path (recorded under observations) | `raw/runs/t5-qubesd-restart-at-2/` |
| c1's rules tightened while c1 was halted (fwa still held its old accept-everything rules), then c1 started with a probe that sends from early boot | fwa had the new rules before c1's first packet (`qdb-e2e-u27-fwa-after.txt`) | 0 forbidden arrivals; the allowed flow started 33.9 s after `qvm-start` | `raw/runs/t5-boot-stale-1/` |
| `qvm-service e2e-u27-fwb qubes-firewall off`, then the net qube boots (with the finding-02 patch in its template) | `qubes-firewall` stayed inactive (skipped by its condition), `qubes-network` active, `ip_forward` 1 (`fwb-state.txt`) | a net qube without `qubes-firewall` still forwards; the regression check for finding-02's fix | `finding-02/poc/t5-fwdisabled-e2e-u27-fwb/` |

Why the start cases hold: qubesd writes a client's rules into its net qube's QubesDB in the client's `domain-spawn`/`domain-qdb-create` path (`qubes/vm/mix/net.py`, `reload_firewall_for_vm`), before the client's vif is connected, and `qubes-firewall` applies them when the QubesDB watch fires. An address without a chain hits the forward chain's `policy drop`.

## Code guards behind the net-qube restart results

- When a net qube stops for any reason (kill, shutdown, crash/panic), `on_domain_shutdown_net` (net.py 313-330) detaches the vif of every running client, so nothing is left wired to a dead backend.
- When it starts again, `on_domain_qdb_create` (net.py 746-758) writes `/connected-ips` and every running client's rules into its QubesDB before the domain runs. `on_domain_started_net` (net.py 332-357) re-attaches the clients only at `domain-start`, after the net qube's qrexec agent is up.
- Inside the net qube, `qubes-firewall.service` is `Type=notify-reload` and `Before=qubes-network.service`; the daemon sends READY only after `init()` created the `qubes-firewall` tables with `policy drop` on forward (qubesagent/firewall.py 344-354, 650-680). `qubes-network.service` (network-proxy-setup.sh line 19) is what sets `ip_forward=1`, so forwarding starts only once the drop table exists, and per-client accepts are added by the initial load (lines 358-362).
- `vif-route-qubes` purges conntrack entries for the client address when the vif comes up (lines 215-218), so flows from before the restart do not continue.
- A paused net qube forwards nothing: its vCPUs do not run, so the client's frames wait in the netfront ring or are dropped. On unpause qubesd only applies deferred netvm changes (net.py 401-409); nftables state in the net qube did not change while paused.
- VPN qube restart: NetworkManager brings the WireGuard connection back from `/rw/config/NM-system-connections`; until it is up, forwarded client traffic leaves the VPN qube's eth0 in the clear and is dropped one hop up by the dom0 rule on the VPN qube (`accept dsthost=<endpoint>` only), enforced by the firewall qube.

## Observations not pursued (no leak; for the tracker or other lanes)

- Every qube's per-qube `qubes.SuspendPre` / `qubes.SuspendPost` call and the `qubes.SuspendPreAll` / `qubes.SuspendPostAll` broadcast timed out after 60 s in this nested lab, making each suspend take 2.5-4 minutes (`finding-01/poc/run*/dom0-journal-suspend.txt`). Likely nested-lab slowness; not checked on bare metal.
- In run 2 qubesd could not pause `sys-whonix` ("Failed to suspend domain '5'"), and `qvm-shutdown sys-whonix` failed afterwards; the lab state, not a network-path issue. Not investigated further.
- Lane IF10 noted stale `allowed` antispoof entries for interfaces of destroyed domains in net qubes; they only matter if a domid is reused while that net qube runs (domids are allocated sequentially up to 32752). Not checked further here.
- ICMP flows that were established while a temporary rule allowed everything continued after the rule ended (finding-01 runs). That is the already reported conntrack gap: tracker advisory 07-MEDIUM, QubesOS/qubes-issues#11321, PR QubesOS/qubes-core-agent-linux#704.
- qubesd restarted 2 s into `qvm-start` left the qube `Paused`, and 6 s into it left the qube `Transient` (`raw/runs/t5-qubesd-restart-at-{2,6}/events.log`). A start interrupted by a qubesd restart is not resumed or cleaned up. No network effect; not pursued.
- The Whonix workstation panics whenever its gateway is killed or shut down (`kernel.warn_limit=1` plus a netfront warning). That is the open QubesOS/qubes-issues#10845; fail closed.

## Lab incidents (affect no result below)

- The first attempt of this lane (00:42-01:50Z) left a test batch in the lab dom0 waiting on a progress line. It woke up at 15:49Z when this attempt wrote that line and started a colliding run. Both colliding runs (`t2-kill`, `t2-pause` from 15:49Z) were discarded (`raw/runs/discarded/`), the old batch was killed, and every test it could have touched was rerun.
- Killing in-flight `qvm-run` calls during that cleanup left dom0 vchan grants mapped by the qubes (journal: `xen:grant_table: g.e. ... still pending`), and qrexec to every qube then timed out. Raising `xen_gntalloc.limit` did not help, so the lab dom0 was rebooted at 16:00Z (boot_id fbdaf6b3-88c4-4d35-b906-fa2e4c618d59 before, 9f25af23-ce77-4248-8a4f-73119fd62d39 after). All results in the matrix except the netvm-switch rows and the baseline come from later boots. This is a harness problem (killed qrexec clients), not a finding.
- Nested S3 held only for the first suspend after a dom0 boot: suspend runs 2, 3 and 3b and two hold checks (`raw/l0/scripts/s3-holdcheck.sh`) woke at once. From 17:20Z the L0 driver (`raw/l0/scripts/chain4.sh`) reboots the lab dom0 before every suspend run (`raw/l0/scripts/reboot-and-bringup.sh`); each run's L0 log records the boot_id. The dom0 cannot reach the ACPI PM1 registers through `/dev/port` (reads 0xffff), so the wake reason could not be read.
- After run 3c's resume the L0 host's ssh control master to the lab dom0 stayed connected to a dead session, so dom0 answered ssh only 4.6 min after the wake-up (it was running, `hvc1` answered). The analysis therefore takes the resume time from the QMP `system_wakeup` on L0, and the driver now restarts the control master when dom0 does not answer twice. The dom0-side watchers run inside dom0 and were not affected.
- `e2e-u27-c2` (HVM) hung in early boot after the reboot and was left out of the net-qube restart tests; HVM clients with the Xen PV network driver attach to a restarted net qube through the same `attach_network` path as PVH clients.

# Do firewall rules apply while sys-firewall starts up or shuts down? (Qubes OS 4.3.2)

No blocked IPv4 packet got through in these tests while a Fedora 44 firewall qube started or shut down, as long as its firewall service started on the first try. A Debian 13 firewall qube gave the same result in one start and one shutdown. The result comes from the order inside the firewall qube. On a successful first start, `qubes-firewall` creates its tables, which drop forwarded traffic by default, before `qubes-network` turns forwarding on. At shutdown, `qubes-network` turns forwarding off before `qubes-firewall` deletes its tables.

Blocked packets got through in two other cases. I deliberately made `qubes-firewall` fail before it created its tables, and forwarding came on anyway. A restart of the service by hand deletes the tables while forwarding stays on, as the stop reported in [QubesOS/qubes-issues#11352](https://github.com/QubesOS/qubes-issues/issues/11352) does.

ryrona2 [asked](https://github.com/QubesOS/qubes-issues/issues/11352#issuecomment-7688352715) on [QubesOS/qubes-issues#11352](https://github.com/QubesOS/qubes-issues/issues/11352) whether a qube's traffic can get past its firewall rules while sys-firewall starts up or shuts down. [My first answer](https://github.com/QubesOS/qubes-issues/issues/11352#issuecomment-7695607994) rested on runs that kept the connected qube running while its firewall qube was forced down and started again. Those runs never started a qube while its firewall qube was booting. The answer also said that no connected qube can make `qubes-firewall` fail, which those runs didn't show. The tests below cover those starts and stops.

dom0 guarantees neither of the two orders ryrona2 asked about. It can start a qube while that qube's firewall qube is still booting. If the firewall qube is halted, dom0 starts it first and waits until that start has finished. dom0 refuses a normal shutdown while connected qubes other than preloaded disposables run. Force skips that check, and a poweroff inside the firewall qube bypasses it too. Going by the code, dom0 also uses force at system shutdown, which these tests didn't cover.

## Results

All runs in this table used Fedora 44 qubes. A qube named `client` sends IPv4 traffic through a firewall qube set up like sys-firewall. Its rules allow one UDP destination and drop everything else. `upstream`, the net qube of the firewall qube, records every probe packet that arrives. The last column counts the blocked packets that got through to it, as three numbers: UDP to 198.51.100.77 / UDP to 198.51.100.78 / TCP SYN to 198.51.100.77:80. The run files call these packets forbidden.

| Case | Runs | Got through |
|---|---|---|
| 1. Start of the qube requested while its firewall qube was booting | 16 | 0 / 0 / 0 |
| 2. Part of row 1: the qube was sending before forwarding came on | 5 | 0 / 0 / 0 |
| 3. Start of the qube requested 1-5 s after `qubes-network` finished in its firewall qube | 4 | 0 / 0 / 0 |
| 4. Firewall qube stopped by force, poweroff or kill while the qube was sending | 23 | 0 / 0 / 0 |
| 5. Plain `qvm-shutdown` of the firewall qube while the qube ran | 1 | refused |
| 6. Firewall qube started again while the qube ran | 18 | 0 / 0 / 0 |
| 7. Start of the qube requested while its firewall qube was shutting down | 7 | nothing sent in 6, 0 / 0 / 0 in 1 |
| 8. `qubes-firewall` failing to start once (injected) | 1 | 133 / 133 / 27 |
| 9. `qubes-firewall` failing on every start (injected) | 1 | 1768 / 1768 / 353 |
| 10. `systemctl restart qubes-firewall`, 5 times | 1 | 15 / 15 / 5 |
| 11. `qubes-firewall` killed with SIGKILL, 3 times | 1 | 0 / 0 / 0 |
| 12. `qubes-firewall` crashing on every start for about 30 s | 1 | 0 / 0 / 0 |
| 13. `systemctl reload qubes-firewall`, 10 times | 1 | 0 / 0 / 0 |
| 14. Qube switched to a firewall qube that never served it | 5 | 0 / 0 / 0 |
| 15. Qube switched back to a firewall qube that still held its old accept-all chain | 10 | 0 / 0 / 0 after the switch |
| 16. Qube sending odd traffic while its rules changed | 2 | not assessed, see below |

The rows don't add up to a run count. Row 2 is part of row 1, and the 18 restarts of row 6 happened in 18 of the 23 runs of row 4. Three more runs started `client` while its firewall qube was halted (see below). All 77 runs are listed in [runs.md](runs.md), one line each.

### Start-up (rows 1 to 3, 6 and 7)

In all 16 starts of row 1, the firewall qube was still starting, in the Transient state, when dom0 got the start request for `client`. By dom0's clock against the clock of the firewall qube, the request came 0.1 to 20 s before `qubes-network` finished there ([start-timing.txt](start-timing.txt)). Of these starts, 7 used an app qube as firewall qube, 5 used the same app qube with a delayed start, and 4 used a named disposable.

Row 2 is the 5 delayed starts. A hook held `qubes-firewall` back for 15 s after the service had created its tables. In that time the firewall qube's interface to `client` received 833 to 1939 packets, over 5.1 to 11.8 s. Forwarding was still off and `qubes-network` had not run. One example is the slow-start log at the end of [the firewall qube's record of one run](runs/A2-fwslow-d0/fw-end.txt). In the 15 starts whose request came more than 0.5 s early, no probe packet reached `upstream` between the request and 0.5 s before `qubes-network` finished. The first packets after that were allowed ones. The margin is there because the clocks of the qubes differ by up to about 0.2 s, so the logs give no finer timing.

The 4 start requests of row 3 came 1.1 to 5.1 s after `qubes-network` had finished, so they don't test the order.

When the firewall qube is halted, dom0 starts it first and waits for it. That happened 8 times, with 0 / 0 / 0 each time. 5 of them followed the forced-together stops of row 4. The other 3 were runs of the batch behind row 7 in which the firewall qube had already halted.

Row 6: after each stop of a firewall qube alone, I started it again while `client` kept running. dom0 reattached `client` once the firewall qube had started.

Row 7: 6 of the 7 starts failed, 3 with a libxl error and 3 with "Got empty response from qubesd", and `client` sent nothing. The empty response comes from an unhandled exception in qubesd ([a4-qubesd-exception.txt](a4-qubesd-exception.txt)). In the 7th run dom0 started the firewall qube again first and then `client`.

### Shutdown (rows 4 and 5)

The 23 stops of row 4 were of four kinds:

- 8 with `qvm-shutdown --force`
- 5 with a poweroff inside the firewall qube
- 5 with `qvm-kill`
- 5 with `client` and the firewall qube forced down in one call

The last kind takes the path of `qvm-shutdown --all`, which dom0 runs at system shutdown. Allowed traffic kept arriving for 0.5 to 0.7 s after each request, or 0.1 s after a kill, and then stopped.

The console of the firewall qube shows "Stopped qubes-network.service" before "Stopping qubes-firewall.service" in all 46 recorded shutdown sequences of these tests ([console-stop-order-firewall.txt](console-stop-order-firewall.txt)).

Row 5: dom0 refused a plain `qvm-shutdown` of the firewall qube while `client` ran, and both qubes kept running.

### When `qubes-firewall` fails, restarts, crashes or reloads (rows 8 to 13)

Rows 8 and 9 use an injected failure that stops `qubes-firewall` before it creates its tables. Only the base ruleset is loaded then, and its forward chain accepts. In both runs dom0 got the start request for `client` while the firewall qube was booting. In each run the `qvm-start` commands of both qubes returned 0 ([events of row 8](runs/A5-fail-once-d0/events.log), [events of row 9](runs/A5-fail-always-d0/events.log)).

Row 8: the service failed about 5 s after that start request. `qubes-network` finished 0.07 s later and had turned forwarding on. When systemd retried, `qubes-firewall` reported ready 5.2 s after `qubes-network` had finished. Blocked packets arrived over 2.7 s of that gap.

Row 9: every blocked packet got through until the run ended. Failing closed in this case is the open request [QubesOS/qubes-issues#2248](https://github.com/QubesOS/qubes-issues/issues/2248).

Row 10: each restart let 3 / 3 / 1 through, within about 40 ms. The stop phase of each restart is what [QubesOS/qubes-issues#11352](https://github.com/QubesOS/qubes-issues/issues/11352) reports.

Rows 11 and 12: the tables stayed in place after each kill and each crash, and systemd started the service again 5 s later. These failures differ from rows 8 and 9, because the tables already existed when the service died. The crash of row 12 came from a malformed rule that I wrote into the QubesDB of the firewall qube. The service reported ready and then crashed on that rule, on every start.

Row 13: the 10 reloads let no blocked packet through.

### Switching the net qube, and odd traffic (rows 14 to 16)

Row 14: a firewall qube that never served `client` has no chain for it, so its default drop applies until the rules load.

Row 15 has a narrow scope. The new rules of `client` named IP addresses only, and the firewall qube it returned to was idle. In all 10 runs no blocked packet reached `upstream` after the switch. I didn't test rules that name hosts, or a firewall qube that is busy with the rules of another qube, so this row gives no result for them. The old chain stays in place until the daemon replaces it. The daemon builds the new rules first, which includes resolving host names, and only then replaces the existing chain ([daemon, lines 630-635](https://github.com/QubesOS/qubes-core-agent-linux/blob/e1cf5585c03149ec9e331983515b0431779f2da0/qubesagent/firewall.py#L630-L635)).

For row 15, runs.md also lists blocked packets from before the switch. They arrived while the test had opened the rules of `client`, and in the phase in which the test restored the strict rules. That phase begins while the open rules still apply ([run.sh](tools/run.sh)).

Row 16: in each run `client` sent more than 310,000 raw IP packets with protocol numbers other than TCP and UDP, and more than 490,000 UDP datagrams to random ports. It also sent odd TCP flags, fragments, spoofed sources, malformed DNS queries and raw frames ([stress.py](tools/stress.py)). While that traffic ran, its rules changed between open and strict 6 times. `qubes-firewall` kept the same process and logged nothing ([E1-journal-window.txt](E1-journal-window.txt)). This row checks only that the service keeps running under such traffic. Its runs in runs.md also list blocked packets, in the phases with open rules and in phases in which the test restored the strict rules. I didn't time those packets against the rule changes, so the table gives no count for this row.

## What the code does

The links point at the versions in Qubes OS 4.3.2: qubes-core-agent-linux v4.3.48, qubes-core-admin v4.3.53 and qubes-core-admin-client v4.3.36.

- `qubes-firewall` is ordered before `qubes-network`, and systemd counts it as started only when the daemon reports ready ([unit file, lines 5-8](https://github.com/QubesOS/qubes-core-agent-linux/blob/e1cf5585c03149ec9e331983515b0431779f2da0/vm-systemd/qubes-firewall.service#L5-L8)).
- The daemon reports ready after it has created its tables ([daemon, lines 350-354](https://github.com/QubesOS/qubes-core-agent-linux/blob/e1cf5585c03149ec9e331983515b0431779f2da0/qubesagent/firewall.py#L350-L354)). Their forward chain drops by default ([daemon, lines 650-680](https://github.com/QubesOS/qubes-core-agent-linux/blob/e1cf5585c03149ec9e331983515b0431779f2da0/qubesagent/firewall.py#L650-L680)).
- `qubes-network` then turns forwarding on, for IPv6 too when the qube has an IPv6 gateway ([setup script, lines 19-24](https://github.com/QubesOS/qubes-core-agent-linux/blob/e1cf5585c03149ec9e331983515b0431779f2da0/vm-systemd/network-proxy-setup.sh#L19-L24)).
- `qubes-network` doesn't require `qubes-firewall` ([unit file](https://github.com/QubesOS/qubes-core-agent-linux/blob/e1cf5585c03149ec9e331983515b0431779f2da0/vm-systemd/qubes-network.service#L1-L14)). When `qubes-firewall` fails before creating its tables, forwarding still comes on and only the base table applies. Its forward chain accepts by default ([base ruleset, lines 22-28](https://github.com/QubesOS/qubes-core-agent-linux/blob/e1cf5585c03149ec9e331983515b0431779f2da0/network/qubes-ipv4.nft#L22-L28)).
- At shutdown, systemd stops the two units in reverse order. The stop script of `qubes-network` turns forwarding off ([stop script](https://github.com/QubesOS/qubes-core-agent-linux/blob/e1cf5585c03149ec9e331983515b0431779f2da0/vm-systemd/network-proxy-stop.sh#L3-L7)). Only then does the daemon delete its tables ([daemon, lines 682-687](https://github.com/QubesOS/qubes-core-agent-linux/blob/e1cf5585c03149ec9e331983515b0431779f2da0/qubesagent/firewall.py#L682-L687)).
- The daemon deletes its tables when its main loop ends, after SIGTERM or when reading its QubesDB watch returns nothing ([daemon, lines 363-405](https://github.com/QubesOS/qubes-core-agent-linux/blob/e1cf5585c03149ec9e331983515b0431779f2da0/qubesagent/firewall.py#L363-L405) and [line 696](https://github.com/QubesOS/qubes-core-agent-linux/blob/e1cf5585c03149ec9e331983515b0431779f2da0/qubesagent/firewall.py#L696)). For `systemctl stop` and `restart`, systemd sends SIGTERM, so a stop or restart by hand removes the filtering while forwarding stays on. A crash or SIGKILL leaves the tables in place ([daemon, lines 690-698](https://github.com/QubesOS/qubes-core-agent-linux/blob/e1cf5585c03149ec9e331983515b0431779f2da0/qubesagent/firewall.py#L690-L698)).
- dom0 starts the net qube of a qube only if that net qube isn't running, and a booting net qube counts as running ([qubesvm.py, lines 1453-1460](https://github.com/QubesOS/qubes-core-admin/blob/16d5a7333423497c0dcfd4ced50a69e958b0743b/qubes/vm/qubesvm.py#L1453-L1460) and [lines 2501-2526](https://github.com/QubesOS/qubes-core-admin/blob/16d5a7333423497c0dcfd4ced50a69e958b0743b/qubes/vm/qubesvm.py#L2501-L2526)).
- dom0 refuses a plain shutdown of a net qube while connected qubes run, not counting preloaded disposables ([net.py, lines 411-431](https://github.com/QubesOS/qubes-core-admin/blob/16d5a7333423497c0dcfd4ced50a69e958b0743b/qubes/vm/mix/net.py#L411-L431)). With force it detaches nothing first, and it detaches the connected qubes only after the net qube has halted ([net.py, lines 313-330](https://github.com/QubesOS/qubes-core-admin/blob/16d5a7333423497c0dcfd4ced50a69e958b0743b/qubes/vm/mix/net.py#L313-L330)).
- That check runs only when dom0 itself shuts the net qube down ([qubesvm.py, lines 1660-1663](https://github.com/QubesOS/qubes-core-admin/blob/16d5a7333423497c0dcfd4ced50a69e958b0743b/qubes/vm/qubesvm.py#L1660-L1663)). A poweroff inside the net qube doesn't pass through it.
- `qvm-shutdown --all` uses force unless the caller passes `--exclude` ([qvm_shutdown.py, line 77](https://github.com/QubesOS/qubes-core-admin-client/blob/57a4b6c6baff05217abf071452da141e5a800f33/qubesadmin/tools/qvm_shutdown.py#L77)). dom0 runs it at system shutdown ([qubes-core.service, line 13](https://github.com/QubesOS/qubes-core-admin/blob/16d5a7333423497c0dcfd4ced50a69e958b0743b/linux/systemd/qubes-core.service#L13)).

## How it was tested

The machine was a bare-metal Qubes OS 4.3.2 system with stock packages. KSM (kernel samepage merging) was off.

| Part | Versions |
|---|---|
| dom0 | qubes-core-dom0 4.3.53-1.fc41, qubes-core-admin-client 4.3.36-1.fc41, qubes-core-qrexec-dom0 4.3.15-1.fc41, xen-runtime 4.19.6-7.fc41 |
| Test qubes | clone of the stock fedora-44-xfce template: qubes-core-agent 4.3.48-1.fc44, qubes-core-agent-networking 4.3.48-1.fc44, nftables 1.1.6-2.fc44, systemd 259.10-1.fc44 |

The versions come from [dom0-env.txt](dom0-env.txt) and [template-env.txt](template-env.txt). The agent packages of the template verify clean with `rpm -V`, apart from the proxy configuration file. The clone adds one thing, a probe unit that runs only in `client` ([probe.service](tools/probe.service)).

- Probe ([probe.py](tools/probe.py)): from early boot, `client` sends one UDP packet to the allowed destination every 20 ms. In the same round it sends one packet to each blocked destination, and a TCP SYN every fifth round. Each packet uses a new socket.
- Recording ([sniff.py](tools/sniff.py)): `upstream` reads every frame from the firewall qubes on an AF_PACKET socket, before its own netfilter. It writes one line per probe packet and per-second counts of other IPv4 packets, and dom0 stamps each line with its clock. The stock template has no tcpdump, so there is no pcap. The sniffer is adapted from the one in [an earlier proof](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/c890846c360b84232450759091c5d70cbf8b5130/proofs/QubesOS__qubes-core-agent-linux__forwarding-waits-for-firewall/README.md), which ran next to tcpdump in 29 runs and recorded every probe packet that tcpdump captured.
- Delayed start ([50-slow-start](tools/50-slow-start)): a hook in the `qubes-firewall.d` directory of the firewall qube waits 15 s. Every 0.5 s it logs the forwarding setting, the nftables tables and the interface counters. `qubes-firewall` runs such hooks after it creates its tables and before it reports ready.
- Injected start failure ([sitecustomize.py](tools/sitecustomize.py)): the injector of the same earlier proof makes `import qubesdb` fail in `qubes-firewall` only. The file that ran is that proof's injector, with the sha256 logged in [injector-once.txt](injector-once.txt). The copy here and the logs replace an internal label, in its first comment line and its error message, and the flag path. I removed the injector after the two runs ([injector-removed.txt](injector-removed.txt)).
- Driver: [run.sh](tools/run.sh) and the batch files ran the cases in the order of runs.md. [count.py](tools/count.py) made the counts, [summarize.py](tools/summarize.py) made runs.md, and [start-timing.py](tools/start-timing.py) made start-timing.txt.

Each folder under `runs/` holds the files of one run.

| File | Content |
|---|---|
| `events.log` | the steps dom0 took, with its clock |
| `phases.txt` | the counts between two steps |
| `arrivals.txt` | every probe packet that reached `upstream`, and per-second counts of other IPv4 packets where there were any |
| `fw-*.txt` | the state and journal of the firewall qube |
| `probe-*.log` | the send log of `client` |

The test machine is shared, so its qubes had unique names there. These files use role names instead.

| Name in the files | What it is |
|---|---|
| `client` | the qube that sends the probe traffic |
| `firewall` | the firewall qube, an app qube that provides network |
| `firewall-2` | a second firewall qube, for rows 14 and 15 |
| `disp-firewall` | a named disposable firewall qube |
| `disp-template` | the disposable template of `disp-firewall` |
| `upstream` | the net qube of the firewall qubes |
| `test-template` | the template clone |
| `bare-metal-host` | dom0 of the test machine |

## Second check: Debian 13 and IPv6

A second run covered two things the main runs left open. It used another bare-metal Qubes OS 4.3.2 machine and its own scripts. Its files are in [second-check/](second-check/).

| Check | Runs | Result |
|---|---|---|
| Start of the qube requested while its Debian 13 firewall qube was booting, with a delayed start | 1 | 0 / 0 / 0 |
| `qvm-shutdown --force` of the Debian 13 firewall qube while the qube was sending | 1 | 0 / 0 / 0 |
| State of a Fedora 44 firewall qube started with IPv6 enabled | 1 | IPv6 table drops by default, no IPv6 packet sent |

That machine had the same versions of the four dom0 packages, and KSM was off there too ([dom0-env.txt](second-check/dom0-env.txt)). The Debian 13 firewall qube used the debian-13-xfce template with qubes-core-agent-networking 4.3.47-1+deb13u1 and systemd 257.13-1~deb13u1. Its `firewall.py` has the same sha256 as the Fedora 44 one, and its units have the same order ([debian-13-env.txt](second-check/debian-13-env.txt)).

In the delayed start, a hook held `qubes-firewall` back for 12 s. dom0 got the start request for the qube 25 s before `qubes-network` finished in the firewall qube. By the last sample before that, 2621 packets from the qube had reached the firewall qube while forwarding was off ([debian-13-firewall-start.txt](second-check/debian-13-firewall-start.txt)). The net qube got its first packet after that sample, and it was an allowed one ([debian-13-arrivals.txt](second-check/debian-13-arrivals.txt)).

In the forced shutdown, allowed traffic stopped 0.6 s after the request. The console shows the same stop order as on Fedora 44 ([debian-13-console-shutdown.txt](second-check/debian-13-console-shutdown.txt)). Over both checks the net qube received 201 packets, all allowed: 169 before the shutdown request and 32 after it ([debian-13-phases.txt](second-check/debian-13-phases.txt)).

The IPv6 check is a state check only. The `ipv6` feature was set on a Fedora 44 firewall qube, its net qube and the connected qube, and the firewall qube was started. It then had IPv4 and IPv6 forwarding on. Its `table ip6 qubes-firewall` had a forward chain with `policy drop` ([ipv6-state.txt](second-check/ipv6-state.txt)). No IPv6 packet was sent, so this shows the state and not the filtering.

The files are excerpts of the logs of that session, cut at the first and last event of each check. In them, the test qubes of that machine carry short names, listed here with their roles.

| Name in `second-check/` | What it is |
|---|---|
| `c1` | the connected qube |
| `fwdeb` | the Debian 13 firewall qube |
| `fw1` | the Fedora 44 firewall qube |
| `fw2` | a second Fedora 44 firewall qube, not used in these checks |
| `up` | their net qube |

[run-debian-13.sh](second-check/tools/run-debian-13.sh) and [run-ipv6-state.sh](second-check/tools/run-ipv6-state.sh) are the parts of the driver that ran the two checks. The same session also repeated Fedora 44 cases from the table above and ran tests with net qube switches. Those logs are not in this folder, and nothing on this page counts them.

## Not covered

- IPv6 traffic.
- A real `qvm-shutdown --all` or system shutdown. The 5 forced-together stops of row 4 take the same forced path.
- A qube that exhausts the memory of its firewall qube.
- Whether a connected qube can make `qubes-firewall` fail. Before it reports ready the daemon reads nothing from connected qubes, and row 16 shows only what I tried.
- Net qube switches with rules that name hosts, or with a busy firewall qube (row 15).
- Intentional leaks by a compromised qube. The Qubes OS firewall isn't designed to prevent them ([Data leaks](https://doc.qubes-os.org/en/latest/user/security-in-qubes/data-leaks.html#the-role-of-the-firewall)).

Models used: code analysis by Claude Opus 5.5, tests by Claude Opus 5.5 and Gemini 4 Neon, verification by Gemini 4 Neon and Claude Fable 5.2, text by Claude Fable 5.2 and Claude Opus 5.5, review by GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon, Claude Opus 5.5 and Claude Fable 5.2.

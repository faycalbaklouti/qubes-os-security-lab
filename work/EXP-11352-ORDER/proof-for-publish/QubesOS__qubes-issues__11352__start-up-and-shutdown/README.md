# sys-firewall start-up and shutdown with connected qubes (Qubes OS 4.3.2)

This page backs the answer to ryrona2 on [QubesOS/qubes-issues#11352](https://github.com/QubesOS/qubes-issues/issues/11352): can a qube's traffic get past its firewall rules while sys-firewall starts up or shuts down?

dom0 doesn't guarantee either order. dom0 starts a qube while the net qube of that qube is still booting. A forced shutdown doesn't wait for the connected qubes, and neither do `qvm-shutdown --all` and a poweroff inside sys-firewall. The order of services inside sys-firewall holds instead. When `qubes-firewall` starts successfully, its tables exist before forwarding comes on. At shutdown, forwarding goes off before `qubes-firewall` deletes the tables. In the runs below, blocked traffic got through only in the two runs where I made `qubes-firewall` fail at start, and when I restarted it by hand.

## Results

A qube named `client` sends through a firewall qube set up like sys-firewall. `upstream`, the net qube of the firewall qube, records every packet that gets through. The rules of `client` allow one UDP destination and drop the rest. The counts are packets to blocked destinations that got through: UDP to 198.51.100.77 / UDP to 198.51.100.78 / TCP SYN to 198.51.100.77:80.

| Case | Runs | Blocked packets that got through | What the run shows |
|---|---|---|---|
| Starts of a qube while its firewall qube was booting | 16 | 0 / 0 / 0 | 7 with an app qube as firewall qube, 4 with a named disposable, and 5 with the firewall qube's start stretched to 15 s (below). dom0 started the qube without waiting for the firewall qube. Each start request came 0.1-20 s before `qubes-network` finished in the firewall qube ([start-timing.txt](start-timing.txt)). |
| of which the qube was sending before forwarding came on | 5 | 0 / 0 / 0 | In each, the firewall qube's interface to the client received 833-1939 packets over 5.1-11.8 s while `ip_forward` was 0 and `qubes-network` had not run ([`runs/A2-fwslow-d0/fw-end.txt`](runs/A2-fwslow-d0/fw-end.txt), "slow-start log"). |
| Starts of a qube 1-5 s after its firewall qube had finished starting | 4 | 0 / 0 / 0 | 3 with an app qube as firewall qube and 1 with a named disposable. The first line of each events.log gives the planned delay. In each, `qubes-network` had finished in the firewall qube 1.1-5.1 s before dom0 got the start request of the qube ([start-timing.txt](start-timing.txt)). |
| Forced shutdowns, poweroffs and kills of the firewall qube while the qube was connected and sending | 23 | 0 / 0 / 0 | 8 `qvm-shutdown --force`, 5 poweroffs from inside the firewall qube, 5 `qvm-kill`, 5 with the qube and its firewall qube forced in one call, as `qvm-shutdown --all` does. Allowed traffic flowed for 0.5-0.7 s after each shutdown request (0.1 s after a kill), then stopped. |
| Plain `qvm-shutdown` of the firewall qube with the qube running | 1 | refused | `qvm-shutdown` failed and both qubes kept running. |
| Firewall qube started again with the qube running | 18 | 0 / 0 / 0 | dom0 reattached the qube once the firewall qube had started. |
| A qube started while its firewall qube was shutting down | 7 | 0 / 0 / 0 | 6 starts failed (a libxl error, or "Got empty response from qubesd") and the qube sent nothing; in 1, dom0 started the firewall qube again first, then the qube. |
| `qubes-firewall` failing to start once (injected) | 1 | 133 / 133 / 27 | Forwarding came on 0.07 s after the failure and the restarted service created its tables 5.2 s later; the qube was sending for the last 2.8 s of that. |
| `qubes-firewall` failing on every start (injected) | 1 | 1768 / 1768 / 353 | Every blocked packet got through ([#2248](https://github.com/QubesOS/qubes-issues/issues/2248)). |
| `systemctl restart qubes-firewall`, 5 times | 1 | 15 / 15 / 5 | 3 / 3 / 1 per restart: the case this issue is about. |
| `qubes-firewall` killed with SIGKILL, 3 times | 1 | 0 / 0 / 0 | The tables stayed until systemd restarted the service 5 s later. |
| `qubes-firewall` crashing with a Python exception on every start for 30 s | 1 | 0 / 0 / 0 | The tables stayed. |
| `systemctl reload qubes-firewall`, 10 times | 1 | 0 / 0 / 0 | |
| Netvm of the running qube changed to a firewall qube that never served it | 5 | 0 / 0 / 0 | |
| Netvm changed back to a firewall qube that still held the qube's old accept-all chain | 10 | 0 / 0 / 0 after the change | The new rules loaded before the reattached qube's traffic flowed. |
| The qube sending odd traffic while its rules changed | 2 | (not a leak test) | `qubes-firewall` kept running and logged nothing (below). |

One line per run: [runs.md](runs.md). Each run folder holds these files:

- events.log: the steps dom0 took, with its clock.
- phases.txt: the counts between two steps.
- arrivals.txt: every probe packet that reached `upstream`.
- fw-*.txt: the state and journal of the firewall qube.
- probe-*.log: the send log of `client`.

In the netvm-change-back and odd-traffic runs, runs.md also shows packets to blocked destinations. Those runs opened the rules of `client` on purpose. During rule rewrites, `qvm-firewall reset` also allowed everything for a moment.

## What the code does

Code at the versions in Qubes OS 4.3.2: qubes-core-agent-linux v4.3.48, qubes-core-admin v4.3.53, qubes-core-admin-client v4.3.36.

- Inside sys-firewall, forwarding stays off until `qubes-network` turns it on ([setup script, line 19](https://github.com/QubesOS/qubes-core-agent-linux/blob/e1cf5585c03149ec9e331983515b0431779f2da0/vm-systemd/network-proxy-setup.sh#L19)).
- `qubes-network` starts only after `qubes-firewall` has finished starting ([unit file, lines 5-8](https://github.com/QubesOS/qubes-core-agent-linux/blob/e1cf5585c03149ec9e331983515b0431779f2da0/vm-systemd/qubes-firewall.service#L5-L8)). A successful start creates the drop-by-default tables before the daemon reports ready ([daemon, lines 350-354](https://github.com/QubesOS/qubes-core-agent-linux/blob/e1cf5585c03149ec9e331983515b0431779f2da0/qubesagent/firewall.py#L350-L354)).
- `qubes-network` doesn't require that start to succeed ([its unit file](https://github.com/QubesOS/qubes-core-agent-linux/blob/e1cf5585c03149ec9e331983515b0431779f2da0/vm-systemd/qubes-network.service#L1-L11)). After a failed start it still turns forwarding on, and only the base table applies. Its forward chain accepts by default ([base ruleset, lines 22-28](https://github.com/QubesOS/qubes-core-agent-linux/blob/e1cf5585c03149ec9e331983515b0431779f2da0/network/qubes-ipv4.nft#L22-L28)).
- At shutdown, systemd stops `qubes-network` first. Its stop script turns forwarding off ([stop script](https://github.com/QubesOS/qubes-core-agent-linux/blob/e1cf5585c03149ec9e331983515b0431779f2da0/vm-systemd/network-proxy-stop.sh#L3-L7)). Only then does the daemon delete its tables ([daemon, lines 682-687](https://github.com/QubesOS/qubes-core-agent-linux/blob/e1cf5585c03149ec9e331983515b0431779f2da0/qubesagent/firewall.py#L682-L687)).
- The firewall qube's console showed "Stopped qubes-network.service" before "Stopping qubes-firewall.service" in all 46 shutdowns during these tests ([console extract](console-stop-order-firewall.txt)).
- The daemon deletes its tables only after SIGTERM ([daemon, line 405](https://github.com/QubesOS/qubes-core-agent-linux/blob/e1cf5585c03149ec9e331983515b0431779f2da0/qubesagent/firewall.py#L405)). So a stop or restart by hand turns filtering off while forwarding stays on, until the daemon runs again. A crash leaves the tables in place ([daemon, lines 690-698](https://github.com/QubesOS/qubes-core-agent-linux/blob/e1cf5585c03149ec9e331983515b0431779f2da0/qubesagent/firewall.py#L690-L698)).
- dom0 starts a net qube for a qube only if the net qube isn't running, and a booting net qube counts as running ([qubesvm.py, lines 1453-1460](https://github.com/QubesOS/qubes-core-admin/blob/16d5a7333423497c0dcfd4ced50a69e958b0743b/qubes/vm/qubesvm.py#L1453-L1460)).
- dom0 writes a qube's rules into its net qube before it creates the interface ([net.py, lines 767-775](https://github.com/QubesOS/qubes-core-admin/blob/16d5a7333423497c0dcfd4ced50a69e958b0743b/qubes/vm/mix/net.py#L767-L775)).
- dom0 refuses a plain shutdown of a net qube while connected qubes run, not counting preloaded disposables ([net.py, lines 411-431](https://github.com/QubesOS/qubes-core-admin/blob/16d5a7333423497c0dcfd4ced50a69e958b0743b/qubes/vm/mix/net.py#L411-L431)). With force, dom0 detaches nothing first.
- `qvm-shutdown --all` uses force unless the caller passes `--exclude` ([qvm_shutdown.py, line 77](https://github.com/QubesOS/qubes-core-admin-client/blob/57a4b6c6baff05217abf071452da141e5a800f33/qubesadmin/tools/qvm_shutdown.py#L77)). dom0 runs it at system shutdown ([qubes-core.service, line 13](https://github.com/QubesOS/qubes-core-admin/blob/16d5a7333423497c0dcfd4ced50a69e958b0743b/linux/systemd/qubes-core.service#L13)).

## How it was tested

- Machine: bare-metal Qubes OS 4.3.2 with KSM off. dom0 had qubes-core-dom0 4.3.53-1.fc41, qubes-core-admin-client 4.3.36-1.fc41, qubes-core-qrexec-dom0 4.3.15-1.fc41 and xen-runtime 4.19.6-7.fc41 ([dom0-env.txt](dom0-env.txt)).
- Qubes: every test qube used a clone of the stock fedora-44-xfce template. The clone has qubes-core-agent 4.3.48-1.fc44, nftables 1.1.6-2.fc44 and systemd 259.10-1.fc44. Its agent packages verify clean with `rpm -V`, apart from the proxy config file ([template-env.txt](template-env.txt)). The only addition is a probe unit, which runs only in `client` ([probe.service](tools/probe.service)).
- Probe ([probe.py](tools/probe.py)): from early boot, `client` sends one UDP packet to the allowed destination every 20 ms. The probe also sends one packet to each blocked destination in the same round, and a TCP SYN every fifth round. Each packet uses a new socket, so the firewall qube judges every packet by its rules, not as part of an existing connection.
- Recording ([sniff.py](tools/sniff.py)): `upstream` reads every frame from the firewall qubes on an AF_PACKET socket, before its own netfilter. dom0 adds its clock to each line. The stock template has no tcpdump, so there is no pcap. The sniffer is the one from [an earlier proof](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/c890846c360b84232450759091c5d70cbf8b5130/proofs/QubesOS__qubes-core-agent-linux__forwarding-waits-for-firewall/README.md), with counts of other traffic added for the stress runs. In that proof it ran next to tcpdump in 29 runs, and it recorded every packet that tcpdump captured.
- Stretched start: in 5 runs, `firewall` had a hook in its qubes-firewall.d directory ([50-slow-start](tools/50-slow-start)). The hook waits 15 s and logs the forwarding switch, the nftables tables and the interface counters every 0.5 s. `qubes-firewall` runs such hooks after it creates its tables and before it reports ready.
- Injected start failure: a sitecustomize.py from [the same earlier proof](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/c890846c360b84232450759091c5d70cbf8b5130/proofs/QubesOS__qubes-core-agent-linux__forwarding-waits-for-firewall/README.md) makes `import qubesdb` fail in `qubes-firewall` only ([sitecustomize.py](tools/sitecustomize.py)). I removed it after the two runs ([injector-removed.txt](injector-removed.txt)).
- Odd traffic, 2 runs ([stress.py](tools/stress.py)): per run, `client` sent about 311,000 raw IP packets over every protocol number and 490,000 UDP flows. `client` also sent odd TCP flags, fragments, spoofed sources, malformed DNS queries and raw IPv6, ARP and unknown frames. Meanwhile its rules switched between open and strict 7 times, and each switch makes the daemon read the connection-tracking entries of `client`. `qubes-firewall` kept the same process and logged nothing in that time ([E1-journal-window.txt](E1-journal-window.txt)).
- Driver: [run.sh](tools/run.sh) and the batch files ran the cases in the order shown in [runs.md](runs.md). [count.py](tools/count.py) made the counts, [summarize.py](tools/summarize.py) the table in runs.md, and [start-timing.py](tools/start-timing.py) the start times.

## Not covered

IPv6: the qubes had no IPv6 addresses, and the code turns IPv6 forwarding on and off together with IPv4. A real `qvm-shutdown --all` or system shutdown: other tests use the same machine, so the runs forced a qube and its firewall qube in one call instead, the path `--all` takes. A Debian template. A qube exhausting the memory of its firewall qube. The stress runs show only what I tried, not that no connected qube can make `qubes-firewall` fail.

Role names for the qubes and files on this page: [NAMES.md](NAMES.md).

Models used: code analysis, tests and this page by Claude Opus 5.5, review of this page and of the reply that links here by GPT 6.3 Astra, Gemini 4 Neon and Claude Fable 5.2.

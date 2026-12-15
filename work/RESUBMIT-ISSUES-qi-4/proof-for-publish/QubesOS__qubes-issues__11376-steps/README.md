# qubes-issues#11376: the steps of the issue, run as written

A client qube keeps sending DNS queries from an open socket to the old DNS server after its net qube switches servers. This folder holds one run of the steps from [QubesOS/qubes-issues#11376](https://github.com/QubesOS/qubes-issues/issues/11376) on stock Qubes OS 4.3.2, made on 15 Dec 2026.

## Result

| After | Rule for UDP to port 53 of `10.139.1.1` | Tracked connection from the socket in `client` |
|---|---|---|
| step 2, first server | `dnat to 192.0.2.53` | not listed; the client starts in step 3 |
| step 4, second server | `dnat to 198.51.100.53` | still to `192.0.2.53` |
| step 5, no server | `drop` | still to `192.0.2.53` |

Nothing answers at either server address in this test, so the tracked connection stays `[UNREPLIED]`. Its reply direction, `src=192.0.2.53`, shows where `netqube` sends the packets.

## What ran

The commands are the ones in the issue, run as the dom0 user in the order of `steps.txt`. `runsteps.sh` prints each command and then runs it. Step 3 runs in the background during steps 4 and 5.

Step 2 empties `/etc/resolv.conf` in `netqube`. In a qube with a net qube, that file lists the Qubes DNS addresses, and systemd-resolved reports them as global servers. `dns-source.txt` shows this for `sys-firewall` on the same system. `qubes-setup-dnat-to-ns` uses the global servers when there are any ([source](https://github.com/QubesOS/qubes-core-agent-linux/blob/573c5c057134b6966c2d507e671d7f55dfbd5e1b/network/qubes-setup-dnat-to-ns#L78-L82)), so without step 2 the server set on `eth0` wouldn't be used.

The log marks the lines that are not part of the steps. One setup line sets the qrexec timeout of the new qubes. One check at the end shows the package versions and the DNS servers left in `netqube`.

## Environment

- Qubes OS 4.3.2 (R4.3) in a virtual machine under KVM, used only by these tests. Memory merging (KSM) is on in the host. Nothing here depends on memory or fine timing.
- dom0: `qubes-core-dom0` 4.3.53-1.fc41, Xen 4.19.6.
- The two test qubes: new AppVMs on the default template `fedora-44-xfce`. The net qube of `netqube` is `sys-firewall`. Its packages include `qubes-core-agent-networking` 4.3.48-1.fc44 and conntrack-tools 1.4.9-2.fc44.

## Not covered

- DNS answers: nothing listens at the two server addresses. The live test of the fix used two stand-in servers and counted the queries at each ([proof](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/45bb8ffe83c50a19f3171df1a3eb1cefc30ea542/proofs/QubesOS__qubes-core-agent-linux__711/README.md)).
- A DNS change made by NetworkManager itself: the steps set the server with `resolvectl` and run `qubes-setup-dnat-to-ns` by hand.
- TCP, IPv6 DNS servers, and the fix, [QubesOS/qubes-core-agent-linux#711](https://github.com/QubesOS/qubes-core-agent-linux/pull/711).

## Files

- `steps.txt`: the commands as in the issue, plus the setup and check lines, which start with `#!`.
- `runsteps.sh`: the runner.
- `run.log`: the commands and their output.
- `dns-source.txt`: the DNS servers of `sys-firewall` on the same system.

Models used: finding by unknown, verification by Claude Opus 5.5, text by Claude Opus 5.5.

Written with AI assistance.

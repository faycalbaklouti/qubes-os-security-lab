# qubes-issues#11376: the steps, run on 15 Dec 2026

A client qube keeps one DNS socket open. After the DNS server of its net qube changes, or goes away, the conntrack entry of that socket still points to the old server. This folder holds one run of the steps of [QubesOS/qubes-issues#11376](https://github.com/QubesOS/qubes-issues/issues/11376) as written, in dom0 of a Qubes OS 4.3.2 test install.

## Result

| After | Rule for UDP to port 53 of `10.139.1.1` | Conntrack entry of the socket in `client` |
|---|---|---|
| step 4, second server | `dnat to 198.51.100.53` | still `src=192.0.2.53` in the reply direction |
| step 5, no server | `drop` | still `src=192.0.2.53` in the reply direction |

Nothing answers at either address in this run, so the entry stays `[UNREPLIED]`. Its reply direction shows where `netqube` sends the packets. The fix's own test record used stand-in servers at both addresses and counted the queries that reached each one: [QubesOS/qubes-core-agent-linux#711 proof](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/45bb8ffe83c50a19f3171df1a3eb1cefc30ea542/proofs/QubesOS__qubes-core-agent-linux__711/README.md).

## What ran

The commands of the issue ran as the dom0 user, in the order of `steps.txt`. `runsteps.sh` prints each command and then runs it. Step 3 runs in the background during steps 4 and 5.

Step 2 empties `/etc/resolv.conf` in `netqube`. In a qube that has a net qube, that file lists the Qubes DNS addresses, and systemd-resolved reports them as global servers (`dns-source.txt` shows this for `sys-firewall`). `qubes-setup-dnat-to-ns` prefers the global servers, so without step 2 the script would ignore the server set on `eth0`.

The log marks two lines that aren't part of the steps: a setup line that raises the qrexec timeout of the new qubes, and a check that prints the package versions.

## Environment

- Qubes OS 4.3.2 (R4.3) in a virtual machine under KVM, used only for tests. KSM is on in the host. Nothing here depends on memory or timing.
- dom0: `qubes-core-dom0` 4.3.53-1.fc41, Xen 4.19.6.
- The test qubes are new AppVMs on the default template `fedora-44-xfce`, with `qubes-core-agent-networking` 4.3.48-1.fc44 and conntrack-tools 1.4.9-2.fc44. The net qube of `netqube` is `sys-firewall`.

## Not covered

- DNS answers: nothing listens at the two addresses.
- TCP, IPv6 DNS servers, and a DNS change made by NetworkManager itself (the steps use `resolvectl`).
- The fix, which has its own record linked above.

## Files

- `steps.txt`: the commands, plus the setup and check lines, which start with `#!`.
- `runsteps.sh`: the runner.
- `run.log`: the commands and their output.
- `dns-source.txt`: the DNS servers of `sys-firewall` on the same system.

Written with AI assistance: AI models ran these steps on a Qubes OS 4.3.2 test install and wrote this page, and nobody checked it by hand.

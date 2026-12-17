# Whonix/whonix-firewall#23 (revision): end-to-end test

When a restart of the firewall service fails on a running Whonix-Gateway, the lockdown first deletes the loaded
ruleset and only then adds the drop policies. For a moment, packets from the gateway itself leave unfiltered. With this
revision the lockdown is one nft transaction, and no test packet left the gateway in any failed restart.

PR: [Whonix/whonix-firewall#23](https://github.com/Whonix/whonix-firewall/pull/23). Base: master `919cbd69` (tag
`19.6-1`). Revision: one commit on master, tree `28203c6d62efe57b09f92cc8996d21f37d14c3cc`. The user report is
[forum topic 23583](https://forums.whonix.org/t/23583).

## Result

Failed restarts on a throwaway Whonix-Gateway 18 that was connected to Tor, with a Whonix-Workstation 18 behind it. A
process of `user` on the gateway sent UDP datagrams and TCP SYNs to 192.0.2.0/24, a block that is never routed on the
Internet. A typo in `50_user.conf` made each restart fail. Captures ran on the gateway's link in sys-firewall and on
the uplink in sys-net.

| run | failed restarts | nft transactions in the lockdown | time with no output filter | probe packets from the gateway on the uplink |
|---|---|---|---|---|
| stock 3:19.6-1 | 2 | 7, 7 | 450, 81 ms | 80, 37 |
| this revision | 3 | 1, 1, 1 | none | 0, 0, 0 |
| stock again | 2 | 7, 7 | 93, 87 ms | 47, 39 |

In every run the restart after fixing the typo loaded the firewall, and pages loaded over Tor from the gateway and from
the workstation. Probes from the workstation never left the gateway. Every probe packet in the captures came from the
address of the gateway (`10.137.0.23`).

Stock, first trial (`logs/1-stock.log`):

```text
window with no output filter: 450.1 ms (delete table inet filter -> add chain inet filter output, 5 transactions apart)
--- generations (one per nft transaction) during the restart: 7
--- probe packets that left test-gw (dst 192.0.2.0/24): 80
first 1797350104.632945 last 1797350105.106151 span 473.2 ms; udp 60, tcp 20; by source: 10.137.0.23=80
sys-net uplink (eth0): probe packets seen: 80
```

This revision, first trial (`logs/2-revision.log`):

```text
'delete table inet filter' and 'add chain inet filter output' are in the same nft transaction: no time without an output filter
--- generations (one per nft transaction) during the restart: 1
--- probe packets that left test-gw (dst 192.0.2.0/24): 0
sys-net uplink (eth0): probe packets seen: 0
```

## Boot with the typo in place

The lockdown also runs at boot when the firewall doesn't load. A clone of the gateway template got the revision's build,
and the test gateway booted from it with the typo in `50_user.conf`. A capture in sys-firewall ran from before the
start (`logs/4-boot-with-typo.log`):

```text
whonix-firewall.service: failed
/run/anon-firewall/failed.status
sys-firewall: /run/kit/G4-boot-pr23-boot.pcap 24 bytes, 0 frames in total
IP packets sent by the gateway (src 10.137.0.23): 0
```

The ruleset afterwards had the three chains with policy drop. After the typo was fixed, the firewall loaded and a page
loaded over Tor. The same capture, started again then, saw 31 IP packets from the gateway within a few seconds, so it
wasn't blind.

## The function on its own

`enable-firewall` ran in a network namespace of a Debian 13 container with nftables 1.1.3. A generated Whonix-Gateway
ruleset was loaded first. The log is `logs/function-arms.log`.

| tree | nft transactions | ruleset afterwards |
|---|---|---|
| master | 7 | 3 chains with policy drop |
| this revision | 1 | the same 3 chains |
| this revision with the script reverted | 7 | the same 3 chains |
| this revision, `nft` stand-in that refuses `--file` | 7 (the commands one by one) | the same 3 chains |
| this revision, nothing loaded first (as at boot) | 1 | the same 3 chains |

A real `nft` accepts the transaction, so the fallback path was checked only with the stand-in.

## Build

`dpkg-buildpackage -b -us -uc` in a Debian 13 container (debhelper 13.24.2, dpkg 1.22.22; `build/`). The build of
master has the same files as the official `whonix-firewall_19.6-1_all.deb` from deb.whonix.org (trixie-developers,
sha256 `d6ecafca13a0a43f...`). The revision's build differs from it only in `/usr/libexec/whonix-firewall/enable-firewall`
(sha256 `a1109e88c385a261...`).

## Environment

- Qubes OS 4.3.2 as a KVM guest: `qubes-core-dom0` 4.3.53, Xen 4.19.6, dom0 kernel 6.18.66-2. KSM was on at the
  outer host and off in dom0. The gap lengths are timing numbers from this setup and will differ on real hardware.
  Whether probe packets leave doesn't depend on them.
- AppVMs of the installed `whonix-gateway-18` and `whonix-workstation-18` templates (Debian 13.5, VM kernel 6.18.66-2,
  nftables 1.1.3-1, helper-scripts 3:52.6-1, tor <version>). The gateway under test sat behind sys-firewall, and the
  workstation used it as its net qube. Each build went into the running gateway with `dpkg -i`, followed by a restart
  of the service. The templates stayed unchanged.
- IP forwarding was off on the gateway (`net.ipv4.ip_forward = 0`, `net.ipv6.conf.all.forwarding = 0`).
- In the published logs, `test-gw` is the gateway under test and `test-ws` the workstation. The capture scripts
  labelled the gateway `sys-whonix`, and those labels read `test-gw` here too.
- A restart that fails took 8 to 336 s here, because another test system shared the host. That time goes to building
  and checking the new ruleset before the lockdown runs.

## Not covered

- Non-Qubes-Whonix gateways (KVM, VirtualBox), the host firewall, and a gateway with IPv6 enabled.
- Connections to the gateway from outside during the gap. The input chain is gone for that time too.

## Files

- `logs/1-stock.log`: the stock trials.
- `logs/2-revision.log`: the trials with this revision.
- `logs/3-reverted.log`: the trials with the stock build installed again.
- `logs/2-revision-install.log` and `logs/3-reverted-install.log`: the package swaps.
- `logs/4-boot-with-typo.log`: the boot check.
- `logs/traces/`: the nft monitor trace and the captures (probe packets on the gateway's link, on the uplink) of each trial.
- `logs/4-boot-first-attempt-capture-not-started.log`: a first boot check whose capture never started, because of a
  quoting mistake in the capture script. That run shows nothing either way. The check above is the run with the script
  fixed. The same mistake left the "everything test-gw sent" summary empty in the trial logs. The probe counts don't
  use that summary.
- `logs/function-arms.log`: the function on its own.
- `scripts/`: the dom0 scripts and the kit that ran in the qubes.
- `build/`: the build script, the container file, the file checksums and the nft stand-in.

Models used: finding by Gemini 4 Neon, verification by Claude Fable 5.2 and Claude Opus 5.5, patch by Claude Opus 5.5, review by GPT 6.3 Astra and Gemini 4 Neon, text by Claude Opus 5.5.

Written with AI assistance.

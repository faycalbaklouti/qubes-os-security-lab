# whonix-firewall: a failed service restart leaves the gateway unfiltered for a moment

If the firewall service fails to restart on a running Whonix-Gateway, for example after a configuration typo, it locks the gateway down. The lockdown runs nine separate `nft` commands. The fourth
one deletes the ruleset that was loaded, and the drop policies only arrive with the last three. In between the
gateway filters nothing. On a Qubes-Whonix 18 gateway that lasted between 0.1 and 0.5 s, and test packets from a
process on the gateway reached the uplink in the clear. With the fix the same statements go in as one `nft`
transaction and no test packet leaves.

This is not a new report. A user described it on the Whonix forum in September 2026
([topic 23583](https://forums.whonix.org/t/23583)), and a Whonix developer agreed there that an atomic swap is the
better option when a firewall is already loaded. This record adds measurements and a tested patch.

The impact is low. Only traffic that starts on the gateway itself is exposed, and a default gateway sent none in 18
minutes of use. Workstation traffic never left the gateway in any run. It also takes a failed restart to get there.
No security impact beyond that was demonstrated.

The patch was sent as Whonix/whonix-firewall#23 on 13 Dec 2026. The pull request is open on 18 Dec, and its
description now links [a later test of the revised commit](../Whonix__whonix-firewall__23-one-transaction/README.md).
This test used the original patch in a 3:19.5-1 package.

## Result

Three failed restarts per package on a Tor-connected gateway. A process of `user` (uid 1000) on the
gateway keeps sending UDP datagrams and TCP SYNs to 192.0.2.0/24, a block that is never routed on the Internet. The
firewall rejects them while it is loaded. They are counted on the gateway's link in sys-firewall and again on the
uplink NIC in sys-net.

3:18.9-1 is the package in the Qubes OS 4.3.2 template, and 3:19.5-1 the one in the stable repository.

| | 3:18.9-1, shipped | 3:19.5-1, stable | 3:19.5-1 + fix |
|---|---|---|---|
| Test packets from the gateway seen on the sys-net uplink | 57, 50, 60 | 59, 95, 62 | 0, 0, 0 |
| Time with no output filter (`nft monitor` timestamps) | 150, 109, 125 ms | 456, 508, 129 ms | none: one transaction |
| `nft` transactions the lockdown takes | 7 | 7 | 1 |
| Test packets from the workstation that left the gateway | 0 | 0 | 0 |
| Ruleset after the failed restart | 3 chains with policy drop | 3 chains with policy drop | the same 3 chains |
| Restart after the typo is fixed, then a fetch through Tor from the workstation | works, 3 of 3 | works, 3 of 3 | works, 3 of 3 |

Other checks on the stable package and on the fix:

| Check | 3:19.5-1 | 3:19.5-1 + fix |
|---|---|---|
| No restart at all, same probes | 0 packets left | 0 packets left |
| The same typo applied with `whonix_firewall` directly, as the menu entry "Reload Whonix Firewall" does | load fails, the old ruleset stays, no lockdown, 0 packets left | the same |
| Gateway booted with the typo in place | service failed, 3 drop chains, 0 packets from the gateway | the same: service failed, 3 drop chains, 0 packets from the gateway |
| Normal boot | firewall loaded at boot and again after the time sync, Tor at 100% | the same |
| `firewall_lockdown()` called on its own, in a separate network namespace with a ruleset loaded | 131 to 147 ms, 7 transactions | 30 to 72 ms, 1 transaction |
| The same call with an `nft` stand-in that refuses `--file` | (179 to 183 ms, 7 transactions) | the old commands run: 203 to 230 ms, 7 transactions, same 3 drop chains |

Before, 3:19.5-1, third failed restart (`stable-19.5-1/failing-restart/run.log`):

```text
1797125876.422826 delete table inet nat
1797125876.439862 delete table inet filter
1797125876.480494 add table inet nat
1797125876.499520 add table inet filter
1797125876.514503 add chain inet filter input { type filter hook input priority filter; policy drop; }
1797125876.551508 add chain inet filter forward { type filter hook forward priority filter; policy drop; }
1797125876.569046 add chain inet filter output { type filter hook output priority filter; policy drop; }
window with no output filter: 129.2 ms (delete table inet filter -> add chain inet filter output)
--- generations (one per nft transaction) during the restart: 7
--- probe packets that left sys-whonix (dst 192.0.2.0/24): 62
first 1797125876.700341 last 1797125876.844618 span 144.3 ms; udp 50, tcp 12; by source: 10.137.0.10=62
sys-net uplink (eth0): probe packets seen: 62
```

After, 3:19.5-1 + fix, first failed restart (`fix-19.5-1/failing-restart/run.log`):

```text
1797126951.016784 delete table inet nat
1797126951.022611 delete table inet filter
1797126951.022612 add table inet nat
1797126951.023483 add table inet filter
1797126951.023588 add chain inet filter input { type filter hook input priority filter; policy drop; }
1797126951.023619 add chain inet filter forward { type filter hook forward priority filter; policy drop; }
1797126951.023646 add chain inet filter output { type filter hook output priority filter; policy drop; }
'delete table inet filter' and 'add chain inet filter output' are in the same nft transaction: no time without an output filter
--- generations (one per nft transaction) during the restart: 1
1797126951.023680 # new generation 13 by process 4297 (nft)
--- probe packets that left sys-whonix (dst 192.0.2.0/24): 0
sys-net uplink (eth0): probe packets seen: 0
```

The timestamps are taken when `nft monitor` prints an event, a few milliseconds after the kernel applied it. In the
after block all seven events belong to one transaction, and the kernel applies it at once.

The boot capture is not blind: started again after the recovery, the same capture command saw 84 packets from the
gateway within a few seconds (`fix-19.5-1/boot-with-typo/boot-lockdown.log`). On the stable package one fetch from
the gateway itself returned nothing within 60 s after the third recovery. The fetch from the workstation right
after it worked.

## What is exposed and what is not

- Exposed: packets that a process on the gateway sends and that the loaded firewall would reject. In the test that
  is the uid 1000 probe. Each of its `sendto()` calls fails with `EPERM` except during the gap
  (43 to 67 UDP datagrams per failed restart on 3:19.5-1, none with the fix).
- A default gateway has no such traffic. On the shipped gateway the last rule of the output chain, the reject rule,
  had counted 0 packets 18 minutes after a reload, while the gateway served a template update through its updates
  proxy (`shipped-18.9-1/idle-reject-counter.log`).
- Not exposed: workstation traffic. IP forwarding is off on the gateway (`net.ipv4.ip_forward = 0`,
  `net.ipv6.conf.all.forwarding = 0`). The workstation's own UDP probes fail locally with `EPERM`. Its TCP SYNs reach the vif of the gateway (3,085 to 4,872 per failed restart), and none of them left the gateway: every probe packet in the captures has the source address of the gateway.
- Only the service path locks down. `whonix_firewall` run directly keeps the old ruleset when the new one does not
  load. At boot the lockdown runs before the network is configured, and the gateway sent no IP packet.

Until a fix is released, reload the firewall after a configuration change with the menu entry or
`sudo whonix_firewall` rather than `systemctl restart whonix-firewall`.

## Environment

Evidence tier: live, end to end. A real Whonix-Gateway 18 qube, `sys-whonix`, and a Whonix-Workstation 18 qube, `anon-whonix`, on Qubes OS 4.3.2, connected to the real Tor network, real packages, packet captures in sys-firewall
and sys-net. The fallback path of the fix was exercised at function level only (see below).

- Qubes OS 4.3.2 nested under KVM (6 vCPUs, 14 GiB): `qubes-core-dom0 4.3.53`, Xen 4.19.6, dom0 kernel
  6.18.64-1, dom0 boot_id `07079abe-d80c-4fdd-bd81-e60d4dc8d213`. KSM was on at the KVM host. The gap lengths are
  timing numbers from a nested system and will differ on real hardware, and the packet counts depend on the probe
  rate. Whether packets leave or not depends on neither.
- Chain: `sys-net` with the uplink `eth0`, then `sys-firewall`, then `sys-whonix` at 10.137.0.10, then `anon-whonix` at 10.137.0.12.
- Shipped run: templates as installed by the Qubes OS 4.3.2 installer, `whonix-firewall 3:18.9-1`.
- Stable run: the gateway template updated with `qubes-vm-update` on 13 Dec 2026: `whonix-firewall 3:19.5-1`,
  `qubes-whonix 1:25.7-1`, `helper-scripts 3:55.4-1`, `tor 0.4.9.15-0+deb13u1`, `nftables 1.1.3-1`.
  `enable-firewall` sha256 `0ba0d20160d15c54...`.
- Fix run: `whonix-firewall_19.5-1+expu15fix2_all.deb` (sha256 `3abf81e228943b44...`) installed into the template
  with `dpkg -i`, `dpkg --verify` clean, gateway restarted from the template. `enable-firewall` sha256
  `cdcbf394165df479...`. The package was built with `dpkg-buildpackage` in a Debian 13 container from tag `19.5-1`
  plus the patch. A rebuild of the tag without the patch has the same files as the official package (sha256 `4f412981225b8399...`). The patched build differs from it only in `enable-firewall` and the changelog (`package-build/build03.out`).
- The workstation template stayed as shipped. The workstation only sends probes and fetches a page through Tor.
- Settings for this test system only: segmentation offload turned off on the sys-net NIC (the nested virtio NIC
  needs it), longer qrexec timeouts, memory limits on the service qubes. During the fix run another idle test qube
  was running. During the stable run it was not.

## Commands

All in dom0 as root. The scripts are in `scripts/`.

```text
bash run01.sh B0-stock-19.5-1-baseline 1 baseline    # probes only
bash run01.sh B-stock-19.5-1 3                       # three failing restarts with captures
bash run01.sh B2-stock-19.5-1-direct 1 direct        # the same typo with whonix_firewall directly
bash boot01.sh B3-stock-19.5-1-boot                  # boot with the typo in place
bash tmpl-install.sh C-fix-19.5-1 debs/whonix-firewall_19.5-1+expu15fix2_all.deb
bash gw-up.sh                                        # restart gateway and workstation, wait for Tor
bash run01.sh C0-fix-19.5-1-baseline 1 baseline
bash run01.sh C-fix-19.5-1 3
bash run01.sh C2-fix-19.5-1-direct 1 direct
bash boot01.sh C3-fix-19.5-1-boot
```

One failing restart, inside the gateway (`scripts/kit/gw-fail-reload.sh`):

```text
printf '%s\n' 'INTERNAL_OPEN_PORTS+=" 91800 "' > /usr/local/etc/whonix_firewall.d/50_user.conf
systemctl restart whonix-firewall
```

Port 91800 does not exist, so `nft` refuses the generated ruleset with `Error: Service out of range` and
`enable-firewall` calls `firewall_lockdown()`. Each trial then removes the line, restarts the service and fetches
`https://check.torproject.org/api/ip` from the gateway and from the workstation.

`scripts/kit/` holds the two helper scripts revised between the stable and patched runs. The result script now reports when delete and add events share a transaction. The recovery script now prints the curl exit code and retries once if the first fetch fails. The probes, the captures and the
failing restart itself were the same in all runs. The shipped run used an uplink capture filter that also matched
replies. Its third trial therefore includes 9 incoming TCP resets and 60 outgoing probe packets.

## The fix

`patch/0001-enable-firewall-apply-the-lockdown-in-one-transactio.patch`, 20 added lines on Whonix/whonix-firewall
master `919cbd69` (applies to tag `19.5-1`). `firewall_lockdown()` first feeds its nine statements to one
`nft --file -` call. If `nft` refuses that transaction, the existing nine commands run as before. The developer's
two concerns in the forum thread were speed and that an atomic lockdown must not fail as a whole at boot. The
function-level rows above cover both: one transaction is faster than nine commands, and when the transaction is
refused the old commands still apply the lockdown.

## Not covered

- Non-Qubes-Whonix gateways (KVM, VirtualBox) and the host firewall: same `enable-firewall`, not run.
- A gateway with IPv6 enabled.
- Connections from outside to the gateway's own ports during the gap. The input chain is gone too for that time,
  and this was not tested.
- The fallback path on a live gateway. A real `nft` does not refuse this transaction, so the fallback was run with
  a stand-in in a separate network namespace on the gateway, with the real `nft` behind it.
- The workstation's own lockdown (same script). Its traffic passes the gateway's firewall in any case.
- Upstream master `919cbd69` (tag 19.6-1) was read, not run: `enable-firewall` is identical to 19.5-1 there.

## Files

- `patch/`: the patch.
- `shipped-18.9-1/`, `stable-19.5-1/`, `fix-19.5-1/`: logs, `nft monitor` traces, probe counters and packet captures
  of each run. `*-probes.pcap` holds the probe packets seen on the link of the gateway, `*-uplink.pcap` those seen on the sys-net uplink, and `*-full.pcap` everything on the link of the gateway (first 128 bytes of each packet).
- `package-build/`: build scripts and logs, file checksums of the official, rebuilt and patched packages.
- `scripts/`: the dom0 scripts and the kit that runs inside the qubes.
- `lab-host.txt`: host facts, including the KSM state.

Models used: text of this page revised on 18 Dec 2026 by Claude Opus 5.5, cut-only review by GPT 6.3 Astra, earlier text and steps by models this record does not name.

Written with AI assistance.

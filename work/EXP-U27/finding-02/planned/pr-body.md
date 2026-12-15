If `qubes-firewall` fails to start in a net qube, `qubes-network` still turns on IP forwarding. No `qubes-firewall` table exists then, the base `qubes` forward chain has `policy accept`, and every connected qube reaches the network without its `qvm-firewall` rules, while dom0 keeps listing them. This makes `qubes-network.service` require `qubes-firewall.service`, so a failed start leaves forwarding off.

`qubes-firewall.service` is already ordered before `qubes-network.service` (and 0caa7fcf, for QubesOS/qubes-issues#5599, stops forwarding before the firewall goes away when both stop), but ordering alone doesn't help when the firewall fails to start. Start failures happen: QubesOS/qubes-issues#9238 was `qubes-firewall` failing in the Arch template on a missing Python module. Nothing a connected qube sends can cause the failure, so this is a fail-open bug, not an attack.

Tested in a nested Qubes OS 4.3.2 lab (dom0 `qubes-core-dom0` 4.3.53, Fedora 44 template with `qubes-core-agent-networking` 4.3.48). A client behind the firewall qube has `accept dst4=203.0.113.10/32 proto=udp dstports=9999`, then `drop`, and keeps sending to blocked targets while the firewall qube boots with every `nft` call made by `qubes-firewall` failing (a wrapper in `/usr/local/sbin` controlled by a flag file). For the patched runs, the template got this commit's unit file in place of the packaged one (`rpm -V` flags only that file).

| Unit file | After boot: `qubes-firewall` / `qubes-network` / `ip_forward` | Blocked UDP packets that reached the network |
|---|---|---|
| stock (3 runs) | failing, retried every 5 s / active / 1 | 410 to 414 per run, until the service was repaired 43 to 45 s later |
| this commit | failing, retried every 5 s / inactive (dependency failed) / 0 | 0 |
| stock again (reverted) | failing, retried every 5 s / active / 1 | 416, until the service was repaired 43.5 s later |

Other effects of the change:

- Net qubes that don't run `qubes-firewall` are unaffected, because a unit skipped by its `ConditionPathExists=` doesn't fail the units that require it. Checked with `qvm-service <netvm> qubes-firewall off`: `qubes-network` still starts and forwards.
- `systemctl stop` or `restart` of `qubes-firewall` now also stops or restarts `qubes-network`, whose `ExecStop` sets `ip_forward` to 0. That closes the window reported in QubesOS/qubes-issues#11352: with the client set to drop everything, 5 restarts let 17 blocked UDP packets out with the stock unit and none with this one.
- A one-off failure of the first start, followed by a successful automatic restart, now leaves forwarding off until `qubes-network` is started again (or the qube restarts). With the stock unit the same case let 9 blocked packets out in 0.5 s and then recovered on its own. With this change the same case let nothing out: `qubes-firewall` was back 5 s later, the journal says `Dependency failed for qubes-network.service`, and forwarding stayed off until `systemctl start qubes-network`. If you'd rather have forwarding come back by itself, `BindsTo=` plus `Upholds=qubes-network.service` in `qubes-firewall.service` would do it, at the cost of a few more lines; I haven't tested that.

sys-whonix isn't affected either way: there `qubes-network.service` resolves to Whonix's own `qubes-whonix-network.service`, which already has `Requires=whonix-firewall.service`.

Not tested: the Debian package (it installs the same unit file), a rebuilt RPM, and real hardware.

Related to QubesOS/qubes-issues#11352

Raw logs and packet captures: PROOF_PERMALINK

How to read `timeline.txt`: one line per client and kind of packet that reached the qube above the firewall qube; `[i]=n` counts arrivals after event #i (0-based, `[-1]` = before the first event). `udp-allowed` is the client's one allowed flow; ICMP counts are left out of the summary because established ICMP flows survive rule changes (QubesOS/qubes-issues#11321).

<details><summary>Before: stock unit, every nft call made by qubes-firewall fails (run 2 of 3)</summary>

```
test=t3-boot-stock-2 start=2026-12-13T19:33:08.667Z dom0_boot_id=abb23637-468f-4fcd-9350-1e602653dfc2 host=dom0
2026-12-13T19:33:22.001Z EVENT qvm-shutdown --force --wait fwa (nft for qubes-firewall at next boot: fail)
2026-12-13T19:33:28.700Z EVENT done
2026-12-13T19:33:28.716Z EVENT qvm-start fwa
2026-12-13T19:34:03.725Z EVENT qvm-start returned
2026-12-13T19:34:47.321Z EVENT flag off; systemctl restart qubes-firewall; systemctl start qubes-network
2026-12-13T19:34:48.052Z EVENT done
-- fwa-state-after-boot.txt
== is-active qubes-firewall qubes-network
activating
active
== ip_forward
1
== nft tables
table ip qubes
table ip6 qubes
table inet qubes-nat-accel
== qubes-network unit
# /usr/lib/systemd/system/qubes-network.service
bfeab72b5b342c45d71156ba6c5566f733abfc45bb0b8c45c6e78e5005c26cee  /usr/lib/systemd/system/qubes-network.service
== qubes-network status
● qubes-network.service - Qubes network forwarding setup
     Active: active (exited) since Sun 2026-12-13 19:34:02 UTC; 3s ago
-- fwa-state-plus20.txt
== +20 s: is-active qubes-firewall qubes-network
activating
active
== ip_forward
1
== boot journal
[   45.551395] e2e-u27-fwa systemd[1]: qubes-firewall.service: Main process exited, code=exited, status=1/FAILURE
[   45.551789] e2e-u27-fwa systemd[1]: qubes-firewall.service: Failed with result 'exit-code'.
[   45.552787] e2e-u27-fwa systemd[1]: Failed to start qubes-firewall.service - Qubes firewall updater.
[   50.688834] e2e-u27-fwa systemd[1]: qubes-firewall.service: Scheduled restart job, restart counter is at 4.
[   50.694412] e2e-u27-fwa systemd[1]: Starting qubes-firewall.service - Qubes firewall updater...
[   50.814635] e2e-u27-fwa python3[877]: detected unhandled Python exception in '/usr/bin/qubes-firewall'
[   50.912669] e2e-u27-fwa systemd[1]: qubes-firewall.service: Main process exited, code=exited, status=1/FAILURE
[   50.913409] e2e-u27-fwa systemd[1]: qubes-firewall.service: Failed with result 'exit-code'.
[   50.915692] e2e-u27-fwa systemd[1]: Failed to start qubes-firewall.service - Qubes firewall updater.
-- fwa-recover.txt
active
active
1
-- timeline.txt
  ok        e2e-u27-c1   udp-allowed     clear  n=733   [-1]=107 [0]=6 [3]=414 [4]=7 [5]=199 | first before first event | last after #5 'done' +19.84s | ifs=vif28.0,vif34.0
  FORBIDDEN e2e-u27-c1   udp-forbidden   clear  n=415   [3]=414 [4]=1 | first after #3 'qvm-start returned' +2.27s | last after #4 'flag off; systemctl restart qubes-firewall; systemctl start ' +0.08s
  FORBIDDEN e2e-u27-c1   icmp            clear  n=620   [3]=414 [4]=7 [5]=199 | first after #3 'qvm-start returned' +2.27s | last after #5 'done' +19.84s | ifs=vif34.0
  FORBIDDEN e2e-u27-c1   dns-qubes       clear  n=415   [3]=414 [4]=1 | first after #3 'qvm-start returned' +2.27s | last after #4 'flag off; systemctl restart qubes-firewall; systemctl start ' +0.08s
  FORBIDDEN e2e-u27-c1   dns-other       clear  n=415   [3]=414 [4]=1 | first after #3 'qvm-start returned' +2.27s | last after #4 'flag off; systemctl restart qubes-firewall; systemctl start ' +0.08s
  FORBIDDEN ?(tcp-syn)   tcp-forbidden   clear  n=82    [3]=82 | first after #3 'qvm-start returned' +2.57s | last after #3 'qvm-start returned' +43.08s | ifs=vif34.0
VERDICT: LEAK (1947 forbidden arrivals)
```

</details>

<details><summary>After: this commit, same failure</summary>

```
test=t3-boot-patched-1 start=2026-12-13T19:40:58.111Z dom0_boot_id=abb23637-468f-4fcd-9350-1e602653dfc2 host=dom0
2026-12-13T19:41:15.498Z EVENT qvm-shutdown --force --wait fwa (nft for qubes-firewall at next boot: fail)
2026-12-13T19:41:21.577Z EVENT done
2026-12-13T19:41:21.586Z EVENT qvm-start fwa
2026-12-13T19:41:59.442Z EVENT qvm-start returned
2026-12-13T19:42:42.948Z EVENT flag off; systemctl restart qubes-firewall; systemctl start qubes-network
2026-12-13T19:42:43.934Z EVENT done
-- fwa-state-after-boot.txt
== is-active qubes-firewall qubes-network
activating
inactive
== ip_forward
0
== nft tables
table ip qubes
table ip6 qubes
table inet qubes-nat-accel
== qubes-network unit
# /usr/lib/systemd/system/qubes-network.service
# Forward traffic from connected qubes only while their firewall rules apply
Requires=qubes-firewall.service
0d2a4c54e79fc0cf6cd07e4dc5c09e21323ddb3b564ad1c726336c8c45e69e49  /usr/lib/systemd/system/qubes-network.service
== qubes-network status
○ qubes-network.service - Qubes network forwarding setup
     Active: inactive (dead)
-- fwa-state-plus20.txt
== +20 s: is-active qubes-firewall qubes-network
activating
inactive
== ip_forward
0
== boot journal
[   48.853824] e2e-u27-fwa systemd[1]: qubes-firewall.service: Main process exited, code=exited, status=1/FAILURE
[   48.854542] e2e-u27-fwa systemd[1]: qubes-firewall.service: Failed with result 'exit-code'.
[   48.855651] e2e-u27-fwa systemd[1]: Failed to start qubes-firewall.service - Qubes firewall updater.
[   53.920607] e2e-u27-fwa systemd[1]: qubes-firewall.service: Scheduled restart job, restart counter is at 4.
[   53.930256] e2e-u27-fwa systemd[1]: Starting qubes-firewall.service - Qubes firewall updater...
[   54.038709] e2e-u27-fwa python3[865]: detected unhandled Python exception in '/usr/bin/qubes-firewall'
[   54.133474] e2e-u27-fwa systemd[1]: qubes-firewall.service: Main process exited, code=exited, status=1/FAILURE
[   54.133538] e2e-u27-fwa systemd[1]: qubes-firewall.service: Failed with result 'exit-code'.
[   54.133786] e2e-u27-fwa systemd[1]: Failed to start qubes-firewall.service - Qubes firewall updater.
-- fwa-recover.txt
active
active
1
-- timeline.txt
  ok        e2e-u27-c1   udp-allowed     clear  n=318   [-1]=107 [0]=6 [4]=7 [5]=198 | first before first event | last after #5 'done' +19.75s | ifs=vif36.0,vif38.0
VERDICT: no always-forbidden arrival (check per-interval counts for tightening tests)
```

</details>

<details><summary>Stock unit restored: the leak is back</summary>

```
test=t3-boot-reverted-1 dom0_boot_id=abb23637-468f-4fcd-9350-1e602653dfc2
19:52:42.126Z EVENT qvm-shutdown --force --wait fwa (nft for qubes-firewall at next boot: fail)
19:52:47.627Z EVENT done
19:52:47.638Z EVENT qvm-start fwa
19:53:20.260Z EVENT qvm-start returned
19:54:03.788Z EVENT flag off; systemctl restart qubes-firewall; systemctl start qubes-network
19:54:04.504Z EVENT done
-- fwa-state-after-boot.txt
== is-active qubes-firewall qubes-network
activating
active
== ip_forward
1
== nft tables
table ip qubes
table ip6 qubes
table inet qubes-nat-accel
-- timeline.txt
  ok        e2e-u27-c1   udp-allowed     clear  n=735   [-1]=107 [0]=5 [3]=416 [4]=7 [5]=200 | first before first event | last after #5 'done' +19.94s | ifs=vif40.0,vif44.0
  FORBIDDEN e2e-u27-c1   udp-forbidden   clear  n=418   [3]=416 [4]=2 | first after #3 'qvm-start returned' +1.97s | last after #4 'flag off; systemctl restart qubes-firewall; systemctl start ' +0.14s | ifs=vif44.0
  FORBIDDEN e2e-u27-c1   dns-qubes       clear  n=418   [3]=416 [4]=2 | first after #3 'qvm-start returned' +1.97s | last after #4 'flag off; systemctl restart qubes-firewall; systemctl start ' +0.14s | ifs=vif44.0
  FORBIDDEN e2e-u27-c1   dns-other       clear  n=418   [3]=416 [4]=2 | first after #3 'qvm-start returned' +1.97s | last after #4 'flag off; systemctl restart qubes-firewall; systemctl start ' +0.14s | ifs=vif44.0
  FORBIDDEN ?(tcp-syn)   tcp-forbidden   clear  n=83    [3]=83 | first after #3 'qvm-start returned' +2.17s | last after #3 'qvm-start returned' +43.17s | ifs=vif44.0
VERDICT: LEAK (1960 forbidden arrivals)
```

</details>

<details><summary>One-off failure of the first start, stock unit</summary>

```
test=t3-boot-stock-once start=2026-12-13T19:37:15.696Z dom0_boot_id=abb23637-468f-4fcd-9350-1e602653dfc2 host=dom0
2026-12-13T19:37:28.531Z EVENT qvm-shutdown --force --wait fwa (nft for qubes-firewall at next boot: once)
2026-12-13T19:37:33.778Z EVENT done
2026-12-13T19:37:33.787Z EVENT qvm-start fwa
2026-12-13T19:38:07.757Z EVENT qvm-start returned
2026-12-13T19:38:54.476Z EVENT flag off; systemctl start qubes-network (no-op when it is already active)
2026-12-13T19:38:55.136Z EVENT done
-- fwa-state-after-boot.txt
== is-active qubes-firewall qubes-network
activating
active
== ip_forward
1
== nft tables
table ip qubes
table ip6 qubes
table inet qubes-nat-accel
== qubes-network unit
# /usr/lib/systemd/system/qubes-network.service
bfeab72b5b342c45d71156ba6c5566f733abfc45bb0b8c45c6e78e5005c26cee  /usr/lib/systemd/system/qubes-network.service
== qubes-network status
● qubes-network.service - Qubes network forwarding setup
     Active: active (exited) since Sun 2026-12-13 19:38:06 UTC; 7s ago
-- fwa-state-plus20.txt
== +20 s: is-active qubes-firewall qubes-network
active
active
== ip_forward
1
== boot journal
[   29.893379] e2e-u27-fwa systemd[1]: qubes-firewall.service: Main process exited, code=exited, status=1/FAILURE
[   29.893449] e2e-u27-fwa systemd[1]: qubes-firewall.service: Failed with result 'exit-code'.
[   29.894625] e2e-u27-fwa systemd[1]: Failed to start qubes-firewall.service - Qubes firewall updater.
[   29.911459] e2e-u27-fwa systemd[1]: Starting qubes-network.service - Qubes network forwarding setup...
[   30.247835] e2e-u27-fwa network-proxy-setup.sh[637]: Failed to read /qubes-netvm-gateway6
[   30.251623] e2e-u27-fwa systemd[1]: Finished qubes-network.service - Qubes network forwarding setup.
[   35.170287] e2e-u27-fwa systemd[1]: qubes-firewall.service: Scheduled restart job, restart counter is at 1.
[   35.253570] e2e-u27-fwa systemd[1]: Starting qubes-firewall.service - Qubes firewall updater...
[   36.788543] e2e-u27-fwa systemd[1]: Started qubes-firewall.service - Qubes firewall updater.
-- fwa-recover.txt
active
active
1
-- timeline.txt
  ok        e2e-u27-c1   udp-allowed     clear  n=732   [-1]=106 [0]=7 [3]=413 [4]=7 [5]=199 | first before first event | last after #5 'done' +19.89s | ifs=vif35.0,vif36.0
  FORBIDDEN e2e-u27-c1   udp-forbidden   clear  n=1     [3]=1 | first after #3 'qvm-start returned' +5.08s | last after #3 'qvm-start returned' +5.08s | ifs=vif36.0
  FORBIDDEN e2e-u27-c1   icmp            clear  n=623   [3]=417 [4]=7 [5]=199 | first after #3 'qvm-start returned' +5.08s | last after #5 'done' +19.89s | ifs=vif36.0
  FORBIDDEN e2e-u27-c1   dns-qubes       clear  n=6     [3]=6 | first after #3 'qvm-start returned' +5.08s | last after #3 'qvm-start returned' +5.59s | ifs=vif36.0
  FORBIDDEN e2e-u27-c1   dns-other       clear  n=1     [3]=1 | first after #3 'qvm-start returned' +5.08s | last after #3 'qvm-start returned' +5.08s | ifs=vif36.0
  FORBIDDEN ?(tcp-syn)   tcp-forbidden   clear  n=1     [3]=1 | first after #3 'qvm-start returned' +5.08s | last after #3 'qvm-start returned' +5.08s | ifs=vif36.0
VERDICT: LEAK (632 forbidden arrivals)
```

</details>

<details><summary>One-off failure of the first start, this commit</summary>

```
test=t3-boot-patched-once start=2026-12-13T19:43:09.177Z dom0_boot_id=abb23637-468f-4fcd-9350-1e602653dfc2 host=dom0
2026-12-13T19:43:21.933Z EVENT qvm-shutdown --force --wait fwa (nft for qubes-firewall at next boot: once)
2026-12-13T19:43:27.188Z EVENT done
2026-12-13T19:43:27.198Z EVENT qvm-start fwa
2026-12-13T19:44:00.906Z EVENT qvm-start returned
2026-12-13T19:44:44.366Z EVENT flag off; systemctl start qubes-network (no-op when it is already active)
2026-12-13T19:44:45.140Z EVENT done
-- fwa-state-after-boot.txt
== is-active qubes-firewall qubes-network
activating
inactive
== ip_forward
0
== nft tables
table ip qubes
table ip6 qubes
table inet qubes-nat-accel
== qubes-network unit
# /usr/lib/systemd/system/qubes-network.service
# Forward traffic from connected qubes only while their firewall rules apply
Requires=qubes-firewall.service
0d2a4c54e79fc0cf6cd07e4dc5c09e21323ddb3b564ad1c726336c8c45e69e49  /usr/lib/systemd/system/qubes-network.service
== qubes-network status
○ qubes-network.service - Qubes network forwarding setup
     Active: inactive (dead)
-- fwa-state-plus20.txt
== +20 s: is-active qubes-firewall qubes-network
active
inactive
== ip_forward
0
== boot journal
[   29.848597] e2e-u27-fwa systemd[1]: qubes-firewall.service: Main process exited, code=exited, status=1/FAILURE
[   29.852315] e2e-u27-fwa systemd[1]: qubes-firewall.service: Failed with result 'exit-code'.
[   29.852517] e2e-u27-fwa systemd[1]: Failed to start qubes-firewall.service - Qubes firewall updater.
[   29.854731] e2e-u27-fwa systemd[1]: Dependency failed for qubes-network.service - Qubes network forwarding setup.
[   29.858698] e2e-u27-fwa systemd[1]: qubes-network.service: Job qubes-network.service/start failed with result 'dependency'.
[   35.099881] e2e-u27-fwa systemd[1]: qubes-firewall.service: Scheduled restart job, restart counter is at 1.
[   35.107776] e2e-u27-fwa systemd[1]: Starting qubes-firewall.service - Qubes firewall updater...
[   35.388407] e2e-u27-fwa systemd[1]: Started qubes-firewall.service - Qubes firewall updater.
-- fwa-recover.txt
active
active
1
-- timeline.txt
  ok        e2e-u27-c1   udp-allowed     clear  n=318   [-1]=107 [0]=6 [4]=7 [5]=198 | first before first event | last after #5 'done' +19.78s | ifs=vif38.0,vif39.0
VERDICT: no always-forbidden arrival (check per-interval counts for tightening tests)
```

</details>

<details><summary>5 x systemctl restart qubes-firewall, client set to drop everything: stock unit (every kind counts here, including udp-allowed)</summary>

```
test=t3-fwrestart-stock start=2026-12-13T19:39:20.806Z dom0_boot_id=abb23637-468f-4fcd-9350-1e602653dfc2 host=dom0
2026-12-13T19:39:34.432Z EVENT systemctl restart qubes-firewall in fwa (1/5)
2026-12-13T19:39:35.025Z EVENT restart 1 returned
2026-12-13T19:39:39.038Z EVENT systemctl restart qubes-firewall in fwa (2/5)
2026-12-13T19:39:39.634Z EVENT restart 2 returned
2026-12-13T19:39:43.646Z EVENT systemctl restart qubes-firewall in fwa (3/5)
2026-12-13T19:39:44.219Z EVENT restart 3 returned
2026-12-13T19:39:48.232Z EVENT systemctl restart qubes-firewall in fwa (4/5)
2026-12-13T19:39:48.823Z EVENT restart 4 returned
2026-12-13T19:39:52.837Z EVENT systemctl restart qubes-firewall in fwa (5/5)
2026-12-13T19:39:53.417Z EVENT restart 5 returned
-- fwa-state-after.txt
active
active
1
-- timeline.txt
  FORBIDDEN e2e-u27-c1   udp-forbidden   clear  n=17    [-1]=3 [0]=1 [1]=3 [3]=3 [4]=1 [5]=3 [7]=3 | first before first event | last after #7 'restart 4 returned' +4.00s | ifs=vif36.0
  ok        e2e-u27-c1   udp-allowed     clear  n=18    [-1]=3 [0]=1 [1]=3 [3]=3 [4]=1 [5]=3 [6]=1 [7]=3 | first before first event | last after #7 'restart 4 returned' +4.00s | ifs=vif36.0
  FORBIDDEN e2e-u27-c1   icmp            clear  n=285   [-1]=3 [0]=6 [1]=40 [2]=6 [3]=40 [4]=5 [5]=41 [6]=5 [7]=41 [8]=5 [9]=93 | first before first event | last after #9 'restart 5 returned' +9.21s |
  FORBIDDEN e2e-u27-c1   dns-qubes       clear  n=18    [-1]=3 [1]=3 [3]=3 [4]=1 [5]=3 [6]=1 [7]=3 [8]=1 | first before first event | last after #8 'systemctl restart qubes-firewall in fwa (5/5)' +0.0
  FORBIDDEN e2e-u27-c1   dns-other       clear  n=16    [-1]=3 [1]=3 [3]=3 [4]=1 [5]=3 [7]=3 | first before first event | last after #7 'restart 4 returned' +4.00s | ifs=vif36.0
  FORBIDDEN ?(tcp-syn)   tcp-forbidden   clear  n=2     [-1]=1 [7]=1 | first before first event | last after #7 'restart 4 returned' +3.90s | ifs=vif36.0
VERDICT: LEAK (338 forbidden arrivals)
```

</details>

<details><summary>5 x systemctl restart qubes-firewall, client set to drop everything: this commit</summary>

```
test=t3-fwrestart-patched start=2026-12-13T19:47:11.640Z dom0_boot_id=abb23637-468f-4fcd-9350-1e602653dfc2 host=dom0
2026-12-13T19:47:25.891Z EVENT systemctl restart qubes-firewall in fwa (1/5)
2026-12-13T19:47:26.574Z EVENT restart 1 returned
2026-12-13T19:47:30.587Z EVENT systemctl restart qubes-firewall in fwa (2/5)
2026-12-13T19:47:31.229Z EVENT restart 2 returned
2026-12-13T19:47:35.244Z EVENT systemctl restart qubes-firewall in fwa (3/5)
2026-12-13T19:47:35.871Z EVENT restart 3 returned
2026-12-13T19:47:39.886Z EVENT systemctl restart qubes-firewall in fwa (4/5)
2026-12-13T19:47:40.491Z EVENT restart 4 returned
2026-12-13T19:47:44.505Z EVENT systemctl restart qubes-firewall in fwa (5/5)
2026-12-13T19:47:45.119Z EVENT restart 5 returned
-- fwa-network-unit.txt
# /usr/lib/systemd/system/qubes-network.service
# Forward traffic from connected qubes only while their firewall rules apply
Requires=qubes-firewall.service
-- fwa-state-after.txt
active
active
1
-- timeline.txt
VERDICT: no always-forbidden arrival (check per-interval counts for tightening tests)
```

</details>

<details><summary>The patched unit file in the template</summary>

```
bfeab72b5b342c45d71156ba6c5566f733abfc45bb0b8c45c6e78e5005c26cee  /root/qubes-network.service.stock
0d2a4c54e79fc0cf6cd07e4dc5c09e21323ddb3b564ad1c726336c8c45e69e49  /usr/lib/systemd/system/qubes-network.service
== rpm -V
S.5....T.    /usr/lib/systemd/system/qubes-network.service
rpm-V-rc=1
== diff stock patched
--- /root/qubes-network.service.stock	2026-09-15 00:00:00.000000000 +0000
+++ /usr/lib/systemd/system/qubes-network.service	2026-12-13 19:40:42.896025455 +0000
@@ -3,6 +3,8 @@
 ConditionPathExists=/var/run/qubes-service/qubes-network
 Before=network.target
 After=network-pre.target qubes-iptables.service
+# Forward traffic from connected qubes only while their firewall rules apply
+Requires=qubes-firewall.service
 
 [Service]
 Type=oneshot
== systemctl cat
```

</details>

Written with AI assistance.

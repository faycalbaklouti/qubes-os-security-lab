# EVIDENCE for FINDINGS-EXP-U31-A2

Every log range the two pages cite, quoted from the files as published in
proofs/QubesOS__qubes-vmm-xen-stubdom-linux__r43-kernel-6.6.44-net-path-audit/ (path relative to that folder, then line numbers).

## Bare metal: header, KSM off, versions: live/bare-metal-run.log

```text
1: WORKING: LAB-RUN - bmhost-baremetal-confirmation
2: host=bmhost boot_id=3b9fd373-11cb-4d5b-96c0-b7f82e6a8b4d date=2026-12-14T17:56:07Z ksm=0 note='bare-metal, KSM off'
3: xen-hypervisor-4.19.6-7.fc41.x86_64
4: kernel-qubes-vm-6.18.51-1.qubes.fc41.x86_64
5: kernel-qubes-vm-6.18.66-2.qubes.fc41.x86_64
6: qubes-core-dom0-4.3.53-1.fc41.noarch
...
```

## Bare metal: setup, 128 MiB stubdomain: live/bare-metal-run.log

```text
17: bmhost_usb_devid=test-net:1-1
18: emu_ip=10.137.0.22 emu_mac=00:16:3e:5e:6c:00 hvm_gw=10.137.0.21
19: === ACQUIRING /root/e2e/LOCK FOR PACKAGE SWAP & BARE-METAL VERIFICATION ===
20: === BARE-METAL ARM 1: Stock 6.6.44 Topology & CVE-2026-99805 Baseline ===
21: xen-hvm-stubdom-linux-4.3.4-1.fc41.x86_64
22: xen-hvm-stubdom-linux-full-4.3.4-1.fc41.x86_64
23: 8737a0dfc3ead2f87b6695f7f1ca1262c9d456051fca7c0a8f86426ed494d38d  /usr/libexec/xen/boot/qemu-stubdom-linux-kernel
24: 9ee5e67ea45d1b10c2523da33b7840775cd67b6d005caa756b0f24d777ed40f3  /usr/libexec/xen/boot/qemu-stubdom-linux-full-kernel
25: emu_dhcp_ack_at=3s
26: Name                                        ID   Mem VCPUs	State	Time(s)
27: test-net                            406   800     2     -b----       5.8
28: test-hvm-emu                            407   511     1     -b----       0.4
29: test-hvm-emu-dm                         408   128     1     -b----       1.3
...
```

## Bare metal: VLAN with 6.6.44, short frame refused: live/bare-metal-run.log

```text
59: short_6byte_send: rejected errno=22 (Invalid argument)
60: case=depth0_pre   depth=0  xid=0x31000000 frame_len=286 got_offer=True yiaddr=10.137.0.22
61: case=depth2_ok    depth=2  xid=0x31000002 frame_len=294 got_offer=True yiaddr=10.137.0.22
62: case=depth8_edge  depth=8  xid=0x31000008 frame_len=318 got_offer=True yiaddr=10.137.0.22
63: case=depth9_drop  depth=9  xid=0x31000009 frame_len=322 got_offer=True yiaddr=10.137.0.22
64: case=depth12_cve  depth=12 xid=0x3100000c frame_len=334 got_offer=True yiaddr=10.137.0.22
65: case=depth0_post  depth=0  xid=0x310000ff frame_len=286 got_offer=True yiaddr=10.137.0.22
66: stock_offers_delta=6 (before=1 after=7)
...
```

## Bare metal: 6.6.44 console, bridge ports, udhcpd 1.36.1: live/bare-metal-run.log

```text
67: [2026-12-14 17:56:35] Linux version 6.6.44-xen-stubdom (mockbuild@85ab88a589c84a8aaf367fcfc0acd175) (gcc (GCC) 14.2.1 20250110 (Red Hat 14.2.1-7), GNU ld version 2.43-2.fc41) #1 Mon Mar 24 14:22:43 UTC 2025
68: [2026-12-14 17:56:35] Command line: 
69: [2026-12-14 17:56:35] xen_netfront: Initialising Xen virtual ethernet driver
70: [2026-12-14 17:56:35] xen_netfront: backend supports XDP headroom
71: [2026-12-14 17:56:36] br0: port 1(eth0) entered blocking state
72: [2026-12-14 17:56:36] br0: port 1(eth0) entered disabled state
73: [2026-12-14 17:56:36] br0: port 1(eth0) entered blocking state
74: [2026-12-14 17:56:36] br0: port 1(eth0) entered forwarding state
75: [2026-12-14 17:56:36] udhcpd: started, v1.36.1
76: [2026-12-14 17:56:36] br0: port 2(vif407.0-emu) entered blocking state
77: [2026-12-14 17:56:36] br0: port 2(vif407.0-emu) entered disabled state
78: [2026-12-14 17:56:36] br0: port 2(vif407.0-emu) entered blocking state
79: [2026-12-14 17:56:36] br0: port 2(vif407.0-emu) entered forwarding state
...
```

## Bare metal: 6.6.164 emulated card, lease after 3 s: live/bare-metal-run.log

```text
101: --- 2A: Non-PV HVM Topology, Ping & CVE-2026-99805 Fix on Rebuilt 6.6.164 ---
102: emu_dhcp_ack_at=3s
103: Name                                        ID   Mem VCPUs	State	Time(s)
104: test-net                            406   800     2     -b----       6.4
105: test-hvm-emu                            409   511     1     -b----       0.5
106: test-hvm-emu-dm                         410   128     1     -b----       1.5
...
```

## Bare metal: 6.6.164 ping and VLAN: live/bare-metal-run.log

```text
129: PING 10.137.0.22 (10.137.0.22) 56(84) bytes of data.
130: 64 bytes from 10.137.0.22: icmp_seq=1 ttl=64 time=0.766 ms
131: 64 bytes from 10.137.0.22: icmp_seq=2 ttl=64 time=0.652 ms
132: 
133: --- 10.137.0.22 ping statistics ---
134: 2 packets transmitted, 2 received, 0% packet loss, time 1008ms
135: rtt min/avg/max/mdev = 0.652/0.709/0.766/0.057 ms
136: short_6byte_send: rejected errno=22 (Invalid argument)
137: case=depth0_pre   depth=0  xid=0x31000000 frame_len=286 got_offer=True yiaddr=10.137.0.22
138: case=depth2_ok    depth=2  xid=0x31000002 frame_len=294 got_offer=True yiaddr=10.137.0.22
139: case=depth8_edge  depth=8  xid=0x31000008 frame_len=318 got_offer=True yiaddr=10.137.0.22
140: case=depth9_drop  depth=9  xid=0x31000009 frame_len=322 got_offer=False yiaddr=None
141: case=depth12_cve  depth=12 xid=0x3100000c frame_len=334 got_offer=False yiaddr=None
142: case=depth0_post  depth=0  xid=0x310000ff frame_len=286 got_offer=True yiaddr=10.137.0.22
143: k66164_offers_delta=4 (before=1 after=5)
...
```

## Bare metal: PV HVM, 144 MiB, stubdomain vif state -1: live/bare-metal-run.log

```text
163: --- 2B: PV-HVM Boot, Network, Audio vchan & USB Passthrough on Rebuilt 6.6.164 ---
164: Name                                        ID   Mem VCPUs	State	Time(s)
165: test-net                            406   800     2     -b----       6.9
166: test-hvm-pv                            411   984     2     ------       5.9
167: test-hvm-pv-dm                         412   144     1     r-----       2.2
168: Idx BE Mac Addr.         handle state evt-ch   tx-/rx-ring-ref BE-path                       
169: 0   406 00:16:3e:5e:6c:00     0     4     -1    -1/-1          /local/domain/406/backend/vif/411/0
170: Idx BE Mac Addr.         handle state evt-ch   tx-/rx-ring-ref BE-path                       
171: 0   406 00:16:3e:5e:6c:00     0    -1     -1    -1/-1          /local/domain/406/backend/vif/412/0
...
```

## Bare metal: full kernel console with vhci_hcd: live/bare-metal-run.log

```text
172: [2026-12-14 17:57:00] Linux version 6.6.164-xen-stubdom (root@2ded33e6d0ee) (gcc (GCC) 14.3.1 20251022 (Red Hat 14.3.1-4), GNU ld version 2.43.1-14.fc41) #1 Mon Dec 14 07:02:18 UTC 2026
173: [2026-12-14 17:57:00] Command line: 
174: [2026-12-14 17:57:01] vhci_hcd vhci_hcd.0: USB/IP Virtual Host Controller
175: [2026-12-14 17:57:01] vhci_hcd vhci_hcd.0: new USB bus registered, assigned bus number 1
176: [2026-12-14 17:57:01] vhci_hcd: created sysfs vhci_hcd.0
177: [2026-12-14 17:57:01] vhci_hcd vhci_hcd.0: USB/IP Virtual Host Controller
178: [2026-12-14 17:57:01] vhci_hcd vhci_hcd.0: new USB bus registered, assigned bus number 2
179: [2026-12-14 17:57:01] + test -e /bin/qrexec-agent
180: [2026-12-14 17:57:01] USER=root qrexec-agent
...
```

## Bare metal: PV ping, audio, USB read, syntax error, restore: live/bare-metal-run.log

```text
196: 6.18.66-2.qubes.fc41.x86_64
197: 2: eth0: <BROADCAST,MULTICAST,UP,LOWER_UP> mtu 1500 qdisc mq state UP group 1 qlen 1000
198:     inet 10.137.0.23/32 scope global eth0
199:        valid_lft forever preferred_lft forever
200: PING 10.137.0.21 (10.137.0.21) 56(84) bytes of data.
201: 64 bytes from 10.137.0.21: icmp_seq=1 ttl=64 time=0.189 ms
202: 64 bytes from 10.137.0.21: icmp_seq=2 ttl=64 time=0.339 ms
203: 
204: --- 10.137.0.21 ping statistics ---
205: 2 packets transmitted, 2 received, 0% packet loss, time 1020ms
206: rtt min/avg/max/mdev = 0.189/0.264/0.339/0.075 ms
207:  0 [Intel          ]: HDA-Intel - HDA Intel
208:                       HDA Intel at 0xf2010000 irq 76
209: === Guest /proc/asound/cards ===
210: guest_aplay_rc=0
211: vchan_connected domid=412 fd_play=12 fd_rec=20
212: audio_summary pcm_bytes=1171720 stereo_frames=292930 nonzero_samples=219168 peak=19999 rms=14141.7 est_freq_hz=440.0 ctrl_cmds=['0x00010001']
213: test-net:1-1  USB_Storage: Linux Foundation Multifunction Composite Gadget  test-hvm-pv (attached)
214: Bus 001 Device 001: ID 1d6b:0002 Linux Foundation 2.0 root hub
215: Bus 001 Device 002: ID 0627:0001 Adomax Technology Co., Ltd QEMU Tablet
216: Bus 002 Device 001: ID 1d6b:0002 Linux Foundation 2.0 root hub
217: Bus 002 Device 002: ID 1d6b:0104 Linux Foundation Multifunction Composite Gadget
218: Bus 003 Device 001: ID 1d6b:0003 Linux Foundation 3.0 root hub
219: bm_guest_usb_payload=LAB-RUN-USB-PASSTHROUGH-OK
220: /bin/bash: line 15: syntax error near unexpected token `;'
221: --- Restoring stock xen-hvm-stubdom-linux{,-full}-4.3.4-1.fc41 under /root/e2e/LOCK ---
222: Verifying...                          ########################################
223: Preparing...                          ########################################
224: Updating / installing...
225: xen-hvm-stubdom-linux-full-4.3.4-1.fc4########################################
226: xen-hvm-stubdom-linux-4.3.4-1.fc41    ########################################
227: Cleaning up / removing...
228: xen-hvm-stubdom-linux-full-4.3.4-1.lab########################################
229: xen-hvm-stubdom-linux-4.3.4-1.labk6616########################################
230: bmhost_locked_rpm_V_clean=1
231: === Post-run cleanup on bmhost ===
232: usb_gadget_teardown=ok
233: bmhost_final_rpm_V_clean=1
...
```

## Nested: header, KSM note, versions: live/nested-four-arms.log

```text
1: host=dom0 boot_id=7aba5961-e69f-4cd4-8182-d3122fcd2991 date=2026-12-14T16:12:52Z ksm=0 note='nested lab, KSM on at L0'
2: xen-hypervisor-4.19.6-7.fc41.x86_64
3: kernel-qubes-vm-6.18.51-1.qubes.fc41.x86_64
4: kernel-qubes-vm-6.18.64-1.qubes.fc41.x86_64
5: qubes-core-dom0-4.3.53-1.fc41.noarch
...
```

## Nested: VLAN with 6.6.44: live/nested-four-arms.log

```text
67: --- Run CVE-2026-99805 + short-frame net-qube test on vif37.0 (offers_before=1) ---
68: short_6byte_send: rejected errno=22 (Invalid argument)
69: case=depth0_pre   depth=0  xid=0x31000000 frame_len=286 got_offer=True yiaddr=10.137.0.25
70: case=depth2_ok    depth=2  xid=0x31000002 frame_len=294 got_offer=True yiaddr=10.137.0.25
71: case=depth8_edge  depth=8  xid=0x31000008 frame_len=318 got_offer=True yiaddr=10.137.0.25
72: case=depth9_drop  depth=9  xid=0x31000009 frame_len=322 got_offer=True yiaddr=10.137.0.25
73: case=depth12_cve  depth=12 xid=0x3100000c frame_len=334 got_offer=True yiaddr=10.137.0.25
74: case=depth0_post  depth=0  xid=0x310000ff frame_len=286 got_offer=True yiaddr=10.137.0.25
75: stubdom_console_offers_delta=6 (before=1 after=7)
...
```

## Nested: QEMU sandbox in the console: live/nested-four-arms.log

```text
104: [2026-12-14 16:13:00] + qemu -sandbox 'on,obsolete=deny,elevateprivileges=deny,spawn=deny,resourcecontrol=deny' -chardev 'pipe,path=/tmp/qmp/qemu,id=m' -mon 'chardev=m,mode=control' -chardev 'socket,server,nowait,path=/tmp/qemu.qmp,id=m2' -
...
```

## Nested: 6.6.164 package, lease after 22 s: live/nested-four-arms.log

```text
150: xen-hvm-stubdom-linux-full-4.3.4-1.fc4########################################
151: xen-hvm-stubdom-linux-4.3.4-1.fc41    ########################################
152: xen-hvm-stubdom-linux-4.3.4-1.labk66164.fc41.x86_64
153: xen-hvm-stubdom-linux-full-4.3.4-1.labk66164.fc41.x86_64
154: 7427c1477813aa1f5a967434a84cae3edfa94ae281d24632e7f741385dfa3780  /usr/libexec/xen/boot/qemu-stubdom-linux-kernel
155: 54a15d4f21d769253fc5dc613b90525f257c39bca48d7170950b745fc880f9f8  /usr/libexec/xen/boot/qemu-stubdom-linux-full-kernel
156: guest_dhcp_ack_seen_at=22s
...
```

## Nested: 6.6.164 ping and VLAN: live/nested-four-arms.log

```text
187: --- Ping guest 10.137.0.25 from test-net ---
188: PING 10.137.0.25 (10.137.0.25) 56(84) bytes of data.
189: 64 bytes from 10.137.0.25: icmp_seq=1 ttl=64 time=15.1 ms
190: 64 bytes from 10.137.0.25: icmp_seq=2 ttl=64 time=6.40 ms
191: 
192: --- 10.137.0.25 ping statistics ---
193: 2 packets transmitted, 2 received, 0% packet loss, time 1003ms
194: rtt min/avg/max/mdev = 6.395/10.722/15.050/4.327 ms
195: 30: vif39.0: <BROADCAST,MULTICAST,UP,LOWER_UP> mtu 1500 qdisc mq state UP mode DEFAULT group 2 qlen 1000
196:     link/ether fe:ff:ff:ff:ff:ff brd ff:ff:ff:ff:ff:ff
197:     RX:  bytes packets errors dropped  missed   mcast           
198:           2138      16      0       0       0       0 
199:     TX:  bytes packets errors dropped carrier collsns           
200:            894      11      0       0       0       0 
201: --- Run CVE-2026-99805 + short-frame net-qube test on vif39.0 (offers_before=1) ---
202: short_6byte_send: rejected errno=22 (Invalid argument)
203: case=depth0_pre   depth=0  xid=0x31000000 frame_len=286 got_offer=True yiaddr=10.137.0.25
204: case=depth2_ok    depth=2  xid=0x31000002 frame_len=294 got_offer=True yiaddr=10.137.0.25
205: case=depth8_edge  depth=8  xid=0x31000008 frame_len=318 got_offer=True yiaddr=10.137.0.25
206: case=depth9_drop  depth=9  xid=0x31000009 frame_len=322 got_offer=False yiaddr=None
207: case=depth12_cve  depth=12 xid=0x3100000c frame_len=334 got_offer=False yiaddr=None
208: case=depth0_post  depth=0  xid=0x310000ff frame_len=286 got_offer=True yiaddr=10.137.0.25
209: stubdom_console_offers_delta=4 (before=1 after=5)
...
```

## Nested: 6.18.62 arm start and 160 s timeout (last line): live/nested-four-arms.log

```text
275: ================================================================
276: ARM: 3-rebuilt-k61862 (2026-12-14T16:14:06Z)
277: ================================================================
278: Verifying...                          ########################################
279: Preparing...                          ########################################
280: Updating / installing...
281: xen-hvm-stubdom-linux-full-4.3.4-1.lab########################################
282: xen-hvm-stubdom-linux-4.3.4-1.labk6186########################################
283: Cleaning up / removing...
284: xen-hvm-stubdom-linux-full-4.3.4-1.lab########################################
285: xen-hvm-stubdom-linux-4.3.4-1.labk6616########################################
286: xen-hvm-stubdom-linux-4.3.4-1.labk61862.fc41.x86_64
287: xen-hvm-stubdom-linux-full-4.3.4-1.labk61862.fc41.x86_64
288: 250aefdf72c3f81b2b92f0def23b0649f5babf82dd063cc6743dbfa68544ba32  /usr/libexec/xen/boot/qemu-stubdom-linux-kernel
289: bf20eb56b55e5a3b6e1ebae7d35aae83cb975264b91d4bac5e47243e1eaf2188  /usr/libexec/xen/boot/qemu-stubdom-linux-full-kernel
290: WARN: guest_dhcp_ack timeout after 160s
...
```

## Nested 6.18.62 probe: kernel start, empty command line, ACK at 16:55:28, VLAN: live/nested-6.18.62-probe.log

```text
1: === lab dom0 k61862 header & warnings ===
2: [2026-12-14 16:14:12] Logfile Opened
3: [2026-12-14 16:14:12] Linux version 6.18.62-xen-stubdom (root@c983b9b5f5c2) (gcc (GCC) 14.3.1 20251022 (Red Hat 14.3.1-4), GNU ld version 2.43.1-14.fc41) #1 Mon Dec 14 10:16:44 UTC 2026
4: [2026-12-14 16:14:12] Command line: 
...
40: [2026-12-14 16:14:12] Booting kernel on Xen
41: [2026-12-14 16:14:12] Xen version: 4.19.6 (preserve-AD)
42: [2026-12-14 16:14:12] clocksource: refined-jiffies: mask: 0xffffffff max_cycles: 0xffffffff, max_idle_ns: 7645519600211568 ns
43: [2026-12-14 16:14:12] Kernel command line: 
44: [2026-12-14 16:14:12] random: crng init done
...
114: [2026-12-14 16:14:13] br0: port 2(vif40.0-emu) entered blocking state
115: [2026-12-14 16:14:13] br0: port 2(vif40.0-emu) entered forwarding state
116: [2026-12-14 16:55:28] udhcpd: sending OFFER to 10.137.0.25
117: [2026-12-14 16:55:28] udhcpd: sending ACK to 10.137.0.25
118: === Running probe on live k61862 emu (domids) ===
...
163: --- Run CVE-2026-99805 + short-frame net-qube test on vif41.0 (offers_before=1) ---
164: short_6byte_send: rejected errno=22 (Invalid argument)
165: case=depth0_pre   depth=0  xid=0x31000000 frame_len=286 got_offer=True yiaddr=10.137.0.25
166: case=depth2_ok    depth=2  xid=0x31000002 frame_len=294 got_offer=True yiaddr=10.137.0.25
167: case=depth8_edge  depth=8  xid=0x31000008 frame_len=318 got_offer=True yiaddr=10.137.0.25
168: case=depth9_drop  depth=9  xid=0x31000009 frame_len=322 got_offer=True yiaddr=10.137.0.25
169: case=depth12_cve  depth=12 xid=0x3100000c frame_len=334 got_offer=True yiaddr=10.137.0.25
170: case=depth0_post  depth=0  xid=0x310000ff frame_len=286 got_offer=True yiaddr=10.137.0.25
171: stubdom_console_offers_delta=6 (before=1 after=7)
...
```

## Nested: VLAN after the shipped package was installed again: live/nested-revert-arm.log

```text
63: --- Run CVE-2026-99805 + short-frame net-qube test on vif43.0 (offers_before=1) ---
64: short_6byte_send: rejected errno=22 (Invalid argument)
65: case=depth0_pre   depth=0  xid=0x31000000 frame_len=286 got_offer=True yiaddr=10.137.0.25
66: case=depth2_ok    depth=2  xid=0x31000002 frame_len=294 got_offer=True yiaddr=10.137.0.25
67: case=depth8_edge  depth=8  xid=0x31000008 frame_len=318 got_offer=True yiaddr=10.137.0.25
68: case=depth9_drop  depth=9  xid=0x31000009 frame_len=322 got_offer=True yiaddr=10.137.0.25
69: case=depth12_cve  depth=12 xid=0x3100000c frame_len=334 got_offer=True yiaddr=10.137.0.25
70: case=depth0_post  depth=0  xid=0x310000ff frame_len=286 got_offer=True yiaddr=10.137.0.25
71: stubdom_console_offers_delta=6 (before=1 after=7)
72: [2026-12-14 16:59:30] Linux version 6.6.44-xen-stubdom (mockbuild@85ab88a589c84a8aaf367fcfc0acd175) (gcc (GCC) 14.2.1 20250110 (Red Hat 14.2.1-7), GNU ld version 2.43-2.fc41) #1 Mon Mar 24 14:22:43 UTC 2025
...
```

## Nested: PV boot polls with 6.6.44: live/nested-topology-stock-pv.log

```text
1: host=dom0 boot_id=7aba5961-e69f-4cd4-8182-d3122fcd2991 date=2026-12-14T07:02:51Z ksm=0
2: xen-hvm-stubdom-linux-4.3.4-1.fc41.x86_64 xen-hvm-stubdom-linux-full-4.3.4-1.fc41.x86_64 xen-hypervisor-4.19.6-7.fc41.x86_64 kernel-qubes-vm-6.18.51-1.qubes.fc41.x86_64 kernel-qubes-vm-6.18.64-1.qubes.fc41.x86_64 qubes-core-dom0-4.3.53-1.fc
3: 8737a0dfc3ead2f87b6695f7f1ca1262c9d456051fca7c0a8f86426ed494d38d  /usr/libexec/xen/boot/qemu-stubdom-linux-kernel
4: 9ee5e67ea45d1b10c2523da33b7840775cd67b6d005caa756b0f24d777ed40f3  /usr/libexec/xen/boot/qemu-stubdom-linux-full-kernel
5: t=  11.8s stubdom=11 vif-state=none backend-id=none guest=10 guest-vif-state=none
6: t=  16.9s stubdom=11 vif-state=1 backend-id=9 guest=10 guest-vif-state=none
7: t=  19.7s stubdom=11 vif-state=4 backend-id=9 guest=10 guest-vif-state=none
8: t=  25.2s stubdom=11 vif-state=4 backend-id=9 guest=10 guest-vif-state=1
9: t=  98.0s stubdom=11 vif-state=none backend-id=none guest=10 guest-vif-state=1
10: t= 627.0s stubdom=11 vif-state=none backend-id=none guest=10 guest-vif-state=none
11: t= 643.9s qvm-start returned: Error: Cannot connect to qrexec agent for 600 seconds, see /var/log/xen/console/guest-test-hvm-pv.log for details 
...
```

## Nested: build without the parameter, console: live/nested-6.6.164-no-param-dm-console.log

```text
1: boot_id=7aba5961-e69f-4cd4-8182-d3122fcd2991 ksm=0 pkg=xen-hvm-stubdom-linux-4.3.4-1.labk66164nc.fc41.x86_64
2: [2026-12-14 15:39:19] Linux version 6.6.164-xen-stubdom (root@7b1e41fa5d21) (gcc (GCC) 14.3.1 20251022 (Red Hat 14.3.1-4), GNU ld version 2.43.1-14.fc41) #1 Mon Dec 14 07:08:28 UTC 2026
3: [2026-12-14 15:39:19] tsc: Fast TSC calibration failed
4: [2026-12-14 15:39:19] Kernel command line: clocksource=tsc 
5: [2026-12-14 15:39:19] NET: Registered PF_PACKET protocol family
6: [2026-12-14 15:39:20] qemu: warning: xen: failed to create ioreq server
7: [2026-12-14 15:39:20] xen be core: xs_mkdir device-model/30/backends/vkbd: failed
8: [2026-12-14 15:39:20] xen be core: xs_mkdir device-model/30/backends/vkbd: failed
...
```

## Nested: build without the parameter, dm args (-append, rtl8139), empty command line, no ping: live/nested-topology-6.6.164-no-param-emu.log

```text
77: == device model arguments (xenstore dm-argv of the guest)
78:   "-xen-domid"   "30"   "-no-shutdown"   "-nodefaults"   "-no-user-config"   "-name"   "test-hvm-emu"   "-display"   "none"   "-append"   "root=/dev/mapper/dmroot ro nomodeset console=hvc0 
79: rd_NO_PLYMOUTH rd.plymouth.enable=0 plymouth.enable=0 xen_privcmd.unrestricted console=ttyS0"   "-device"   "lsi53c895a"   "-nographic"   "-boot"   "order=dc"   "-device"   "usb-ehci,id=ehci"   
80: "-device"   "usb-tablet,bus=ehci.0"   "-device"   "rtl8139,id=nic0,netdev=net0,mac=00:16:3e:5e:6c:00"   "-netdev"   "type=tap,id=net0,ifname=vif30.0-emu,br=xenbr0,script=no,downscript=no"   
81: "-machine"   "xenfv,suppress-vmdesc=on"   "-qubes-audio:audiovm_xid=-1"   "-trace"   "xen_platform_log"   
82: "-qubes-net:client_ip=10.137.0.25,dns_0=10.139.1.1,dns_1=10.139.1.2,gw=10.137.0.23,netmask=255.255.255.255"   "-m"   "512"   "-drive"   
83: "file=/dev/xvda,if=ide,index=0,media=disk,format=host_device,cache=writeback"   "-drive"   "file=/dev/xvdb,if=ide,index=1,media=disk,format=host_device,cache=writeback"   "-drive"   
84: "file=/dev/xvdc,if=ide,index=2,media=disk,format=host_device,cache=writeback"   "-drive"   "file=/dev/xvdd,id=scsi0-hd3,format=host_device,if=none,readonly=on,cache=writeback"   "-device"   
85: "scsi-hd,drive=scsi0-hd3,scsi-id=3" 
86: == stubdomain console: kernel version, command line, network lines
87: [2026-12-14 15:39:19] Linux version 6.6.164-xen-stubdom (root@7b1e41fa5d21) (gcc (GCC) 14.3.1 20251022 (Red Hat 14.3.1-4), GNU ld version 2.43.1-14.fc41) #1 Mon Dec 14 07:08:28 UTC 2026
88: [2026-12-14 15:39:19] Command line: 
...
136: [2026-12-14 15:39:20] br0: port 2(vif30.0-emu) entered blocking state
137: [2026-12-14 15:39:20] br0: port 2(vif30.0-emu) entered forwarding state
138: == ping & guest control shell check from test-net
139: PING 10.137.0.25 (10.137.0.25) 56(84) bytes of data.
140: 
141: --- 10.137.0.25 ping statistics ---
142: 2 packets transmitted, 0 received, 100% packet loss, time 1026ms
143: 
144: Ncat: TIMEOUT.
...
```

## Nested: build with the parameter, command line, lease, ping, address: live/nested-topology-6.6.164-emu.log

```text
78: [2026-12-14 15:38:20] Command line: 
79: [2026-12-14 15:38:20] Kernel command line: clocksource=tsc xen_privcmd.unrestricted 
...
128: [2026-12-14 15:38:21] br0: port 2(vif28.0-emu) entered forwarding state
129: [2026-12-14 15:38:43] udhcpd: sending OFFER to 10.137.0.25
130: [2026-12-14 15:38:43] udhcpd: sending ACK to 10.137.0.25
131: == ping & guest control shell check from test-net
132: PING 10.137.0.25 (10.137.0.25) 56(84) bytes of data.
133: 64 bytes from 10.137.0.25: icmp_seq=1 ttl=64 time=10.9 ms
134: 64 bytes from 10.137.0.25: icmp_seq=2 ttl=64 time=7.65 ms
135: 
136: --- 10.137.0.25 ping statistics ---
137: 2 packets transmitted, 2 received, 0% packet loss, time 1002ms
138: rtt min/avg/max/mdev = 7.649/9.260/10.871/1.611 ms
139: Linux (none) 6.6.164-labguest #1 SMP PREEMPT_DYNAMIC Mon Dec 14 07:13:02 UTC 2026 x86_64 GNU/Linux
140: 1: lo: <LOOPBACK,UP,LOWER_UP> mtu 65536 qdisc noqueue qlen 1000
141:     inet 127.0.0.1/8 scope host lo
142:        valid_lft forever preferred_lft forever
143: 2: eth0: <BROADCAST,MULTICAST,UP,LOWER_UP> mtu 1500 qdisc pfifo_fast qlen 1000
144:     inet 10.137.0.25/32 scope global eth0
145:        valid_lft forever preferred_lft forever
146: ip=10.137.0.25 mask=255.255.255.255 router=10.137.0.23 dns=10.139.1.1 10.139.1.2 serverid=10.137.0.23 lease=864000
...
```

## Nested: template of the PV HVM: live/nested-topology-6.6.164-pv.log

```text
123: template              -  fedora-44-xfce
...
```

## Nested: regressions header, PV state -1, audio, USB, service qubes, restore: live/nested-regressions.log

```text
1: WORKING: LAB-RUN - lab-hvm-regressions
2: host=dom0 boot_id=7aba5961-e69f-4cd4-8182-d3122fcd2991 date=2026-12-14T17:52:44Z ksm=0 note='nested lab, KSM on at L0'
3: xen-hypervisor-4.19.6-7.fc41.x86_64
4: kernel-qubes-vm-6.18.51-1.qubes.fc41.x86_64
...
66: === STEP 4: PV-HVM Network Check ===
67: Idx BE Mac Addr.         handle state evt-ch   tx-/rx-ring-ref BE-path                       
68: 0   9  00:16:3e:5e:6c:00     0     4     -1   941/942         /local/domain/9/backend/vif/46/0
69: Idx BE Mac Addr.         handle state evt-ch   tx-/rx-ring-ref BE-path                       
70: 0   9  00:16:3e:5e:6c:00     0    -1     -1    -1/-1          /local/domain/9/backend/vif/47/0
...
79: --- 10.137.0.23 ping statistics ---
80: 2 packets transmitted, 2 received, 0% packet loss, time 1003ms
81: rtt min/avg/max/mdev = 1.470/1.797/2.125/0.327 ms
82: === STEP 5: Audio Passthrough Check (Guest ich6 ALSA -> QEMU -> Stubdom PulseAudio module-vchan-sink -> Xen vchan 4713/4714 -> audiovm) ===
83:  0 [Intel          ]: HDA-Intel - HDA Intel
84:                       HDA Intel at 0xf2010000 irq 63
85: === Guest /proc/asound/cards ===
86: guest_aplay_rc=0
87: vchan_connected domid=47 fd_play=12 fd_rec=20
88: audio_summary pcm_bytes=1173396 stereo_frames=293349 nonzero_samples=203630 peak=19999 rms=14141.7 est_freq_hz=440.0 ctrl_cmds=['0x00010001']
89: === STEP 6: USB Passthrough Check (qvm-usb attach -> qubes.USBAttach -> stubdom usb-import + vhci_hcd -> mdev qusb.sh -> QEMU QMP xhci.0 -> Guest) ===
90: test-net:1-1  USB_Storage: Linux Foundation Multifunction Composite Gadget  test-hvm-pv (attached)
91: Bus 001 Device 001: ID 1d6b:0002 Linux Foundation 2.0 root hub
92: Bus 001 Device 002: ID 0627:0001 Adomax Technology Co., Ltd QEMU Tablet
93: Bus 002 Device 001: ID 1d6b:0002 Linux Foundation 2.0 root hub
94: Bus 002 Device 002: ID 1d6b:0104 Linux Foundation Multifunction Composite Gadget
95: Bus 003 Device 001: ID 1d6b:0003 Linux Foundation 3.0 root hub
96: guest_usb_block_dev=/dev/disk/by-id/usb-Linux_File-Stor_Gadget_LABMSD0001-0:0 -> /dev/sda
97: guest_usb_payload=LAB-RUN-USB-PASSTHROUGH-OK
...
129: [2026-12-14 17:54:29] vhci_hcd vhci_hcd.0: pdev(0) rhport(0) sockfd(0)
130: [2026-12-14 17:54:29] vhci_hcd vhci_hcd.0: devid(65540) speed(3) speed_str(high-speed)
131: [2026-12-14 17:54:29] vhci_hcd vhci_hcd.0: Device attached
132: [2026-12-14 17:54:30] usb 1-1: new high-speed USB device number 2 using vhci_hcd
133: [2026-12-14 17:54:30] usb 1-1: SetAddress Request (2) to port 0
134: test-net:1-1  USB_Storage: Linux Foundation Multifunction Composite Gadget  test-hvm-pv (attached)
135: usb_gadget_teardown=ok
136: === STEP 7: Default HVM System Qubes (sys-net and sys-usb) Start Regression under rebuilt 6.6.164 ===
137: --- Starting sys-net (virt_mode=hvm) ---
138: Name                                        ID   Mem VCPUs	State	Time(s)
139: sys-net                                     48   984     2     r-----      51.8
140: sys-net-dm                                  49   144     1     -b----       2.6
141: sys-net
142: 6.18.64-1.qubes.fc41.x86_64
143: uid=0(root) gid=0(root) groups=0(root) context=unconfined_u:unconfined_r:unconfined_t:s0-s0:c0.c1023
144: [2026-12-14 17:54:47] Linux version 6.6.164-xen-stubdom (root@2ded33e6d0ee) (gcc (GCC) 14.3.1 20251022 (Red Hat 14.3.1-4), GNU ld version 2.43.1-14.fc41) #1 Mon Dec 14 06:58:50 UTC 2026
145: [2026-12-14 17:54:47] Command line: 
146: [2026-12-14 17:54:48] xen_netfront: Initialising Xen virtual ethernet driver
147: --- Starting sys-usb (virt_mode=hvm) ---
148: Name                                        ID   Mem VCPUs	State	Time(s)
149: sys-usb                                     50   284     2     r-----      44.9
150: sys-usb-dm                                  51   144     1     -b----       1.9
151: sys-usb
152: 6.18.64-1.qubes.fc41.x86_64
153: uid=0(root) gid=0(root) groups=0(root) context=unconfined_u:unconfined_r:unconfined_t:s0-s0:c0.c1023
154: [2026-12-14 17:55:42] Linux version 6.6.164-xen-stubdom (root@2ded33e6d0ee) (gcc (GCC) 14.3.1 20251022 (Red Hat 14.3.1-4), GNU ld version 2.43.1-14.fc41) #1 Mon Dec 14 06:58:50 UTC 2026
155: [2026-12-14 17:55:42] Command line: 
156: [2026-12-14 17:55:42] xen_netfront: Initialising Xen virtual ethernet driver
157: === ALL LAB HVM REGRESSION CHECKS PASSED (2026-12-14T17:56:31Z) ===
158: --- Cleanup & restore stock 6.6.44 RPMs in lab ---
159: usb_gadget_teardown=ok
160: Verifying...                          ########################################
161: Preparing...                          ########################################
162: Updating / installing...
163: xen-hvm-stubdom-linux-full-4.3.4-1.fc4########################################
164: xen-hvm-stubdom-linux-4.3.4-1.fc41    ########################################
165: Cleaning up / removing...
166: xen-hvm-stubdom-linux-full-4.3.4-1.lab########################################
167: xen-hvm-stubdom-linux-4.3.4-1.labk6616########################################
168: xen-hvm-stubdom-linux-4.3.4-1.fc41.x86_64
169: xen-hvm-stubdom-linux-full-4.3.4-1.fc41.x86_64
170: lab_rpm_V_clean=1
...
```

## Bare-metal script: set -e, the four test qubes, exit handler, USB step, last line: scripts/run_bare_metal.sh

```text
1: #!/bin/bash
2: set -euo pipefail
...
42: qvm-create --class AppVM --template fedora-44-xfce --label red \
43:     --property virt_mode=pvh --property provides_network=True --property netvm= \
44:     --property memory=800 --property maxmem=0 --property vcpus=2 "$NET"
45: 
46: qvm-create --class StandaloneVM --label red \
47:     --property virt_mode=hvm --property netvm="$NET" \
48:     --property kernel=labguest --property kernelopts="console=ttyS0" \
49:     --property memory=512 --property maxmem=0 --property vcpus=1 "$EMU"
50: qvm-features "$EMU" qrexec ''
51: qvm-features "$EMU" gui ''
52: qvm-features "$EMU" video-model none
53: 
54: qvm-create --class AppVM --template fedora-44-xfce --label red \
55:     --property virt_mode=hvm --property netvm="$NET" --property audiovm="$NET" \
56:     --property memory=1000 --property maxmem=0 --property vcpus=2 "$HVM"
57: qvm-features "$HVM" audio-model ich6
58: qvm-features "$HVM" stubdom-qrexec 1
59: 
60: qvm-create --class AppVM --template fedora-44-xfce --label red \
61:     --property virt_mode=hvm --property provides_network=True --property netvm= \
62:     --property memory=800 --property maxmem=0 --property vcpus=2 "$SYSHVM"
...
99:         echo "$(date -u +%FT%TZ) LAB-RUN SWAP END restored $(rpm -q xen-hvm-stubdom-linux xen-hvm-stubdom-linux-full | tr '\n' ' '); rpm-V=clean" >> /root/e2e/SWAP.log
100:     }
101:     trap restore_stock_locked EXIT
...
183:     qvm-usb attach "$HVM" "$USB_DEVID"
184:     qvm-usb ls "$NET"
185:     timeout 25 qvm-run -p -u root "$HVM" '
186:     set -e
187:     lsusb
188:     DEV=""
189:     for _ in $(seq 1 15); do
190:         for b in /dev/disk/by-id/*LABMSD0001*; do
191:             if [ -e "$b" ]; then DEV="$b"; break 2; fi
192:         done
193:         sleep 1
194:     done
195:     [ -n "$DEV" ]
196:     PAYLOAD=$(dd if="$DEV" bs=1 count=26 status=none)
197:     echo "bm_guest_usb_payload=$PAYLOAD"
198:     [ "$PAYLOAD" = "LAB-RUN-USB-PASSTHROUGH-OK" ]
199:     ' < /dev/null
200:     qvm-usb detach "$HVM" "$USB_DEVID"
201:     qvm-kill "$HVM"
...
212: echo "=== ALL BMHOST BARE-METAL CHECKS PASSED ($(date -u +%FT%TZ)) ==="
...
```

## Nested regression script: attach, read, detach, listing: scripts/run_regressions.sh

```text
90: echo "=== STEP 6: USB Passthrough Check (qvm-usb attach -> qubes.USBAttach -> stubdom usb-import + vhci_hcd -> mdev qusb.sh -> QEMU QMP xhci.0 -> Guest) ==="
91: qvm-usb attach test-hvm-pv "$USB_DEVID"
92: qvm-usb ls test-net
...
109: PAYLOAD=$(dd if="$DEV" bs=1 count=26 status=none)
110: echo "guest_usb_payload=$PAYLOAD"
111: [ "$PAYLOAD" = "LAB-RUN-USB-PASSTHROUGH-OK" ]
112: ' < /dev/null
113: 
114: echo "--- Stubdomain console USB/audio lines ---"
115: grep -a -E "vhci_hcd|usb|qusb|device_add|vchan|sink|Oops|BUG|WARNING" /var/log/xen/console/guest-test-hvm-pv-dm.log | tail -n 35 || true
116: 
117: qvm-usb detach test-hvm-pv "$USB_DEVID"
118: qvm-usb ls test-net
...
```

## Tone settings: scripts/gen_tone.py

```text
8: RATE = 44100
9: SECS = 2.5
10: FREQ = 440.0
11: AMP = 20000
...
```

## Probe wait per frame: scripts/net_tester.py

```text
67:     deadline = time.time() + 2.2
...
```

## Verifier: usbip at the three tags: source/verifier-kernel-tag-checks.log

```text
1: fetched from https://git.kernel.org/pub/scm/linux/kernel/git/stable/linux.git at 2026-12-14T20:47:57.309Z by host lanehost
2: 
3: usbip_common.c@v6.6.44:
4: 253: 	dev_dbg(dev, "   number_of_packets     :%d\n", urb->number_of_packets);
5: 274: 			 pdu->u.cmd_submit.number_of_packets,
6: 286: 			 pdu->u.ret_submit.number_of_packets,
7: 447: 		spdu->number_of_packets		= urb->number_of_packets;
8: 453: 		urb->number_of_packets      = spdu->number_of_packets;
9: 467: 		rpdu->number_of_packets = urb->number_of_packets;
10: 473: 		urb->number_of_packets = rpdu->number_of_packets;
11: 521: 		cpu_to_be32s(&pdu->number_of_packets);
12: 528: 		be32_to_cpus(&pdu->number_of_packets);
...
30: usbip_common.c@v6.6.164:
31: 253: 	dev_dbg(dev, "   number_of_packets     :%d\n", urb->number_of_packets);
32: 274: 			 pdu->u.cmd_submit.number_of_packets,
33: 286: 			 pdu->u.ret_submit.number_of_packets,
34: 447: 		spdu->number_of_packets		= urb->number_of_packets;
35: 453: 		urb->number_of_packets      = spdu->number_of_packets;
36: 467: 		rpdu->number_of_packets = urb->number_of_packets;
37: 474: 		 * The number_of_packets field determines the length of
38: 482: 		if (rpdu->number_of_packets < 0 ||
39: 483: 		    rpdu->number_of_packets > urb->number_of_packets)
40: 484: 			rpdu->number_of_packets = 0;
...
61: usbip_common.c@v6.18.62:
62: 253: 	dev_dbg(dev, "   number_of_packets     :%d\n", urb->number_of_packets);
63: 274: 			 pdu->u.cmd_submit.number_of_packets,
64: 286: 			 pdu->u.ret_submit.number_of_packets,
65: 447: 		spdu->number_of_packets		= urb->number_of_packets;
66: 453: 		urb->number_of_packets      = spdu->number_of_packets;
67: 467: 		rpdu->number_of_packets = urb->number_of_packets;
68: 474: 		 * The number_of_packets field determines the length of
69: 482: 		if (rpdu->number_of_packets < 0 ||
70: 483: 		    rpdu->number_of_packets > urb->number_of_packets)
71: 484: 			rpdu->number_of_packets = 0;
...
```

## Verifier: VLAN and usbip commit messages, 404 lookup, bare-metal host: source/verifier-kernel-tag-checks.log

```text
100: Subject: net: limit priority VLAN untag depth
101: 
102: The priority VLAN receive path can repeatedly remove VID 0 tags and retry
103: packet processing. Unlike the read-only VLAN protocol parser, this path has
104: no limit on the number of nested tags it consumes.
105: 
106: Each skb_vlan_untag() advances skb->data and resets header offsets. The
107: offsets are stored in 16-bit fields. With enough nested tags, the network
108: or transport offset can wrap. A later protocol handler can then derive a
109: large pull length from the wrapped offsets and access memory outside the
110: skb allocation.
111: 
112: Apply the existing VLAN_MAX_DEPTH limit to the exceptional VID 0 retry.
113: Count the tag already stored in skb VLAN metadata as the first level, then
114: stop before untagging a ninth level. Keep the accounting inside this
115: uncommon branch so the regular VLAN receive path is unaffected.
116: 
117: A single VID 0 priority tag before a real VLAN tag is valid. No normal
118: deployment was found that intentionally emits multiple consecutive VID 0
119: tags; permitting eight levels is therefore conservative.
120: 
121: The issue was found while researching the Linux network receive path for
122: Google kvmCTF, with OpenAI Codex (gpt-5.6-sol) assisting the analysis. The
123: affected path, reproducer and fix were manually reviewed and tested.
124: 
125: Fixes: 36b2f61a42c2 ("net: handle 802.1P vlan 0 packets properly")
126: Cc: stable@vger.kernel.org
127: 
128: == commit 2ab833a16a82
129: From 2ab833a16a825373aad2ba7d54b572b277e95b71 Mon Sep 17 00:00:00 2001
130: From: Nathan Rebello <nathan.c.rebello@gmail.com>
131: Date: Thu, 2 Apr 2026 04:52:59 -0400
132: Subject: usbip: validate number_of_packets in usbip_pack_ret_submit()
133: 
134: When a USB/IP client receives a RET_SUBMIT response,
135: usbip_pack_ret_submit() unconditionally overwrites
136: urb->number_of_packets from the network PDU. This value is
137: subsequently used as the loop bound in usbip_recv_iso() and
138: usbip_pad_iso() to iterate over urb->iso_frame_desc[], a flexible
139: array whose size was fixed at URB allocation time based on the
140: *original* number_of_packets from the CMD_SUBMIT.
141: 
142: A malicious USB/IP server can set number_of_packets in the response
143: to a value larger than what was originally submitted, causing a heap
144: out-of-bounds write when usbip_recv_iso() writes to
145: urb->iso_frame_desc[i] beyond the allocated region.
146: 
147: KASAN confirmed this with kernel 7.0.0-rc5:
148: 
149:   BUG: KASAN: slab-out-of-bounds in usbip_recv_iso+0x46a/0x640
150:   Write of size 4 at addr ffff888106351d40 by task vhci_rx/69
151: 
152:   The buggy address is located 0 bytes to the right of
153:    allocated 320-byte region [ffff888106351c00, ffff888106351d40)
154: 
155: The server side (stub_rx.c) and gadget side (vudc_rx.c) already
156: validate number_of_packets in the CMD_SUBMIT path since commits
157: c6688ef9f297 ("usbip: fix stub_rx: harden CMD_SUBMIT path to handle
158: malicious input") and b78d830f0049 ("usbip: fix vudc_rx: harden
159: 
160: == commit 93ccaf1c26e2
...
185: 
186: diff --git a/drivers/net/xen-netfront.c b/drivers/net/xen-netfront.c
187: index d269457e839ea90..fdcb91042f29060 100644
188: --- a/drivers/net/xen-netfront.c
189: +++ b/drivers/net/xen-netfront.c
190: @@ -1346,8 +1346,10 @@ err:
191: 
192: == commit 1879319d79f8
193: HTTP 404
194: 
195: bmhost
196: 3b9fd373-11cb-4d5b-96c0-b7f82e6a8b4d
197: xen-hvm-stubdom-linux-4.3.4-1.fc41.x86_64
198: xen-hvm-stubdom-linux-full-4.3.4-1.fc41.x86_64
199: 0
...
```

## Verifier: searches, shipped kernels on bare metal, VLAN and netfront at tags: source/verifier-search-and-tag-checks.log

```text
1: host lanehost, 2026-12-14T20:49:08.743Z
2: 
3: ERR ReferenceError: plain is not defined
4: 
5: ERR ReferenceError: plain is not defined
6: 
7: ERR ReferenceError: plain is not defined
8: 
9: ERR ReferenceError: plain is not defined
10: 
11: ERR ReferenceError: plain is not defined
12: 
13: GH search [repo:QubesOS/qubes-vmm-xen-stubdom-linux is:pr 6.6] total=0
14: 
15: 
16: GH search [repo:QubesOS/qubes-issues stubdomain kernel usbip] total=2
17:   https://github.com/QubesOS/qubes-issues/issues/2809 [open] ReactOS template
18:   https://github.com/QubesOS/qubes-issues/issues/7118 [closed] Some USB storage devices cannot be attached to VM because of VHCI controller does not support streams. 
19: 
20: GH search [repo:QubesOS/qubes-issues stubdom linux 6.6.44] total=3
21:   https://github.com/QubesOS/qubes-issues/issues/11325 [open] xen-hypervisor: ioreq legacy GFN P2M re-insertion after XENMEM_decrease_reservation leaves freed host page mapped R/W [sec:high]
22:   https://github.com/QubesOS/qubes-issues/issues/4775 [open] Upstream Linux-based stubdomain to Xen and Qemu
23:   https://github.com/QubesOS/qubes-issues/issues/9853 [closed] SR-IOV slice passthrough: libxenlight reports failed to create domain, device model not starting, error -9
24: 
25: GH search [repo:QubesOS/qubes-issues xen_privcmd.unrestricted stubdom] total=0
26: 
27: 
28: GH search [repo:QubesOS/qubes-vmm-xen-stubdom-linux privcmd unrestricted] total=0
29: 
30: 
31: -r--r--r-- 1 root root 2868224 Mar 24  2025 /usr/libexec/xen/boot/qemu-stubdom-linux-kernel
32: Linux version 6.6.44-xen-stubdom (mockbuild@85ab88a589c84a8aaf367fcfc0acd175) (gcc (GCC) 14.2.
33: usbip/vhci strings: []
34: -r--r--r-- 1 root root 2966528 Mar 24  2025 /usr/libexec/xen/boot/qemu-stubdom-linux-full-kernel
35: Linux version 6.6.44-xen-stubdom (mockbuild@85ab88a589c84a8aaf367fcfc0acd175) (gcc (GCC) 14.2.
36: usbip/vhci strings: ['vhci_hcd']
37: 
38: 
39: === rerun of tag checks 2026-12-14T20:49:50.983Z
40: dev.c@v6.6.44 VLAN_MAX_DEPTH refs=0
41: 5463: 	}
42: 5464: 
43: 5465: 	if (unlikely(skb_vlan_tag_present(skb)) && !netdev_uses_dsa(skb->dev)) {
44: 5466: check_vlan_id:
45: 5467: 		if (skb_vlan_tag_get_id(skb)) {
46: 5468: 			/* Vlan id is non 0 and vlan_do_receive() above couldn't
47: 5469: 			 * find vlan device.
48: 5470: 			 */
49: 5471: 			skb->pkt_type = PACKET_OTHERHOST;
50: 5472: 		} else if (eth_type_vlan(skb->protocol)) {
51: 5473: 			/* Outer header is 802.1P with vlan 0, inner header is
52: 5474: 			 * 802.1Q or 802.1AD and vlan_do_receive() above could
53: 5475: 			 * not find vlan dev for vlan id 0.
54: 5476: 			 */
55: 5477: 			__vlan_hwaccel_clear_tag(skb);
56: 5478: 			skb = skb_vlan_untag(skb);
57: 5479: 			if (unlikely(!skb))
58: 5480: 				goto out;
59: 5481: 			if (vlan_do_receive(&skb))
60: 5482: 				/* After stripping off 802.1P header with vlan 0
61: 
62: dev.c@v6.6.164 VLAN_MAX_DEPTH refs=1
63: 5635: 	if (unlikely(skb_vlan_tag_present(skb)) && !netdev_uses_dsa(skb->dev)) {
64: 5636: 		unsigned int priority_tag_depth = 1;
65: 5637: 
66: 5638: check_vlan_id:
67: 5639: 		if (skb_vlan_tag_get_id(skb)) {
68: 5640: 			/* Vlan id is non 0 and vlan_do_receive() above couldn't
69: 5641: 			 * find vlan device.
70: 5642: 			 */
71: 5643: 			skb->pkt_type = PACKET_OTHERHOST;
72: 5644: 		} else if (eth_type_vlan(skb->protocol)) {
73: 5645: 			/* Outer header is 802.1P with vlan 0, inner header is
74: 5646: 			 * 802.1Q or 802.1AD and vlan_do_receive() above could
75: 5647: 			 * not find vlan dev for vlan id 0.
76: 5648: 			 */
77: 5649: 			if (unlikely(priority_tag_depth >= VLAN_MAX_DEPTH))
78: 5650: 				goto drop;
79: 5651: 
80: 5652: 			priority_tag_depth++;
81: 5653: 			__vlan_hwaccel_clear_tag(skb);
82: 5654: 			skb = skb_vlan_untag(skb);
83: 
84: dev.c@v6.18.62 VLAN_MAX_DEPTH refs=0
85: 6074: 	}
86: 6075: 
87: 6076: 	if (unlikely(skb_vlan_tag_present(skb)) && !netdev_uses_dsa(skb->dev)) {
88: 6077: check_vlan_id:
89: 6078: 		if (skb_vlan_tag_get_id(skb)) {
90: 6079: 			/* Vlan id is non 0 and vlan_do_receive() above couldn't
91: 6080: 			 * find vlan device.
92: 6081: 			 */
93: 6082: 			skb->pkt_type = PACKET_OTHERHOST;
94: 6083: 		} else if (eth_type_vlan(skb->protocol)) {
95: 6084: 			/* Outer header is 802.1P with vlan 0, inner header is
96: 6085: 			 * 802.1Q or 802.1AD and vlan_do_receive() above could
97: 6086: 			 * not find vlan dev for vlan id 0.
98: 6087: 			 */
99: 6088: 			__vlan_hwaccel_clear_tag(skb);
100: 6089: 			skb = skb_vlan_untag(skb);
101: 6090: 			if (unlikely(!skb))
102: 6091: 				goto out;
103: 6092: 			if (vlan_do_receive(&skb))
104: 6093: 				/* After stripping off 802.1P header with vlan 0
105: 
106: netfront@v6.6.44:
107: 1334: 
108: 1335: 		if (unlikely(xennet_fill_frags(queue, skb, &tmpq)))
109: 1336: 			goto err;
110: 1337: 
111: 1338: 		if (rx->flags & XEN_NETRXF_csum_blank)
112: 1339: 			skb->ip_summed = CHECKSUM_PARTIAL;
113: 1340: 		else if (rx->flags & XEN_NETRXF_data_validated)
114: 1341: 			skb->ip_summed = CHECKSUM_UNNECESSARY;
115: 
116: netfront@v6.6.164:
117: 1347: 
118: 1348: 		if (unlikely(xennet_fill_frags(queue, skb, &tmpq))) {
119: 1349: 			__skb_queue_head(&tmpq, skb);
120: 1350: 			goto err;
121: 1351: 		}
122: 1352: 
123: 1353: 		if (rx->flags & XEN_NETRXF_csum_blank)
124: 1354: 			skb->ip_summed = CHECKSUM_PARTIAL;
125: 
126: netfront@v6.18.62:
127: 1348: 
128: 1349: 		if (unlikely(xennet_fill_frags(queue, skb, &tmpq))) {
129: 1350: 			__skb_queue_head(&tmpq, skb);
130: 1351: 			goto err;
131: 1352: 		}
132: 1353: 
133: 1354: 		if (rx->flags & XEN_NETRXF_csum_blank)
134: 1355: 			skb->ip_summed = CHECKSUM_PARTIAL;
...
```

## Verifier: stubdomain repository: source/verifier-repo-checks.log

```text
1: host=labhost boot_id=4dbd51d9-8c1c-46a5-88a0-5e36cbfc7725 date=2026-12-14T20:47:12Z
2: repos/hardened-kernel
3: repos/qubes-gui-agent-xen-hvm-stubdom
4: repos/qubes-linux-kernel
5: repos/qubes-vmm-xen-stubdom-linux
6: * main
7:   remotes/origin/HEAD -> origin/main
8:   remotes/origin/hw42/test/linux-stubdom
9:   remotes/origin/hw42/wip/linux-stubdom
10:   remotes/origin/main
11:   remotes/origin/master
12:   remotes/origin/master-staging
13:   remotes/origin/release3.2
14:   remotes/origin/release4.0
15:   remotes/origin/release4.1
16: == origin/release4.3 45b6b86
17: 4.3.4
18: 18:    https://kernel.org/pub/linux/kernel/v$(firstword $(subst ., ,$(LINUX_VERSION))).x/linux-$(LINUX_VERSION).tar.sign \
19: 9:	linux-$(LINUX_VERSION).tar \
20: 292:build/linux/.extracted: linux-$(LINUX_VERSION).tar
21: 2:LINUX_VERSION := 6.6.44
22: linux/config/05-base
23: linux/config/10-xen
24: linux/config/20-qemu
25: linux/config/30-boot-img
26: linux/config/40-mem
27: linux/config/50-full
28: -- VHCI/USBIP/VLAN:
29: origin/release4.3:linux/config/05-base:85:CONFIG_CMDLINE_BOOL=y
30: origin/release4.3:linux/config/05-base:86:CONFIG_CMDLINE="clocksource=tsc"
31: origin/release4.3:linux/config/20-qemu:12:CONFIG_BRIDGE=y
32: origin/release4.3:linux/config/50-full:4:CONFIG_USBIP_CORE=y
33: origin/release4.3:linux/config/50-full:5:CONFIG_USBIP_VHCI_HCD=y
34: origin/release4.3:linux/config/50-full:6:CONFIG_USBIP_VHCI_HC_PORTS=8
35: origin/release4.3:linux/config/50-full:7:CONFIG_USBIP_VHCI_NR_HCS=1
36: == origin/main 33cfacf
37: 4.4.0
38: 18:    https://kernel.org/pub/linux/kernel/v$(firstword $(subst ., ,$(LINUX_VERSION))).x/linux-$(LINUX_VERSION).tar.sign \
39: 9:	linux-$(LINUX_VERSION).tar \
40: 298:build/linux/.extracted: linux-$(LINUX_VERSION).tar
41: 2:LINUX_VERSION := 6.18.62
42: linux/config/05-base
43: linux/config/10-xen
44: linux/config/20-qemu
45: linux/config/30-boot-img
46: linux/config/40-mem
47: linux/config/50-full
48: -- VHCI/USBIP/VLAN:
49: origin/main:linux/config/05-base:94:CONFIG_CMDLINE_BOOL=y
50: origin/main:linux/config/05-base:95:CONFIG_CMDLINE="clocksource=tsc xen_privcmd.unrestricted"
51: origin/main:linux/config/20-qemu:12:CONFIG_BRIDGE=y
52: origin/main:linux/config/50-full:4:CONFIG_USBIP_CORE=y
53: origin/main:linux/config/50-full:5:CONFIG_USBIP_VHCI_HCD=y
54: origin/main:linux/config/50-full:6:CONFIG_USBIP_VHCI_HC_PORTS=8
55: origin/main:linux/config/50-full:7:CONFIG_USBIP_VHCI_NR_HCS=1
56: == linux clone
57: L=
...
```

## Branch heads 15 Dec and the parameter commit: source/stubdom-repo-heads.log

```text
1: checked 2026-12-15T15:15:31Z, clone fetched 2026-12-15 14:52:49.945557685 +0000
2: == origin/main 33cfacfd50a1 2026-11-29T13:24:56+01:00
3: 4.4.0
4: 2:LINUX_VERSION := 6.18.62
5: 94:CONFIG_CMDLINE_BOOL=y
6: 95:CONFIG_CMDLINE="clocksource=tsc xen_privcmd.unrestricted"
7: 4:CONFIG_USBIP_CORE=y
8: 5:CONFIG_USBIP_VHCI_HCD=y
9: 6:CONFIG_USBIP_VHCI_HC_PORTS=8
10: 7:CONFIG_USBIP_VHCI_NR_HCS=1
11: linux/patches/0001-tty-hvc-setup-hvc-consoles-in-RAW-mode-by-default.patch
12: linux/patches/0001-x86-CPU-AMD-fix-booting-on-Xen-PV-domU.patch
13: linux/patches/pci_op-cleanup.patch
14: linux/patches/series
15: == origin/release4.3 45b6b8687b08 2025-03-24T15:10:32+01:00
16: 4.3.4
17: 2:LINUX_VERSION := 6.6.44
18: 85:CONFIG_CMDLINE_BOOL=y
19: 86:CONFIG_CMDLINE="clocksource=tsc"
20: 4:CONFIG_USBIP_CORE=y
21: 5:CONFIG_USBIP_VHCI_HCD=y
22: 6:CONFIG_USBIP_VHCI_HC_PORTS=8
23: 7:CONFIG_USBIP_VHCI_NR_HCS=1
24: linux/patches/0001-tty-hvc-setup-hvc-consoles-in-RAW-mode-by-default.patch
25: linux/patches/pci_op-cleanup.patch
26: linux/patches/series
27: == commits on main that add xen_privcmd.unrestricted to linux/config/05-base:
28: 75aa467 2026-11-19T00:02:49+01:00 Update to Linux 6.18.62
29: == same on release4.3:
30: (none above means none)
31: == qubes-linux-kernel 97e801b:
32: 97e801b 2026-05-03T12:25:15+02:00 Enable xen_privcmd.unrestricted for inter-vm communication to work
...
```

## privcmd parameter by 6.6.y tag and its commits: source/privcmd-version-check.log

```text
1: fetched from https://git.kernel.org/pub/scm/linux/kernel/git/stable/linux.git at 2026-12-15T15:10:24Z
2: drivers/xen/privcmd.c@v6.6.44: 'unrestricted' hits: 0
3: drivers/xen/privcmd.c@v6.6.164: 'unrestricted' hits: 5
4: drivers/xen/privcmd.c@v6.6.104: 'unrestricted' hits: 0
5: drivers/xen/privcmd.c@v6.6.134: 'unrestricted' hits: 5
6: drivers/xen/privcmd.c@v6.6.119: 'unrestricted' hits: 0
7: drivers/xen/privcmd.c@v6.6.126: 'unrestricted' hits: 0
8: drivers/xen/privcmd.c@v6.6.130: 'unrestricted' hits: 5
9: drivers/xen/privcmd.c@v6.6.128: 'unrestricted' hits: 0
10: drivers/xen/privcmd.c@v6.6.129: 'unrestricted' hits: 0
11: first tag with the parameter: v6.6.130 (v6.6.129 has none)
12: v6.6.130 69: static bool unrestricted;
13: v6.6.130 70: module_param(unrestricted, bool, 0);
14: v6.6.130 71: MODULE_PARM_DESC(unrestricted,
15: v6.6.130 1310: 	if (unrestricted) {
16: v6.6.130 1312: 			pr_warn("Kernel is locked down, parameter \"unrestricted\" ignored\n");
17: 
18: == log of drivers/xen/privcmd.c at v6.6.130 (newest first)
19: 1dacf6b3718a xen/privcmd: add boot control for restricted usage in domU
20: 1879319d790f xen/privcmd: restrict usage in unprivileged domU
21: e997b357b13a xen: privcmd: Fix possible access to a freed kirqfd instance
22: c2775ae4d922 xen: privcmd: Switch from mutex to spinlock for irqfds
23: 
24: == commit 1dacf6b3718a (adds 'unrestricted')
25: From 1dacf6b3718a356428f0e31300fb7b9e5fc6e347 Mon Sep 17 00:00:00 2001
26: From: Juergen Gross <jgross@suse.com>
27: Date: Tue, 14 Oct 2025 13:28:15 +0200
28: Subject: xen/privcmd: add boot control for restricted usage in domU
29: commit 1613462be621ad5103ec338a7b0ca0746ec4e5f1 upstream.
30: When running in an unprivileged domU under Xen, the privcmd driver
31: is restricted to allow only hypercalls against a target domain, for
32: which the current domU is acting as a device model.
33: Add a boot parameter "unrestricted" to allow all hypercalls (the
34: hypervisor will still refuse destructive hypercalls affecting other
35: guests).
36: Make this new parameter effective only in case the domU wasn't started
37: using secure boot, as otherwise hypercalls targeting the domU itself
38: might result in violating the secure boot functionality.
39: This is achieved by adding another lockdown reason, which can be
40: tested to not being set when applying the "unrestricted" option.
41: This is part of XSA-482
42: Signed-off-by: Juergen Gross <jgross@suse.com>
43: Signed-off-by: Greg Kroah-Hartman <gregkh@linuxfoundation.org>
...
```

## Network limits by 6.18.y tag: source/stable-6.18-check.log

```text
1: fetched from https://git.kernel.org/pub/scm/linux/kernel/git/stable/linux.git at 2026-12-15T15:15:27Z
2: net/core/dev.c@v6.18.62: priority_tag_depth=0 SKB_MAX_RX_HEADROOM=0
3: net/core/dev.c@v6.18.63: priority_tag_depth=3 SKB_MAX_RX_HEADROOM=0
4: net/core/dev.c@v6.18.64: priority_tag_depth=3 SKB_MAX_RX_HEADROOM=0
5: net/core/dev.c@v6.18.65: priority_tag_depth=3 SKB_MAX_RX_HEADROOM=0
6: net/core/dev.c@v6.18.66: priority_tag_depth=3 SKB_MAX_RX_HEADROOM=0
7: net/core/dev.c@v6.18.67: priority_tag_depth=3 SKB_MAX_RX_HEADROOM=1
8: net/core/dev.c@v6.18.68: priority_tag_depth=3 SKB_MAX_RX_HEADROOM=1
9: v6.18.69: no such tag (or fetch failed)
...
```

## Headroom limit at the three tags and its commit: source/headroom-check.log

```text
1: fetched from https://git.kernel.org/pub/scm/linux/kernel/git/stable/linux.git at 2026-12-15T15:09:43Z
2: 
3: include/linux/skbuff.h@v6.6.44: 146452 bytes, SKB_MAX_RX_HEADROOM hits: 0
4: net/core/dev.c@v6.6.44: 299774 bytes, SKB_MAX_RX_HEADROOM hits: 0
5: 
6: include/linux/skbuff.h@v6.6.164: 150739 bytes, SKB_MAX_RX_HEADROOM hits: 1
7: 269: #define SKB_MAX_RX_HEADROOM	(U16_MAX / 2)
8: net/core/dev.c@v6.6.164: 313041 bytes, SKB_MAX_RX_HEADROOM hits: 1
9: 5525: 	if (unlikely(skb_headroom(skb) > SKB_MAX_RX_HEADROOM)) {
10: 
11: include/linux/skbuff.h@v6.18.62: 154249 bytes, SKB_MAX_RX_HEADROOM hits: 0
12: net/core/dev.c@v6.18.62: 345376 bytes, SKB_MAX_RX_HEADROOM hits: 0
13: 
14: == commit b10c986f1769
15: From b10c986f1769287270de248548476f6dc2275d59 Mon Sep 17 00:00:00 2001
16: From: Chris J Arges <carges@cloudflare.com>
17: Date: Wed, 18 Nov 2026 08:32:27 -0600
18: Subject: net: prevent receive header offset overflow during decapsulation
19: 
20: Repeated decapsulation can leave skb->data far from skb->head while
21: the remaining packet data is still valid. Since the skb header positions
22: are 16-bit offsets, a later header update can truncate and make header
23: access use unrelated bytes and eventually crash.
24: 
25: Limit receive headroom to 32 KiB. This is well beyond the headroom of
26: normal packets while allowing the networking stack to pull enough
27: headers in a single pass without overflowing 16-bit header offsets.
28: 
29: Tunnel decapsulation re-enters __netif_receive_skb_core(), so its check
30: protects nested IPIP and GRE. FOU and GUE bypass receive core, so check
31: their IPv4 and IPv6 resubmission paths too. Together, these checks
32: prevent 16-bit header-offset truncation in cases of repeated
33: decapsulation.
34: 
35: Report these rejections with the SKB_RX_HEADROOM drop reason.
36: 
37: Fixes: 1a37e412a022 ("net: Use 16bits for *_headers fields of struct skbuff")
38: Cc: stable@kernel.org
39: Suggested-by: Eric Dumazet <edumazet@kernel.org>
40: Signed-off-by: Chris J Arges <carges@cloudflare.com>
41: Reviewed-by: Ido Schimmel <idosch@nvidia.com>
42: Link: https://patch.msgid.link/20261118-prevent_rx_header_offset_overflow-v1-1-92a5be55f994@cloudflare.com
43: Signed-off-by: Paolo Abeni <pabeni@redhat.com>
...
```

## Clean paths: R4.3 sources (16 Dec): source/clean-paths-check.log

```text
1: checked 2026-12-16T12:01:56Z in clones of the QubesOS repositories on GitHub
2: qubes-vmm-xen-stubdom-linux fetched 2026-12-16 08:55:14
3: qubes-core-admin fetched 2026-12-16 11:58:02
4: qubes-app-linux-usb-proxy fetched 2026-12-16 08:55:10
5: 
6: == qubes-vmm-xen-stubdom-linux origin/release4.3 = 45b6b8687b080947b2643910c5897ad3d95ddc50 (2025-03-24T15:10:32+01:00)
7: == qubes-core-admin origin/release4.3 = d092db8bd99f77b08eefa6e63e39b3313c26db34 (2026-12-12T20:05:59+01:00)
8: == qubes-app-linux-usb-proxy origin/release4.3 = ae8b6034f7c850afe231f787bdd4e210d3a30e41 (2026-12-08T17:27:04+01:00)
9: == qubes-vmm-xen-stubdom-linux origin/main = 33cfacfd50a1b22b1b72a77acc82c3218b1ee1b8 (2026-11-29T13:24:56+01:00)
10: 
11: == Submodules pinned by qubes-vmm-xen-stubdom-linux at release4.3
12: $ git -C qubes-vmm-xen-stubdom-linux ls-tree -r origin/release4.3 | grep ' commit '
13: 160000 commit 02c85aba6f2353fb12dad70b7304ed73807c7267	pulseaudio/gui-agent
14: 160000 commit 397b35c35d0c63d4dc3329db148d16385e91d756	qemu/gui-agent
15: 160000 commit fdd306fe4fe811c31819d7c64663cd64edcce4d0	qrexec
16: 160000 commit 59eed8958e4a891cb1003b94957707ebbee62592	usbproxy
17: 
18: == Which HVMs get the full stubdomain kernel (dom0 libvirt template)
19: $ git -C qubes-core-admin show origin/release4.3:templates/libvirt/xen.xml | sed -n '216,223p'
20: 216:                     {% if vm.stubdom_mem %}
21: 217:                         memory="{{ vm.stubdom_mem * 1024 -}}"
22: 218:                     {% endif %}
23: 219:                     {% if vm.features.check_with_template('audio-model', False)
24: 220:                     or vm.features.check_with_template('stubdom-qrexec', False) %}
25: 221:                         kernel="/usr/libexec/xen/boot/qemu-stubdom-linux-full-kernel"
26: 222:                         ramdisk="/usr/libexec/xen/boot/qemu-stubdom-linux-full-rootfs"
27: 223:                     {% endif %}
28: 
29: == Where dom0 sends a USB attach (USB proxy in dom0)
30: $ git -C qubes-app-linux-usb-proxy show origin/release4.3:qubesusbproxy/core3ext.py | sed -n '721,733p'
31: 721:             )
32: 722: 
33: 723:         stubdom_qrexec = (
34: 724:             vm.virt_mode == "hvm"
35: 725:             and vm.features.check_with_template("stubdom-qrexec", False)
36: 726:         )
37: 727: 
38: 728:         name = vm.name + "-dm" if stubdom_qrexec else vm.name
39: 729: 
40: 730:         extra_kwargs = {}
41: 731:         if stubdom_qrexec:
42: 732:             extra_kwargs["stubdom"] = True
43: 733: 
44: 
45: == The full flavor builds libusb and the qrexec agent
46: $ git -C qubes-vmm-xen-stubdom-linux show origin/release4.3:Makefile.stubdom | sed -n '24,43p'
47: 24: full: all
48: 25: 
49: 26: ifneq ($(filter full,$(MAKECMDGOALS)),)
50: 27:     PKG_CONFIG_LIBDIR=$(shell pwd)/build/pulseaudio:$(shell pwd)/build/libusb
51: 28:     export PKG_CONFIG_LIBDIR
52: 29:     QEMU_OPTIONS=--enable-libusb --enable-pa --audio-drv-list=pa
53: 30:     QEMU_EXTRA_CFLAGS+=-I$(shell pwd)/build/padist/usr/local/include \
54: 31: 	     -I$(shell pwd)/build/padist/usr/local/include/libusb-1.0
55: 32:     QEMU_EXTRA_LDFLAGS+=-Wl,-z,nodlopen -Wl,-z,nodump -Wl,-z,noexecstack \
56: 33: 		 -Wl,-rpath-link,$(shell pwd)/build/padist/lib/pulseaudio \
57: 34: 		 -L$(shell pwd)/build/padist/lib
58: 35:     ROOTFS_NAME=qemu-stubdom-linux-full-rootfs
59: 36:     KERNEL_NAME=qemu-stubdom-linux-full-kernel
60: 37:     KERNEL_CONFIG=[0-9][0-9]-*
61: 38:     FULL_BUILDDEPS=build/padist/usr/local/bin/pulseaudio \
62: 39: 		build/libusb/.installed \
63: 40: 		build/qrexec/agent/qrexec-agent
64: 41: else
65: 42:     QEMU_OPTIONS=--disable-libusb --audio-drv-list=
66: 43:     QEMU_EXTRA_CFLAGS=
67: 
68: == What the root file system installs, by flavor
69: $ git -C qubes-vmm-xen-stubdom-linux show origin/release4.3:rootfs/gen | sed -n '86,93p'
70: 86: if [[ -e "$PWD/build/qrexec/agent/qrexec-agent" ]]; then
71: 87: inst helpers/qusb.sh /bin/qusb.sh
72: 88: inst build/qrexec/agent/qrexec-agent /bin/qrexec-agent
73: 89: inst build/qrexec/agent/qrexec-client-vm /bin/qrexec-client-vm
74: 90: inst build/qrexec/agent/qrexec-fork-server /bin/qrexec-fork-server
75: 91: echo "root:x:0:0:root:/root:/bin/sh" > "$rootfs_dir"/etc/passwd
76: 92: echo "bus/usb/00[1-9]/00[2-9] 0:0 660 *sh /bin/qusb.sh" > "$rootfs_dir"/etc/mdev.conf
77: 93: fi
78: 
79: $ git -C qubes-vmm-xen-stubdom-linux show origin/release4.3:rootfs/gen | sed -n '111,115p'
80: 111: mkdir -p "$rootfs_dir"/etc/qubes-rpc
81: 112: inst "rootfs/qubes.SetAudioVM" /etc/qubes-rpc/qubes.SetAudioVM
82: 113: 
83: 114: ### Uncomment only for development
84: 115: #inst "rootfs/qubes.VMShell" /etc/qubes-rpc/qubes.VMShell
85: 
86: $ git -C qubes-vmm-xen-stubdom-linux show origin/release4.3:rootfs/gen | sed -n '133,141p'
87: 133: if [[ -e "$PWD/build/libusb/.installed" ]]; then
88: 134: ln -s tmp "$rootfs_dir"/var
89: 135: mkdir -p "$rootfs_dir"/etc/qubes-rpc
90: 136: mkdir -p "$rootfs_dir"/usr/lib/qubes
91: 137: inst usbproxy/src/usb-import /usr/lib/qubes/usb-import
92: 138: inst qrexec/lib/qubes-rpc-multiplexer /usr/lib/qubes/qubes-rpc-multiplexer
93: 139: inst usbproxy/qubes-rpc/qubes.USBAttach /etc/qubes-rpc/qubes.USBAttach
94: 140: chmod a+x "$rootfs_dir"/etc/qubes-rpc/qubes.USBAttach
95: 141: fi
96: 
97: == USB hot-plug helper
98: $ git -C qubes-vmm-xen-stubdom-linux show origin/release4.3:helpers/qusb.sh | sed -n '1,8p'
99: 1: #!/bin/sh
100: 2: 
101: 3: BUSID="busid-$MAJOR-$MINOR"
102: 4: if [ "$ACTION" == "bind" ]; then
103: 5:         echo '{ "execute": "device_add", "arguments": { "driver": "usb-host", "id": "'"$BUSID"'", "bus": "xhci.0" } }' > /tmp/qmp/qemu.in
104: 6: elif [ "$ACTION" == "unbind" ]; then
105: 7: 	echo '{ "execute": "device_del", "arguments": { "id": "'"$BUSID"'" } }' > /tmp/qmp/qemu.in
106: 8: else echo; fi
107: 
108: == Bridge and DHCP server in the stubdomain
109: $ git -C qubes-vmm-xen-stubdom-linux show origin/release4.3:rootfs/init | sed -n '74,102p'
110: 74: if test -e /sys/class/net/eth0; then
111: 75:     ip link set eth0 address fe:ff:ff:ff:ff:fe
112: 76:     ip addr flush eth0
113: 77:     ip link set eth0 up
114: 78:     brctl addbr br0
115: 79:     brctl addif br0 eth0
116: 80:     ip link set br0 up
117: 81:     net_dns_0=$(get_net_arg "dns_0")
118: 82:     net_dns_1=$(get_net_arg "dns_1")
119: 83:     net_client_ip=$(get_net_arg "client_ip")
120: 84:     net_netmask=$(get_net_arg "netmask")
121: 85:     net_gw=$(get_net_arg "gw")
122: 86:     udhcpd -f -I $net_gw - <<EOC &
123: 87: start $net_client_ip
124: 88: end $net_client_ip
125: 89: max_leases 1
126: 90: 
127: 91: interface br0
128: 92: 
129: 93: lease_file /dev/null
130: 94: 
131: 95: opt dns $net_dns_0 $net_dns_1
132: 96: opt subnet $net_netmask
133: 97: opt router $net_gw
134: 98: EOC
135: 99: else
136: 100:     echo "No network interface named eth0."
137: 101:     ls -l /sys/class/net/
138: 102: fi
139: 
140: $ git -C qubes-vmm-xen-stubdom-linux show origin/release4.3:rootfs/qemu-ifup | sed -n '1,7p'
141: 1: #!/bin/sh
142: 2: 
143: 3: ip link set "$1" down
144: 4: ip link set "$1" address fe:ff:ff:ff:ff:fd
145: 5: ip addr flush "$1"
146: 6: brctl addif br0 "$1"
147: 7: ip link set "$1" up
148: 
149: $ git -C qubes-vmm-xen-stubdom-linux grep -n -i -w -E 'stp|stp_state' origin/release4.3 -- rootfs helpers
150: (no match)
151: 
152: == QEMU sandbox and the control socket proxy
153: $ git -C qubes-vmm-xen-stubdom-linux show origin/release4.3:rootfs/init | sed -n '186,192p'
154: 186: # $dm_args and $kernel are separated with \n to allow for spaces in arguments.
155: 187: IFS=$'\n'
156: 188: set -f
157: 189: qemu -sandbox on,obsolete=deny,elevateprivileges=deny,spawn=deny,resourcecontrol=deny \
158: 190: -chardev pipe,path=/tmp/qmp/qemu,id=m -mon chardev=m,mode=control \
159: 191: -chardev socket,server,nowait,path=/tmp/qemu.qmp,id=m2 -mon chardev=m2,mode=control \
160: 192:     $dm_args $pa_args $usb_args $kernel &
161: 
162: $ git -C qubes-vmm-xen-stubdom-linux show origin/release4.3:rootfs/init | sed -n '211,212p'
163: 211: # FIXME: this assume dom0 as toolstack domain
164: 212: vchan-socket-proxy --mode=server --reconnect-marker=1 --verbose 0 $device_model/qmp-vchan /tmp/qemu.qmp &
165: 
166: == usb-import at the pinned usbproxy commit
167: $ git -C qubes-app-linux-usb-proxy show 59eed8958e4a891cb1003b94957707ebbee62592:src/usb-import | sed -n '76,82p'
168: 76: attach() {
169: 77:     local port="$1"
170: 78:     local remote_devid="$2"
171: 79:     local speed="$3"
172: 80:     # port sockfd devid speed
173: 81:     printf "%s %u %u %u" "$port" "0" "$remote_devid" "$speed" > $DEVPATH/attach
174: 82: }
175: 
176: $ git -C qubes-app-linux-usb-proxy show 59eed8958e4a891cb1003b94957707ebbee62592:src/usb-import | sed -n '117,146p'
177: 117: read untrusted_devid untrusted_speed untrusted_extra
178: 118: 
179: 119: # check for unexpected EOF
180: 120: if [ -z "$untrusted_devid" -a -z "$untrusted_speed" ]; then
181: 121:     echo "No device info received, connection failed, check backend side for details" >&2
182: 122:     exit 1
183: 123: fi
184: 124: 
185: 125: case "$untrusted_speed" in
186: 126:     1.5) speed=1 ;; # Low Speed
187: 127:     12)  speed=2 ;; # Full speed
188: 128:     480) speed=3 ;; # High Speed
189: 129:     53.3-480) speed=4 ;; # Wireless
190: 130:     5000) speed=5 ;; # Super Speed
191: 131:     10000) speed=5 ;; # Super Speed Plus (USB 3.1); Announce as USB 3.0 until USBIP get support
192: 132:     *) ERROR "Invalid speed \"$untrusted_speed\" received." \
193: 133:              "Expected \"1.5\", \"12\", \"480\", \"53.3-480\", \"5000\", \"10000\". " \
194: 134:              "If the remote side sent nothing, this could mean "\
195: 135:              "  - the device is invalid or unplugged" \
196: 136:              "  - the VM crashed" \
197: 137:              "  - qubes-usb-proxy is not installed" \
198: 138:              "  - ...";;
199: 139: esac
200: 140: # 32bit integer
201: 141: if [ "$untrusted_devid" -ge 0 -a "$untrusted_devid" -lt 4294967296 ]; then
202: 142:     devid="$untrusted_devid"
203: 143: else
204: 144:     ERROR "Invalid devid \"$untrusted_devid\"." \
205: 145:           "Expected 0 <= devid < 4294967296."
206: 146: fi
207: 
208: $ git -C qubes-app-linux-usb-proxy show 59eed8958e4a891cb1003b94957707ebbee62592:src/usb-import | sed -n '156,158p'
209: 156: kill -USR1 "$QREXEC_AGENT_PID" || exit 1
210: 157: 
211: 158: attach "$port" "$devid" "$speed" || exit 1
212: 
213: == BusyBox version set by qubes-vmm-xen-stubdom-linux at release4.3
214: $ git -C qubes-vmm-xen-stubdom-linux grep -n 'BUSYBOX_VERSION' origin/release4.3
215: origin/release4.3:Makefile:19:    https://busybox.net/downloads/busybox-$(BUSYBOX_VERSION).tar.bz2.sig \
216: origin/release4.3:Makefile.builder:10:	busybox-$(BUSYBOX_VERSION).tar.bz2 \
217: origin/release4.3:Makefile.stubdom:53:build/busybox/.extracted: busybox-$(BUSYBOX_VERSION).tar.bz2
218: origin/release4.3:Makefile.vars:3:BUSYBOX_VERSION := 1.36.1
219: origin/release4.3:rpm_spec/xen-hvm-stubdom-linux.spec.in:3:%define BUSYBOX_VERSION 1.36.1
...
```

## Kernel re-check: privcmd at 6.6.129 and 6.6.130, bridge spanning tree default: source/kernel-recheck.log

```text
1: fetched from https://git.kernel.org/pub/scm/linux/kernel/git/stable/linux.git at 2026-12-16T11:47:35Z
2: 
3: == Commits in the log of drivers/xen/privcmd.c at each tag (the four newest)
4: $ curl -sf 'https://git.kernel.org/pub/scm/linux/kernel/git/stable/linux.git/log/drivers/xen/privcmd.c?h=v6.6.129' | grep -oE '/commit/drivers/xen/privcmd.c\?h=v6.6.129&amp;id=[0-9a-f]{40}' | sed -E 's/.*id=([0-9a-f]{12}).*/\1/' | head -4
5: e997b357b13a
6: c2775ae4d922
7: 0d99e8c816ad
8: f8941e6c4c71
9: 
10: $ curl -sf 'https://git.kernel.org/pub/scm/linux/kernel/git/stable/linux.git/log/drivers/xen/privcmd.c?h=v6.6.130' | grep -oE '/commit/drivers/xen/privcmd.c\?h=v6.6.130&amp;id=[0-9a-f]{40}' | sed -E 's/.*id=([0-9a-f]{12}).*/\1/' | head -4
11: 1dacf6b3718a
12: 1879319d790f
13: e997b357b13a
14: c2775ae4d922
15: 
16: == Spanning tree state of a new Linux bridge (br_dev_setup)
17: $ curl -sf 'https://git.kernel.org/pub/scm/linux/kernel/git/stable/linux.git/plain/net/bridge/br_device.c?h=v6.6.44' | grep -n 'stp_enabled'
18: 529:	br->stp_enabled = BR_NO_STP;
19: 
20: $ curl -sf 'https://git.kernel.org/pub/scm/linux/kernel/git/stable/linux.git/plain/net/bridge/br_device.c?h=v6.18.62' | grep -n 'stp_enabled'
21: 519:	br->stp_enabled = BR_NO_STP;
22: 
...
```

## Disassembly: inputs and the usbip lines: source/disasm-usbip-full.log

```text
1: === STOCK 6.6.44 xen-hvm-stubdom-linux-full: usbip_pack_pdu & usbip_recv_iso ===
2: 
3: build/variants/stock/capture/full/vmlinux:     file format elf64-x86-64
...
76: ffffffff812151dd:	8b 57 20             	mov    0x20(%rdi),%edx
77: ffffffff812151e0:	89 96 9c 00 00 00    	mov    %edx,0x9c(%rsi)
...
118: === REBUILT 6.6.164 xen-hvm-stubdom-linux-full: usbip_pack_pdu & usbip_recv_iso ===
119: 
120: build/extract/vmlinux.k66164.full:     file format elf64-x86-64
...
193: ffffffff8121e760:	8b 57 20             	mov    0x20(%rdi),%edx
194: ffffffff8121e763:	85 d2                	test   %edx,%edx
195: ffffffff8121e765:	78 08                	js     0xffffffff8121e76f
196: ffffffff8121e767:	3b 96 9c 00 00 00    	cmp    0x9c(%rsi),%edx
197: ffffffff8121e76d:	7e 07                	jle    0xffffffff8121e776
198: ffffffff8121e76f:	31 d2                	xor    %edx,%edx
...
```

## Kernel configurations (grep)

```text
build/stock-6.6.44-full.config:103:# CONFIG_BPF_SYSCALL is not set
build/stock-6.6.44-full.config:378:CONFIG_CMDLINE_BOOL=y
build/stock-6.6.44-full.config:379:CONFIG_CMDLINE="clocksource=tsc"
build/stock-6.6.44-full.config:746:# CONFIG_IPV6 is not set
build/stock-6.6.44-full.config:750:# CONFIG_NETFILTER is not set
build/stock-6.6.44-full.config:758:CONFIG_STP=y
build/stock-6.6.44-full.config:759:CONFIG_BRIDGE=y
build/stock-6.6.44-full.config:764:# CONFIG_VLAN_8021Q is not set
build/stock-6.6.44-full.config:772:# CONFIG_NET_SCHED is not set
build/stock-6.6.44-full.config:1333:CONFIG_USBIP_VHCI_HCD=y
build/stock-6.6.44-std.config:103:# CONFIG_BPF_SYSCALL is not set
build/stock-6.6.44-std.config:378:CONFIG_CMDLINE_BOOL=y
build/stock-6.6.44-std.config:379:CONFIG_CMDLINE="clocksource=tsc"
build/stock-6.6.44-std.config:745:# CONFIG_IPV6 is not set
build/stock-6.6.44-std.config:749:# CONFIG_NETFILTER is not set
build/stock-6.6.44-std.config:757:CONFIG_STP=y
build/stock-6.6.44-std.config:758:CONFIG_BRIDGE=y
build/stock-6.6.44-std.config:763:# CONFIG_VLAN_8021Q is not set
build/stock-6.6.44-std.config:771:# CONFIG_NET_SCHED is not set
build/test-6.18.62-std.config:106:# CONFIG_BPF_SYSCALL is not set
build/test-6.18.62-std.config:373:CONFIG_CMDLINE_BOOL=y
build/test-6.18.62-std.config:374:CONFIG_CMDLINE="clocksource=tsc xen_privcmd.unrestricted"
build/test-6.18.62-std.config:799:# CONFIG_IPV6 is not set
build/test-6.18.62-std.config:803:# CONFIG_NETFILTER is not set
build/test-6.18.62-std.config:809:CONFIG_STP=y
build/test-6.18.62-std.config:810:CONFIG_BRIDGE=y
build/test-6.18.62-std.config:815:# CONFIG_VLAN_8021Q is not set
build/test-6.18.62-std.config:823:# CONFIG_NET_SCHED is not set
build/test-6.6.164-std.config:103:# CONFIG_BPF_SYSCALL is not set
build/test-6.6.164-std.config:377:CONFIG_CMDLINE_BOOL=y
build/test-6.6.164-std.config:378:CONFIG_CMDLINE="clocksource=tsc xen_privcmd.unrestricted"
build/test-6.6.164-std.config:745:# CONFIG_IPV6 is not set
build/test-6.6.164-std.config:749:# CONFIG_NETFILTER is not set
build/test-6.6.164-std.config:757:CONFIG_STP=y
build/test-6.6.164-std.config:758:CONFIG_BRIDGE=y
build/test-6.6.164-std.config:763:# CONFIG_VLAN_8021Q is not set
build/test-6.6.164-std.config:771:# CONFIG_NET_SCHED is not set
```

## Fix table counts (recomputed from source/fix-table.csv)

```text
bug_added_after values [('', 6164), ('yes', 427)]
std after 427 compiled-file 799 compiled-strict 778 reached 218 reached+cve 121 reached-nocve 97
  reach classes of reached [('GN', 183), ('N', 31), ('G', 4)]
  built classes of compiled-file [('yes', 558), ('header only', 192), ('yes: data or declarations only', 28), ('no: changed functions are configured out or not in 6.6.44', 21)]
  reached rows not built-yes [('yes', 218)]
full after 427 compiled-file 805 compiled-strict 784 reached 222 reached+cve 123 reached-nocve 99
  reach classes of reached [('GN', 151), ('GNU', 32), ('N', 31), ('U', 4), ('G', 4)]
  built classes of compiled-file [('yes', 564), ('header only', 192), ('yes: data or declarations only', 28), ('no: changed functions are configured out or not in 6.6.44', 21)]
  reached rows not built-yes [('yes', 222)]
```

## Fix table rows of the named CVEs (release, stable commit, CVE, subject, built/reach std, built/reach full)

```text
6.6.46 128e82e41cf7 CVE-2024-43883 usb: vhci-hcd: Do not drop references before new references are gained | no: file not - | yes U
6.6.67 fe9a8f5250ae CVE-2024-53240 xen/netfront: fix crash when removing device | yes N | yes N
6.6.136 885c8591784d CVE-2026-31607 usbip: validate number_of_packets in usbip_pack_ret_submit() | no: file not - | yes U
6.6.160 0542d213253e CVE-2026-98375 xen/netfront: drop RX packets with a short Ethernet header | yes N | yes N
6.6.160 5051df031144 CVE-2026-99057 xen/netfront: don't leak the skb when xennet_fill_frags() fails | yes N | yes N
6.6.163 052a62de6e46 CVE-2026-99805 net: limit priority VLAN untag depth | yes GN | yes GN
6.6.164 24c33bbd11c6 CVE-2026-143522 net: prevent receive header offset overflow during decapsulation | yes GN | yes GN
```

## Row 482 of the XSA table in the earlier proof folder

```text
482:| 482 | 2026-03-24 | Linux privcmd driver can circumvent kernel lockdown | Linux | - | INCLUDED | Linux: stable | Linux: in 6.18.20; note Qubes VM kernels boot with xen_privcmd.unrestricted | no |
```

## Qubes documentation, device handling security (fetched 16 Dec 2026)

> Attaching a USB device to a VM (USB passthrough) will expose your target qube to most of the security issues associated with the USB-stack.


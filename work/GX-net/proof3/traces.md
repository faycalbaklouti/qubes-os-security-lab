# Full test traces

Verbatim transcripts of each run (commands are in scripts/gx-net.sh). Raw console logs and dmesg are next to each transcript in logs/.

<details><summary>xen-netfront, before (stock): logs/netfront-stock-3/transcript.txt</summary>

```
[16:20:59] case=netfront variant=stock label=stock-3
Linux dom0 6.18.64-1.qubes.fc41.x86_64 #1 SMP PREEMPT_DYNAMIC Tue Nov 24 07:25:54 UTC 2026 x86_64 GNU/Linux
dom0_boot_id=2b9452b8-8c8e-474c-81a2-e988c10e27da
xen_version            : 4.19.6
xen_caps               : xen-3.0-x86_64 hvm-3.0-x86_32 hvm-3.0-x86_32p hvm-3.0-x86_64 
e2e-gx-nb|Running|10.137.0.45|-|7.4.0-rc6-gxnkstock|2|2000
e2e-gx-nf|Running|10.137.0.47|e2e-gx-nb|7.4.0-rc6-gxnkstock|2|2000
e2e-gx-nb kernel=7.4.0-rc6-gxnkstock kernelopts=swiotlb=2048
Linux e2e-gx-nb 7.4.0-rc6-gxnkstock #1 SMP PREEMPT_DYNAMIC Sat Dec 12 14:53:15 UTC 2026 x86_64 GNU/Linux
qube_boot_id=ee995f93-492c-4111-bd2b-f6e8509c5ffd
systemd.machine_id=<redacted> root=/dev/mapper/dmroot ro nomodeset console=hvc0 rd_NO_PLYMOUTH rd.plymouth.enable=0 plymouth.enable=0 xen_privcmd.unrestricted swiotlb=2048 selinux=1 security=selinux
CONFIG_KPROBES=y
CONFIG_XEN_NETDEV_FRONTEND=m
CONFIG_XEN_NETDEV_BACKEND=m
7.4.0-rc6-gxnkstock
e2e-gx-nf kernel=7.4.0-rc6-gxnkstock kernelopts=swiotlb=2048
Linux e2e-gx-nf 7.4.0-rc6-gxnkstock #1 SMP PREEMPT_DYNAMIC Sat Dec 12 14:53:15 UTC 2026 x86_64 GNU/Linux
qube_boot_id=1e035712-1d8c-46fb-bd46-82284d479616
systemd.machine_id=<redacted> root=/dev/mapper/dmroot ro nomodeset console=hvc0 rd_NO_PLYMOUTH rd.plymouth.enable=0 plymouth.enable=0 xen_privcmd.unrestricted swiotlb=2048 selinux=1 security=selinux
CONFIG_KPROBES=y
CONFIG_XEN_NETDEV_FRONTEND=m
CONFIG_XEN_NETDEV_BACKEND=m
7.4.0-rc6-gxnkstock
[16:21:00] load backend RX rewriter on vif1903.0 and passive frontend kprobe
Running as unit: gx-http.service; invocation ID: 0d7eb2950a9b43fd8a7eaf2992727c6b
active
[16:21:02] netfront iteration 1: 240 large pings plus a 100 MiB TCP transfer
PING 10.137.0.45 (10.137.0.45) 6000(6028) bytes of data.

--- 10.137.0.45 ping statistics ---
240 packets transmitted, 157 received, 34.5833% packet loss, time 1626ms
rtt min/avg/max/mdev = 0.157/0.273/0.526/0.073 ms
ifname=vif1903.0 active=1 batches=11624 multi_frames=3742 raced_slots=3323 bad_offset=4000 bad_status=3000
ifname=eth0 total_skbs=21610 multi_frag_skbs=2313 total_frags_checked=5629 oob_hits=7 last_oob_idx=1 last_oob_nr=2 last_oob_off=4000 last_oob_size=3000
[16:22:35] netfront iteration 2: 240 large pings plus a 100 MiB TCP transfer
PING 10.137.0.45 (10.137.0.45) 6000(6028) bytes of data.

--- 10.137.0.45 ping statistics ---
240 packets transmitted, 236 received, 1.66667% packet loss, time 1217ms
rtt min/avg/max/mdev = 0.159/0.286/0.697/0.061 ms
ifname=vif1903.0 active=1 batches=24244 multi_frames=7343 raced_slots=6556 bad_offset=4000 bad_status=3000
ifname=eth0 total_skbs=45370 multi_frag_skbs=4742 total_frags_checked=12352 oob_hits=16 last_oob_idx=1 last_oob_nr=2 last_oob_off=4000 last_oob_size=3000
[16:24:07] netfront iteration 3: 240 large pings plus a 100 MiB TCP transfer
PING 10.137.0.45 (10.137.0.45) 6000(6028) bytes of data.

--- 10.137.0.45 ping statistics ---
240 packets transmitted, 211 received, 12.0833% packet loss, time 1344ms
rtt min/avg/max/mdev = 0.166/0.259/0.497/0.050 ms
ifname=vif1903.0 active=1 batches=26307 multi_frames=7979 raced_slots=7120 bad_offset=4000 bad_status=3000
ifname=eth0 total_skbs=50101 multi_frag_skbs=5113 total_frags_checked=13527 oob_hits=17 last_oob_idx=1 last_oob_nr=2 last_oob_off=4000 last_oob_size=3000
[16:25:39] netfront iteration 4: 240 large pings plus a 100 MiB TCP transfer
PING 10.137.0.45 (10.137.0.45) 6000(6028) bytes of data.

--- 10.137.0.45 ping statistics ---
240 packets transmitted, 178 received, 25.8333% packet loss, time 1520ms
rtt min/avg/max/mdev = 0.166/0.295/1.136/0.094 ms
ifname=vif1903.0 active=1 batches=38405 multi_frames=11498 raced_slots=10269 bad_offset=4000 bad_status=3000
ifname=eth0 total_skbs=73375 multi_frag_skbs=7236 total_frags_checked=18923 oob_hits=23 last_oob_idx=1 last_oob_nr=2 last_oob_off=4000 last_oob_size=3000
[16:27:12] netfront iteration 5: 240 large pings plus a 100 MiB TCP transfer
PING 10.137.0.45 (10.137.0.45) 6000(6028) bytes of data.

--- 10.137.0.45 ping statistics ---
240 packets transmitted, 232 received, 3.33333% packet loss, time 1238ms
rtt min/avg/max/mdev = 0.196/0.349/1.123/0.176 ms
ifname=vif1903.0 active=1 batches=46139 multi_frames=13246 raced_slots=11790 bad_offset=4000 bad_status=3000
ifname=eth0 total_skbs=88507 multi_frag_skbs=8164 total_frags_checked=21319 oob_hits=27 last_oob_idx=1 last_oob_nr=2 last_oob_off=4000 last_oob_size=3000
final_backend_stats: ifname=vif1903.0 active=1 batches=46139 multi_frames=13246 raced_slots=11790 bad_offset=4000 bad_status=3000
final_frontend_stats: ifname=eth0 total_skbs=88507 multi_frag_skbs=8164 total_frags_checked=21319 oob_hits=27 last_oob_idx=1 last_oob_nr=2 last_oob_off=4000 last_oob_size=3000
[   24.731202] nb_rx_racer: loading out-of-tree module taints kernel.
[   24.731220] nb_rx_racer: module verification failed: signature and/or required key missing - tainting kernel
[   24.733235] nb_rx_racer:nb_rx_racer_init: started on vif1903.0 (2 queues) bad_offset=4000 bad_status=3000 delay_step_ns=250 max_delay_ns=30000
[   26.307910] nb_rx_racer:racer_thread: q0 slot=17 (frame 16..17) orig=(off=0,st=1514) -> bad=(off=4000,st=3000)
[   26.307933] nb_rx_racer:racer_thread: q0 slot=19 (frame 18..19) orig=(off=0,st=0) -> bad=(off=4000,st=3000)
[   26.312941] nb_rx_racer:racer_thread: q0 slot=22 (frame 20..22) orig=(off=0,st=1514) -> bad=(off=4000,st=3000)
[   26.322914] nb_rx_racer:racer_thread: q0 slot=31 (frame 30..31) orig=(off=0,st=0) -> bad=(off=4000,st=3000)
[   26.322937] nb_rx_racer:racer_thread: q0 slot=33 (frame 32..34) orig=(off=0,st=0) -> bad=(off=4000,st=3000)
[  489.601855] nb_rx_racer:nb_rx_racer_exit: stopped: batches=46139 multi_frames=13246 raced_slots=11790
[   15.501769] nf_rx_probe: loading out-of-tree module taints kernel.
[   15.501826] nf_rx_probe: module verification failed: signature and/or required key missing - tainting kernel
[   15.504639] nf_rx_probe: attached to gro_receive_skb for ifname=eth0
[   20.026274] nf_rx_probe: valid multi-frag sample frag[1/2] off=0 size=338 (off+size=338 <= PAGE_SIZE=4096) skb_len=4420
[   20.654015] nf_rx_probe: valid multi-frag sample frag[1/2] off=0 size=338 (off+size=338 <= PAGE_SIZE=4096) skb_len=4420
[   20.654102] nf_rx_probe: valid multi-frag sample frag[1/2] off=0 size=338 (off+size=338 <= PAGE_SIZE=4096) skb_len=4420
[   20.654597] nf_rx_probe: OOB hit #1 frag[1/2] off=4000 size=3000 (off+size=7000 > PAGE_SIZE=4096) skb_len=7082 data_len=6840
[   25.594528] nf_rx_probe: OOB hit #2 frag[1/2] off=4000 size=3000 (off+size=7000 > PAGE_SIZE=4096) skb_len=7082 data_len=6840
[   26.518127] nf_rx_probe: OOB hit #3 frag[1/2] off=4000 size=3000 (off+size=7000 > PAGE_SIZE=4096) skb_len=7082 data_len=6840
[   56.446462] nf_rx_probe: OOB hit #4 frag[1/2] off=4000 size=3000 (off+size=7000 > PAGE_SIZE=4096) skb_len=7082 data_len=6840
[   60.948194] nf_rx_probe: OOB hit #5 frag[1/2] off=4000 size=3000 (off+size=7000 > PAGE_SIZE=4096) skb_len=7082 data_len=6840
[   84.334127] nf_rx_probe: OOB hit #6 frag[1/2] off=4000 size=3000 (off+size=7000 > PAGE_SIZE=4096) skb_len=7082 data_len=6840
[   89.242095] nf_rx_probe: OOB hit #7 frag[1/2] off=4000 size=3000 (off+size=7000 > PAGE_SIZE=4096) skb_len=7082 data_len=6840
[  128.898228] nf_rx_probe: OOB hit #8 frag[1/2] off=4000 size=3000 (off+size=7000 > PAGE_SIZE=4096) skb_len=7082 data_len=6840
[  147.961649] nf_rx_probe: OOB hit #9 frag[1/2] off=4000 size=3000 (off+size=7000 > PAGE_SIZE=4096) skb_len=7082 data_len=6840
[  148.410023] nf_rx_probe: OOB hit #10 frag[1/2] off=4000 size=3000 (off+size=7000 > PAGE_SIZE=4096) skb_len=7082 data_len=6840
[  480.874181] nf_rx_probe: summary ifname=eth0 total_skbs=88507 multi_frag_skbs=8164 total_frags_checked=21319 oob_hits=27 last_oob=(off=4000,size=3000)
[16:28:46] netfront assertions passed
[16:28:48] e2e-gx-nb responsive; dmesg captured
[2026-12-12 16:21:01] [   24.731202] nb_rx_racer: loading out-of-tree module taints kernel.
[2026-12-12 16:21:01] [   24.731220] nb_rx_racer: module verification failed: signature and/or required key missing - tainting kernel
[2026-12-12 16:21:01] [   24.733235] nb_rx_racer:nb_rx_racer_init: started on vif1903.0 (2 queues) bad_offset=4000 bad_status=3000 delay_step_ns=250 max_delay_ns=30000
[2026-12-12 16:21:02] [   26.307910] nb_rx_racer:racer_thread: q0 slot=17 (frame 16..17) orig=(off=0,st=1514) -> bad=(off=4000,st=3000)
[2026-12-12 16:21:02] [   26.307933] nb_rx_racer:racer_thread: q0 slot=19 (frame 18..19) orig=(off=0,st=0) -> bad=(off=4000,st=3000)
[2026-12-12 16:21:02] [   26.312941] nb_rx_racer:racer_thread: q0 slot=22 (frame 20..22) orig=(off=0,st=1514) -> bad=(off=4000,st=3000)
[2026-12-12 16:21:02] [   26.322914] nb_rx_racer:racer_thread: q0 slot=31 (frame 30..31) orig=(off=0,st=0) -> bad=(off=4000,st=3000)
[2026-12-12 16:21:02] [   26.322937] nb_rx_racer:racer_thread: q0 slot=33 (frame 32..34) orig=(off=0,st=0) -> bad=(off=4000,st=3000)
[2026-12-12 16:28:45] [  489.601855] nb_rx_racer:nb_rx_racer_exit: stopped: batches=46139 multi_frames=13246 raced_slots=11790
[16:28:49] e2e-gx-nf responsive; dmesg captured
[   15.501769] nf_rx_probe: loading out-of-tree module taints kernel.
[2026-12-12 16:21:00] [   15.501826] nf_rx_probe: module verification failed: signature and/or required key missing - tainting kernel
[2026-12-12 16:21:00] [   15.504639] nf_rx_probe: attached to gro_receive_skb for ifname=eth0
[2026-12-12 16:21:05] [   20.026274] nf_rx_probe: valid multi-frag sample frag[1/2] off=0 size=338 (off+size=338 <= PAGE_SIZE=4096) skb_len=4420
[2026-12-12 16:21:05] [   20.654015] nf_rx_probe: valid multi-frag sample frag[1/2] off=0 size=338 (off+size=338 <= PAGE_SIZE=4096) skb_len=4420
[2026-12-12 16:21:05] [   20.654102] nf_rx_probe: valid multi-frag sample frag[1/2] off=0 size=338 (off+size=338 <= PAGE_SIZE=4096) skb_len=4420
[2026-12-12 16:21:05] [   20.654597] nf_rx_probe: OOB hit #1 frag[1/2] off=4000 size=3000 (off+size=7000 > PAGE_SIZE=4096) skb_len=7082 data_len=6840
[2026-12-12 16:21:10] [   25.594528] nf_rx_probe: OOB hit #2 frag[1/2] off=4000 size=3000 (off+size=7000 > PAGE_SIZE=4096) skb_len=7082 data_len=6840
[2026-12-12 16:21:11] [   26.518127] nf_rx_probe: OOB hit #3 frag[1/2] off=4000 size=3000 (off+size=7000 > PAGE_SIZE=4096) skb_len=7082 data_len=6840
[2026-12-12 16:21:41] [   56.446462] nf_rx_probe: OOB hit #4 frag[1/2] off=4000 size=3000 (off+size=7000 > PAGE_SIZE=4096) skb_len=7082 data_len=6840
[2026-12-12 16:21:46] [   60.948194] nf_rx_probe: OOB hit #5 frag[1/2] off=4000 size=3000 (off+size=7000 > PAGE_SIZE=4096) skb_len=7082 data_len=6840
[2026-12-12 16:22:09] [   84.334127] nf_rx_probe: OOB hit #6 frag[1/2] off=4000 size=3000 (off+size=7000 > PAGE_SIZE=4096) skb_len=7082 data_len=6840
[2026-12-12 16:22:14] [   89.242095] nf_rx_probe: OOB hit #7 frag[1/2] off=4000 size=3000 (off+size=7000 > PAGE_SIZE=4096) skb_len=7082 data_len=6840
[2026-12-12 16:22:54] [  128.898228] nf_rx_probe: OOB hit #8 frag[1/2] off=4000 size=3000 (off+size=7000 > PAGE_SIZE=4096) skb_len=7082 data_len=6840
[2026-12-12 16:23:13] [  147.961649] nf_rx_probe: OOB hit #9 frag[1/2] off=4000 size=3000 (off+size=7000 > PAGE_SIZE=4096) skb_len=7082 data_len=6840
[2026-12-12 16:23:13] [  148.410023] nf_rx_probe: OOB hit #10 frag[1/2] off=4000 size=3000 (off+size=7000 > PAGE_SIZE=4096) skb_len=7082 data_len=6840
[2026-12-12 16:28:46] [  480.874181] nf_rx_probe: summary ifname=eth0 total_skbs=88507 multi_frag_skbs=8164 total_frags_checked=21319 oob_hits=27 last_oob=(off=4000,size=3000)
```

</details>

<details><summary>xen-netfront, after (patched): logs/netfront-netfront-patched/transcript.txt</summary>

```
[17:15:06] case=netfront variant=patched label=netfront-patched
Linux dom0 6.18.64-1.qubes.fc41.x86_64 #1 SMP PREEMPT_DYNAMIC Tue Nov 24 07:25:54 UTC 2026 x86_64 GNU/Linux
dom0_boot_id=2b9452b8-8c8e-474c-81a2-e988c10e27da
xen_version            : 4.19.6
xen_caps               : xen-3.0-x86_64 hvm-3.0-x86_32 hvm-3.0-x86_32p hvm-3.0-x86_64 
e2e-gx-nb|Running|10.137.0.45|-|7.4.0-rc6-gxnkpatched|2|2000
e2e-gx-nf|Running|10.137.0.47|e2e-gx-nb|7.4.0-rc6-gxnkpatched|2|2000
e2e-gx-nb kernel=7.4.0-rc6-gxnkpatched kernelopts=swiotlb=2048
Linux e2e-gx-nb 7.4.0-rc6-gxnkpatched #1 SMP PREEMPT_DYNAMIC Sat Dec 12 14:53:16 UTC 2026 x86_64 GNU/Linux
qube_boot_id=917864ef-8fdf-4085-8e02-46a8ebcee86e
systemd.machine_id=<redacted> root=/dev/mapper/dmroot ro nomodeset console=hvc0 rd_NO_PLYMOUTH rd.plymouth.enable=0 plymouth.enable=0 xen_privcmd.unrestricted swiotlb=2048 selinux=1 security=selinux
CONFIG_KPROBES=y
CONFIG_XEN_NETDEV_FRONTEND=m
CONFIG_XEN_NETDEV_BACKEND=m
7.4.0-rc6-gxnkpatched
e2e-gx-nf kernel=7.4.0-rc6-gxnkpatched kernelopts=swiotlb=2048
Linux e2e-gx-nf 7.4.0-rc6-gxnkpatched #1 SMP PREEMPT_DYNAMIC Sat Dec 12 14:53:16 UTC 2026 x86_64 GNU/Linux
qube_boot_id=78ed9677-cf15-40c7-9592-f64256dc92e2
systemd.machine_id=<redacted> root=/dev/mapper/dmroot ro nomodeset console=hvc0 rd_NO_PLYMOUTH rd.plymouth.enable=0 plymouth.enable=0 xen_privcmd.unrestricted swiotlb=2048 selinux=1 security=selinux
CONFIG_KPROBES=y
CONFIG_XEN_NETDEV_FRONTEND=m
CONFIG_XEN_NETDEV_BACKEND=m
7.4.0-rc6-gxnkpatched
[17:15:08] load backend RX rewriter on vif1929.0 and passive frontend kprobe
Running as unit: gx-http.service; invocation ID: d066799c0c0a4a4b9dc45723d49f6b40
active
[17:15:09] netfront iteration 1: 240 large pings plus a 100 MiB TCP transfer
PING 10.137.0.45 (10.137.0.45) 6000(6028) bytes of data.

--- 10.137.0.45 ping statistics ---
240 packets transmitted, 240 received, 0% packet loss, time 1195ms
rtt min/avg/max/mdev = 0.147/0.253/1.011/0.089 ms
ifname=vif1929.0 active=1 batches=12390 multi_frames=3633 raced_slots=3325 bad_offset=4000 bad_status=3000
ifname=eth0 total_skbs=23625 multi_frag_skbs=2546 total_frags_checked=6928 oob_hits=0 last_oob_idx=0 last_oob_nr=0 last_oob_off=0 last_oob_size=0
[17:16:42] netfront iteration 2: 240 large pings plus a 100 MiB TCP transfer
PING 10.137.0.45 (10.137.0.45) 6000(6028) bytes of data.

--- 10.137.0.45 ping statistics ---
240 packets transmitted, 224 received, 6.66667% packet loss, time 1277ms
rtt min/avg/max/mdev = 0.123/0.222/0.551/0.069 ms
ifname=vif1929.0 active=1 batches=19663 multi_frames=5822 raced_slots=5315 bad_offset=4000 bad_status=3000
ifname=eth0 total_skbs=37395 multi_frag_skbs=4101 total_frags_checked=11504 oob_hits=0 last_oob_idx=0 last_oob_nr=0 last_oob_off=0 last_oob_size=0
[17:18:14] netfront iteration 3: 240 large pings plus a 100 MiB TCP transfer
PING 10.137.0.45 (10.137.0.45) 6000(6028) bytes of data.

--- 10.137.0.45 ping statistics ---
240 packets transmitted, 228 received, 5% packet loss, time 1257ms
rtt min/avg/max/mdev = 0.115/0.244/1.053/0.080 ms
ifname=vif1929.0 active=1 batches=21794 multi_frames=6423 raced_slots=5860 bad_offset=4000 bad_status=3000
ifname=eth0 total_skbs=41932 multi_frag_skbs=4484 total_frags_checked=12638 oob_hits=0 last_oob_idx=0 last_oob_nr=0 last_oob_off=0 last_oob_size=0
[17:19:46] netfront iteration 4: 240 large pings plus a 100 MiB TCP transfer
PING 10.137.0.45 (10.137.0.45) 6000(6028) bytes of data.

--- 10.137.0.45 ping statistics ---
240 packets transmitted, 235 received, 2.08333% packet loss, time 1219ms
rtt min/avg/max/mdev = 0.124/0.233/0.470/0.056 ms
ifname=vif1929.0 active=1 batches=26598 multi_frames=7572 raced_slots=6907 bad_offset=4000 bad_status=3000
ifname=eth0 total_skbs=51515 multi_frag_skbs=5278 total_frags_checked=14833 oob_hits=0 last_oob_idx=0 last_oob_nr=0 last_oob_off=0 last_oob_size=0
[17:21:18] netfront iteration 5: 240 large pings plus a 100 MiB TCP transfer
PING 10.137.0.45 (10.137.0.45) 6000(6028) bytes of data.

--- 10.137.0.45 ping statistics ---
240 packets transmitted, 227 received, 5.41667% packet loss, time 1262ms
rtt min/avg/max/mdev = 0.134/0.266/0.411/0.060 ms
ifname=vif1929.0 active=1 batches=35222 multi_frames=9979 raced_slots=9084 bad_offset=4000 bad_status=3000
ifname=eth0 total_skbs=68237 multi_frag_skbs=6985 total_frags_checked=19994 oob_hits=0 last_oob_idx=0 last_oob_nr=0 last_oob_off=0 last_oob_size=0
final_backend_stats: ifname=vif1929.0 active=1 batches=35222 multi_frames=9979 raced_slots=9084 bad_offset=4000 bad_status=3000
final_frontend_stats: ifname=eth0 total_skbs=68237 multi_frag_skbs=6985 total_frags_checked=19994 oob_hits=0 last_oob_idx=0 last_oob_nr=0 last_oob_off=0 last_oob_size=0
[   23.368037] nb_rx_racer: loading out-of-tree module taints kernel.
[   23.368055] nb_rx_racer: module verification failed: signature and/or required key missing - tainting kernel
[   23.368734] nb_rx_racer:nb_rx_racer_init: started on vif1929.0 (2 queues) bad_offset=4000 bad_status=3000 delay_step_ns=250 max_delay_ns=30000
[   26.363736] nb_rx_racer:racer_thread: q1 slot=12 (frame 10..12) orig=(off=0,st=3258) -> bad=(off=4000,st=3000)
[   26.363903] nb_rx_racer:racer_thread: q1 slot=15 (frame 13..16) orig=(off=0,st=4096) -> bad=(off=4000,st=3000)
[   26.364086] nb_rx_racer:racer_thread: q1 slot=19 (frame 17..19) orig=(off=0,st=0) -> bad=(off=4000,st=3000)
[   26.364104] nb_rx_racer:racer_thread: q1 slot=22 (frame 20..22) orig=(off=0,st=0) -> bad=(off=4000,st=3000)
[   26.364264] nb_rx_racer:racer_thread: q1 slot=29 (frame 27..29) orig=(off=0,st=338) -> bad=(off=4000,st=3000)
[  486.850540] nb_rx_racer:nb_rx_racer_exit: stopped: batches=35222 multi_frames=9979 raced_slots=9084
[   14.742873] nf_rx_probe: loading out-of-tree module taints kernel.
[   14.742891] nf_rx_probe: module verification failed: signature and/or required key missing - tainting kernel
[   14.745740] nf_rx_probe: attached to gro_receive_skb for ifname=eth0
[   17.946752] nf_rx_probe: valid multi-frag sample frag[1/2] off=0 size=3258 (off+size=3258 <= PAGE_SIZE=4096) skb_len=7340
[   17.946976] nf_rx_probe: valid multi-frag sample frag[1/2] off=0 size=338 (off+size=338 <= PAGE_SIZE=4096) skb_len=4420
[   17.947094] nf_rx_probe: valid multi-frag sample frag[1/2] off=0 size=338 (off+size=338 <= PAGE_SIZE=4096) skb_len=4420
[  478.677687] nf_rx_probe: summary ifname=eth0 total_skbs=68237 multi_frag_skbs=6985 total_frags_checked=19994 oob_hits=0 last_oob=(off=0,size=0)
[17:22:52] netfront assertions passed
[17:22:54] e2e-gx-nb responsive; dmesg captured
[2026-12-12 17:15:08] [   23.368037] nb_rx_racer: loading out-of-tree module taints kernel.
[2026-12-12 17:15:08] [   23.368055] nb_rx_racer: module verification failed: signature and/or required key missing - tainting kernel
[2026-12-12 17:15:08] [   23.368734] nb_rx_racer:nb_rx_racer_init: started on vif1929.0 (2 queues) bad_offset=4000 bad_status=3000 delay_step_ns=250 max_delay_ns=30000
[2026-12-12 17:15:11] [   26.363736] nb_rx_racer:racer_thread: q1 slot=12 (frame 10..12) orig=(off=0,st=3258) -> bad=(off=4000,st=3000)
[2026-12-12 17:15:11] [   26.363903] nb_rx_racer:racer_thread: q1 slot=15 (frame 13..16) orig=(off=0,st=4096) -> bad=(off=4000,st=3000)
[2026-12-12 17:15:11] [   26.364086] nb_rx_racer:racer_thread: q1 slot=19 (frame 17..19) orig=(off=0,st=0) -> bad=(off=4000,st=3000)
[2026-12-12 17:15:11] [   26.364104] nb_rx_racer:racer_thread: q1 slot=22 (frame 20..22) orig=(off=0,st=0) -> bad=(off=4000,st=3000)
[2026-12-12 17:15:11] [   26.364264] nb_rx_racer:racer_thread: q1 slot=29 (frame 27..29) orig=(off=0,st=338) -> bad=(off=4000,st=3000)
[2026-12-12 17:22:51] [  486.850540] nb_rx_racer:nb_rx_racer_exit: stopped: batches=35222 multi_frames=9979 raced_slots=9084
[17:22:55] e2e-gx-nf responsive; dmesg captured
[   14.742873] nf_rx_probe: loading out-of-tree module taints kernel.
[2026-12-12 17:15:08] [   14.742891] nf_rx_probe: module verification failed: signature and/or required key missing - tainting kernel
[2026-12-12 17:15:08] [   14.745740] nf_rx_probe: attached to gro_receive_skb for ifname=eth0
[2026-12-12 17:15:11] [   17.946752] nf_rx_probe: valid multi-frag sample frag[1/2] off=0 size=3258 (off+size=3258 <= PAGE_SIZE=4096) skb_len=7340
[2026-12-12 17:15:11] [   17.946976] nf_rx_probe: valid multi-frag sample frag[1/2] off=0 size=338 (off+size=338 <= PAGE_SIZE=4096) skb_len=4420
[2026-12-12 17:15:11] [   17.947094] nf_rx_probe: valid multi-frag sample frag[1/2] off=0 size=338 (off+size=338 <= PAGE_SIZE=4096) skb_len=4420
[2026-12-12 17:22:52] [  478.677687] nf_rx_probe: summary ifname=eth0 total_skbs=68237 multi_frag_skbs=6985 total_frags_checked=19994 oob_hits=0 last_oob=(off=0,size=0)
```

</details>

<details><summary>xen-netback, before (stock), N=100000000: logs/netback-netback-stock-3/transcript.txt</summary>

```
[17:12:32] case=netback variant=stock label=netback-stock-3
Linux dom0 6.18.64-1.qubes.fc41.x86_64 #1 SMP PREEMPT_DYNAMIC Tue Nov 24 07:25:54 UTC 2026 x86_64 GNU/Linux
dom0_boot_id=2b9452b8-8c8e-474c-81a2-e988c10e27da
xen_version            : 4.19.6
xen_caps               : xen-3.0-x86_64 hvm-3.0-x86_32 hvm-3.0-x86_32p hvm-3.0-x86_64 
e2e-gx-nb|Running|10.137.0.45|-|7.4.0-rc6-gxnkstock|2|2000
e2e-gx-nf|Running|10.137.0.47|e2e-gx-nb|7.4.0-rc6-gxnkstock|2|2000
e2e-gx-nb kernel=7.4.0-rc6-gxnkstock kernelopts=swiotlb=2048
Linux e2e-gx-nb 7.4.0-rc6-gxnkstock #1 SMP PREEMPT_DYNAMIC Sat Dec 12 14:53:15 UTC 2026 x86_64 GNU/Linux
qube_boot_id=f31daccd-6305-4ca9-bcad-0b7a1e8bc030
systemd.machine_id=<redacted> root=/dev/mapper/dmroot ro nomodeset console=hvc0 rd_NO_PLYMOUTH rd.plymouth.enable=0 plymouth.enable=0 xen_privcmd.unrestricted swiotlb=2048 selinux=1 security=selinux
CONFIG_KPROBES=y
CONFIG_XEN_NETDEV_FRONTEND=m
CONFIG_XEN_NETDEV_BACKEND=m
7.4.0-rc6-gxnkstock
e2e-gx-nf kernel=7.4.0-rc6-gxnkstock kernelopts=swiotlb=2048
Linux e2e-gx-nf 7.4.0-rc6-gxnkstock #1 SMP PREEMPT_DYNAMIC Sat Dec 12 14:53:15 UTC 2026 x86_64 GNU/Linux
qube_boot_id=30e507cc-5c7d-4418-8127-8a87d628ab80
systemd.machine_id=<redacted> root=/dev/mapper/dmroot ro nomodeset console=hvc0 rd_NO_PLYMOUTH rd.plymouth.enable=0 plymouth.enable=0 xen_privcmd.unrestricted swiotlb=2048 selinux=1 security=selinux
CONFIG_KPROBES=y
CONFIG_XEN_NETDEV_FRONTEND=m
CONFIG_XEN_NETDEV_BACKEND=m
7.4.0-rc6-gxnkstock
[17:12:33] install the test-only control ring and reconnect the vif
ifname=eth0 ring_ref=1859 evtchn=33 req_prod_pvt=0 shared_req_prod=0 shared_rsp_prod=0 rsp_cons=0 normal_sent=0 normal_responses=0 last_rsp=(id=0x0,type=0,status=0,data=0) fault_sent=0 fault_base=0 fault_target=0 fault_delta=0
6
ls: cannot access '/sys/bus/xen/devices/vif-0/driver': No such file or directory
6
4
backend = "/local/domain/1922/backend/vif/1923/0"
backend-id = "1922"
state = "4"
handle = "0"
mac = "00:16:3e:5e:6c:00"
trusted = "0"
mtu = "1500"
xdp-headroom = "0"
multi-queue-num-queues = "2"
queue-0 = ""
 tx-ring-ref = "685"
 rx-ring-ref = "684"
 event-channel-tx = "23"
 event-channel-rx = "24"
queue-1 = ""
 tx-ring-ref = "683"
 rx-ring-ref = "682"
 event-channel-tx = "25"
 event-channel-rx = "32"
request-rx-copy = "1"
feature-rx-notify = "1"
feature-sg = "1"
feature-gso-tcpv4 = "1"
feature-gso-tcpv6 = "1"
feature-ipv6-csum-offload = "1"
ctrl-ring-ref = "1859"
event-channel-ctrl = "33"
eth0             UP             10.137.0.47/32 fe80::216:3eff:fe5e:6c00/64 
4
[   12.141082] vif vif-1923-0 vif1923.0: Guest Rx ready
[   27.131405] vif vif-1923-0 vif1923.0: Guest Rx ready
PING 10.137.0.45 (10.137.0.45) 56(84) bytes of data.
64 bytes from 10.137.0.45: icmp_seq=1 ttl=64 time=0.275 ms
64 bytes from 10.137.0.45: icmp_seq=2 ttl=64 time=0.250 ms
64 bytes from 10.137.0.45: icmp_seq=3 ttl=64 time=0.261 ms

--- 10.137.0.45 ping statistics ---
3 packets transmitted, 3 received, 0% packet loss, time 2078ms
rtt min/avg/max/mdev = 0.250/0.262/0.275/0.010 ms
[17:12:48] one valid SET_HASH_ALGORITHM(TOEPLITZ) control request
ifname=eth0 ring_ref=1859 evtchn=33 req_prod_pvt=1 shared_req_prod=1 shared_rsp_prod=1 rsp_cons=1 normal_sent=1 normal_responses=1 last_rsp=(id=0x0,type=7,status=0,data=0) fault_sent=0 fault_base=0 fault_target=0 fault_delta=0
   1326 irq/43-xen-netb [irq/43-xen-netback-ctrl]
[17:12:50] inject req_prod = req_cons + 100000000 and send one event
ifname=eth0 ring_ref=1859 evtchn=33 req_prod_pvt=1 shared_req_prod=100000001 shared_rsp_prod=144724 rsp_cons=1 normal_sent=1 normal_responses=1 last_rsp=(id=0x0,type=7,status=0,data=0) fault_sent=1 fault_base=1 fault_target=100000001 fault_delta=100000000
[17:12:51] sample after cumulative delay step 1s
ifname=eth0 ring_ref=1859 evtchn=33 req_prod_pvt=1 shared_req_prod=100000001 shared_rsp_prod=100000001 rsp_cons=1 normal_sent=1 normal_responses=1 last_rsp=(id=0x0,type=7,status=0,data=0) fault_sent=1 fault_base=1 fault_target=100000001 fault_delta=100000000
   1326 irq/43-xen-netb 00:00:00  4.2 [irq/43-xen-netback-ctrl]
[17:12:54] sample after cumulative delay step 2s
ifname=eth0 ring_ref=1859 evtchn=33 req_prod_pvt=1 shared_req_prod=100000001 shared_rsp_prod=100000001 rsp_cons=1 normal_sent=1 normal_responses=1 last_rsp=(id=0x0,type=7,status=0,data=0) fault_sent=1 fault_base=1 fault_target=100000001 fault_delta=100000000
   1326 irq/43-xen-netb 00:00:00  3.6 [irq/43-xen-netback-ctrl]
[17:12:57] sample after cumulative delay step 3s
ifname=eth0 ring_ref=1859 evtchn=33 req_prod_pvt=1 shared_req_prod=100000001 shared_rsp_prod=100000001 rsp_cons=1 normal_sent=1 normal_responses=1 last_rsp=(id=0x0,type=7,status=0,data=0) fault_sent=1 fault_base=1 fault_target=100000001 fault_delta=100000000
   1326 irq/43-xen-netb 00:00:00  2.9 [irq/43-xen-netback-ctrl]
[17:13:02] sample after cumulative delay step 5s
ifname=eth0 ring_ref=1859 evtchn=33 req_prod_pvt=1 shared_req_prod=100000001 shared_rsp_prod=100000001 rsp_cons=1 normal_sent=1 normal_responses=1 last_rsp=(id=0x0,type=7,status=0,data=0) fault_sent=1 fault_base=1 fault_target=100000001 fault_delta=100000000
   1326 irq/43-xen-netb 00:00:00  2.3 [irq/43-xen-netback-ctrl]
[17:13:13] sample after cumulative delay step 10s
ifname=eth0 ring_ref=1859 evtchn=33 req_prod_pvt=1 shared_req_prod=100000001 shared_rsp_prod=100000001 rsp_cons=1 normal_sent=1 normal_responses=1 last_rsp=(id=0x0,type=7,status=0,data=0) fault_sent=1 fault_base=1 fault_target=100000001 fault_delta=100000000
   1326 irq/43-xen-netb 00:00:00  1.6 [irq/43-xen-netback-ctrl]
ifname=eth0 ring_ref=1859 evtchn=33 req_prod_pvt=1 shared_req_prod=100000001 shared_rsp_prod=100000001 rsp_cons=1 normal_sent=1 normal_responses=1 last_rsp=(id=0x0,type=7,status=0,data=0) fault_sent=1 fault_base=1 fault_target=100000001 fault_delta=100000000
final_control_stats: ifname=eth0 ring_ref=1859 evtchn=33 req_prod_pvt=1 shared_req_prod=100000001 shared_rsp_prod=100000001 rsp_cons=1 normal_sent=1 normal_responses=1 last_rsp=(id=0x0,type=7,status=0,data=0) fault_sent=1 fault_base=1 fault_target=100000001 fault_delta=100000000
PING 10.137.0.45 (10.137.0.45) 56(84) bytes of data.
64 bytes from 10.137.0.45: icmp_seq=1 ttl=64 time=0.228 ms
64 bytes from 10.137.0.45: icmp_seq=2 ttl=64 time=0.263 ms
64 bytes from 10.137.0.45: icmp_seq=3 ttl=64 time=0.332 ms

--- 10.137.0.45 ping statistics ---
3 packets transmitted, 3 received, 0% packet loss, time 2044ms
rtt min/avg/max/mdev = 0.228/0.274/0.332/0.043 ms

[17:13:16] netback assertions passed
[17:13:18] e2e-gx-nb responsive; dmesg captured
[17:13:19] e2e-gx-nf responsive; dmesg captured
[   14.306103] nf_ctrl_fault: loading out-of-tree module taints kernel.
[2026-12-12 17:12:33] [   14.306119] nf_ctrl_fault: module verification failed: signature and/or required key missing - tainting kernel
```

</details>

<details><summary>xen-netback, after (patched), N=100000000: logs/netback-netback-patched/transcript.txt</summary>

```
[17:23:26] case=netback variant=patched label=netback-patched
Linux dom0 6.18.64-1.qubes.fc41.x86_64 #1 SMP PREEMPT_DYNAMIC Tue Nov 24 07:25:54 UTC 2026 x86_64 GNU/Linux
dom0_boot_id=2b9452b8-8c8e-474c-81a2-e988c10e27da
xen_version            : 4.19.6
xen_caps               : xen-3.0-x86_64 hvm-3.0-x86_32 hvm-3.0-x86_32p hvm-3.0-x86_64 
e2e-gx-nb|Running|10.137.0.45|-|7.4.0-rc6-gxnkpatched|2|2000
e2e-gx-nf|Running|10.137.0.47|e2e-gx-nb|7.4.0-rc6-gxnkpatched|2|2000
e2e-gx-nb kernel=7.4.0-rc6-gxnkpatched kernelopts=swiotlb=2048
Linux e2e-gx-nb 7.4.0-rc6-gxnkpatched #1 SMP PREEMPT_DYNAMIC Sat Dec 12 14:53:16 UTC 2026 x86_64 GNU/Linux
qube_boot_id=0e0ba5d6-4294-4524-a91a-acc280868594
systemd.machine_id=<redacted> root=/dev/mapper/dmroot ro nomodeset console=hvc0 rd_NO_PLYMOUTH rd.plymouth.enable=0 plymouth.enable=0 xen_privcmd.unrestricted swiotlb=2048 selinux=1 security=selinux
CONFIG_KPROBES=y
CONFIG_XEN_NETDEV_FRONTEND=m
CONFIG_XEN_NETDEV_BACKEND=m
7.4.0-rc6-gxnkpatched
e2e-gx-nf kernel=7.4.0-rc6-gxnkpatched kernelopts=swiotlb=2048
Linux e2e-gx-nf 7.4.0-rc6-gxnkpatched #1 SMP PREEMPT_DYNAMIC Sat Dec 12 14:53:16 UTC 2026 x86_64 GNU/Linux
qube_boot_id=390cb8df-021c-4449-a650-69ee9d0545bc
systemd.machine_id=<redacted> root=/dev/mapper/dmroot ro nomodeset console=hvc0 rd_NO_PLYMOUTH rd.plymouth.enable=0 plymouth.enable=0 xen_privcmd.unrestricted swiotlb=2048 selinux=1 security=selinux
CONFIG_KPROBES=y
CONFIG_XEN_NETDEV_FRONTEND=m
CONFIG_XEN_NETDEV_BACKEND=m
7.4.0-rc6-gxnkpatched
[17:23:28] install the test-only control ring and reconnect the vif
ifname=eth0 ring_ref=1866 evtchn=33 req_prod_pvt=0 shared_req_prod=0 shared_rsp_prod=0 rsp_cons=0 normal_sent=0 normal_responses=0 last_rsp=(id=0x0,type=0,status=0,data=0) fault_sent=0 fault_base=0 fault_target=0 fault_delta=0
6
ls: cannot access '/sys/bus/xen/devices/vif-0/driver': No such file or directory
6
4
backend = "/local/domain/1934/backend/vif/1935/0"
backend-id = "1934"
state = "4"
handle = "0"
mac = "00:16:3e:5e:6c:00"
trusted = "0"
mtu = "1500"
xdp-headroom = "0"
multi-queue-num-queues = "2"
queue-0 = ""
 tx-ring-ref = "690"
 rx-ring-ref = "688"
 event-channel-tx = "23"
 event-channel-rx = "24"
queue-1 = ""
 tx-ring-ref = "689"
 rx-ring-ref = "687"
 event-channel-tx = "25"
 event-channel-rx = "32"
request-rx-copy = "1"
feature-rx-notify = "1"
feature-sg = "1"
feature-gso-tcpv4 = "1"
feature-gso-tcpv6 = "1"
feature-ipv6-csum-offload = "1"
ctrl-ring-ref = "1866"
event-channel-ctrl = "33"
eth0             UP             10.137.0.47/32 fe80::216:3eff:fe5e:6c00/64 
4
[   12.540577] vif vif-1935-0 vif1935.0: Guest Rx ready
[   27.852515] vif vif-1935-0 vif1935.0: Guest Rx ready
PING 10.137.0.45 (10.137.0.45) 56(84) bytes of data.
64 bytes from 10.137.0.45: icmp_seq=1 ttl=64 time=0.333 ms
64 bytes from 10.137.0.45: icmp_seq=2 ttl=64 time=0.324 ms
64 bytes from 10.137.0.45: icmp_seq=3 ttl=64 time=0.325 ms

--- 10.137.0.45 ping statistics ---
3 packets transmitted, 3 received, 0% packet loss, time 2084ms
rtt min/avg/max/mdev = 0.324/0.327/0.333/0.004 ms
[17:23:42] one valid SET_HASH_ALGORITHM(TOEPLITZ) control request
ifname=eth0 ring_ref=1866 evtchn=33 req_prod_pvt=1 shared_req_prod=1 shared_rsp_prod=1 rsp_cons=1 normal_sent=1 normal_responses=1 last_rsp=(id=0x0,type=7,status=0,data=0) fault_sent=0 fault_base=0 fault_target=0 fault_delta=0
   1325 irq/43-xen-netb [irq/43-xen-netback-ctrl]
[17:23:45] inject req_prod = req_cons + 100000000 and send one event
ifname=eth0 ring_ref=1866 evtchn=33 req_prod_pvt=1 shared_req_prod=100000001 shared_rsp_prod=1 rsp_cons=1 normal_sent=1 normal_responses=1 last_rsp=(id=0x0,type=7,status=0,data=0) fault_sent=1 fault_base=1 fault_target=100000001 fault_delta=100000000
[17:23:46] sample after cumulative delay step 1s
ifname=eth0 ring_ref=1866 evtchn=33 req_prod_pvt=1 shared_req_prod=100000001 shared_rsp_prod=1 rsp_cons=1 normal_sent=1 normal_responses=1 last_rsp=(id=0x0,type=7,status=0,data=0) fault_sent=1 fault_base=1 fault_target=100000001 fault_delta=100000000
   1325 irq/43-xen-netb 00:00:00  0.0 [irq/43-xen-netback-ctrl]
[17:23:48] sample after cumulative delay step 2s
ifname=eth0 ring_ref=1866 evtchn=33 req_prod_pvt=1 shared_req_prod=100000001 shared_rsp_prod=1 rsp_cons=1 normal_sent=1 normal_responses=1 last_rsp=(id=0x0,type=7,status=0,data=0) fault_sent=1 fault_base=1 fault_target=100000001 fault_delta=100000000
   1325 irq/43-xen-netb 00:00:00  0.0 [irq/43-xen-netback-ctrl]
[17:23:52] sample after cumulative delay step 3s
ifname=eth0 ring_ref=1866 evtchn=33 req_prod_pvt=1 shared_req_prod=100000001 shared_rsp_prod=1 rsp_cons=1 normal_sent=1 normal_responses=1 last_rsp=(id=0x0,type=7,status=0,data=0) fault_sent=1 fault_base=1 fault_target=100000001 fault_delta=100000000
   1325 irq/43-xen-netb 00:00:00  0.0 [irq/43-xen-netback-ctrl]
[17:23:57] sample after cumulative delay step 5s
ifname=eth0 ring_ref=1866 evtchn=33 req_prod_pvt=1 shared_req_prod=100000001 shared_rsp_prod=1 rsp_cons=1 normal_sent=1 normal_responses=1 last_rsp=(id=0x0,type=7,status=0,data=0) fault_sent=1 fault_base=1 fault_target=100000001 fault_delta=100000000
   1325 irq/43-xen-netb 00:00:00  0.0 [irq/43-xen-netback-ctrl]
[17:24:08] sample after cumulative delay step 10s
ifname=eth0 ring_ref=1866 evtchn=33 req_prod_pvt=1 shared_req_prod=100000001 shared_rsp_prod=1 rsp_cons=1 normal_sent=1 normal_responses=1 last_rsp=(id=0x0,type=7,status=0,data=0) fault_sent=1 fault_base=1 fault_target=100000001 fault_delta=100000000
   1325 irq/43-xen-netb 00:00:00  0.0 [irq/43-xen-netback-ctrl]
final_control_stats: ifname=eth0 ring_ref=1866 evtchn=33 req_prod_pvt=1 shared_req_prod=100000001 shared_rsp_prod=1 rsp_cons=1 normal_sent=1 normal_responses=1 last_rsp=(id=0x0,type=7,status=0,data=0) fault_sent=1 fault_base=1 fault_target=100000001 fault_delta=100000000
PING 10.137.0.45 (10.137.0.45) 56(84) bytes of data.
64 bytes from 10.137.0.45: icmp_seq=1 ttl=64 time=0.237 ms
64 bytes from 10.137.0.45: icmp_seq=2 ttl=64 time=0.266 ms
64 bytes from 10.137.0.45: icmp_seq=3 ttl=64 time=0.247 ms

--- 10.137.0.45 ping statistics ---
3 packets transmitted, 3 received, 0% packet loss, time 2043ms
rtt min/avg/max/mdev = 0.237/0.250/0.266/0.012 ms
[   40.238280] vif vif-1935-0 vif1935.0: Impossible number of control requests: req_prod 100000001, req_cons 1
[17:24:11] netback assertions passed
[17:24:13] e2e-gx-nb responsive; dmesg captured
[2026-12-12 17:23:45] [   40.238280] vif vif-1935-0 vif1935.0: Impossible number of control requests: req_prod 100000001, req_cons 1
[17:24:13] e2e-gx-nf responsive; dmesg captured
[   14.774983] nf_ctrl_fault: loading out-of-tree module taints kernel.
[2026-12-12 17:23:28] [   14.775009] nf_ctrl_fault: module verification failed: signature and/or required key missing - tainting kernel
```

</details>

<details><summary>xen-netback, before (stock), N=4294000000: logs/netbackbig-netbackbig-stock/transcript.txt</summary>

```
[17:24:51] case=netbackbig variant=stock label=netbackbig-stock
Linux dom0 6.18.64-1.qubes.fc41.x86_64 #1 SMP PREEMPT_DYNAMIC Tue Nov 24 07:25:54 UTC 2026 x86_64 GNU/Linux
dom0_boot_id=2b9452b8-8c8e-474c-81a2-e988c10e27da
xen_version            : 4.19.6
xen_caps               : xen-3.0-x86_64 hvm-3.0-x86_32 hvm-3.0-x86_32p hvm-3.0-x86_64 
e2e-gx-nb|Running|10.137.0.45|-|7.4.0-rc6-gxnkstock|2|2000
e2e-gx-nf|Running|10.137.0.47|e2e-gx-nb|7.4.0-rc6-gxnkstock|2|2000
e2e-gx-nb kernel=7.4.0-rc6-gxnkstock kernelopts=swiotlb=2048
Linux e2e-gx-nb 7.4.0-rc6-gxnkstock #1 SMP PREEMPT_DYNAMIC Sat Dec 12 14:53:15 UTC 2026 x86_64 GNU/Linux
qube_boot_id=b6d5d3e0-459f-4b1e-a0d5-97688c9d9b2a
systemd.machine_id=<redacted> root=/dev/mapper/dmroot ro nomodeset console=hvc0 rd_NO_PLYMOUTH rd.plymouth.enable=0 plymouth.enable=0 xen_privcmd.unrestricted swiotlb=2048 selinux=1 security=selinux
CONFIG_KPROBES=y
CONFIG_XEN_NETDEV_FRONTEND=m
CONFIG_XEN_NETDEV_BACKEND=m
7.4.0-rc6-gxnkstock
e2e-gx-nf kernel=7.4.0-rc6-gxnkstock kernelopts=swiotlb=2048
Linux e2e-gx-nf 7.4.0-rc6-gxnkstock #1 SMP PREEMPT_DYNAMIC Sat Dec 12 14:53:15 UTC 2026 x86_64 GNU/Linux
qube_boot_id=33e25ea3-0fc0-4128-9518-259b3554c298
systemd.machine_id=<redacted> root=/dev/mapper/dmroot ro nomodeset console=hvc0 rd_NO_PLYMOUTH rd.plymouth.enable=0 plymouth.enable=0 xen_privcmd.unrestricted swiotlb=2048 selinux=1 security=selinux
CONFIG_KPROBES=y
CONFIG_XEN_NETDEV_FRONTEND=m
CONFIG_XEN_NETDEV_BACKEND=m
7.4.0-rc6-gxnkstock
[17:24:53] install the test-only control ring and reconnect the vif
4
PING 10.137.0.45 (10.137.0.45) 56(84) bytes of data.
64 bytes from 10.137.0.45: icmp_seq=1 ttl=64 time=0.273 ms
64 bytes from 10.137.0.45: icmp_seq=2 ttl=64 time=0.326 ms
64 bytes from 10.137.0.45: icmp_seq=3 ttl=64 time=0.268 ms

--- 10.137.0.45 ping statistics ---
3 packets transmitted, 3 received, 0% packet loss, time 2085ms
rtt min/avg/max/mdev = 0.268/0.289/0.326/0.026 ms
ifname=eth0 ring_ref=1959 evtchn=33 req_prod_pvt=1 shared_req_prod=1 shared_rsp_prod=1 rsp_cons=1 normal_sent=1 normal_responses=1 last_rsp=(id=0x0,type=7,status=0,data=0) fault_sent=0 fault_base=0 fault_target=0 fault_delta=0
ctrl_irq_thread_pid=1301
pid 1301's current scheduling policy: SCHED_FIFO
pid 1301's current scheduling priority: 50
pid 1301's current affinity mask: 1
2
[17:25:09] baseline: 20 pings from the frontend through the backend
20 packets transmitted, 20 received, 0% packet loss, time 3951ms
rtt min/avg/max/mdev = 0.225/0.254/0.335/0.021 ms
ctrl_thread_cpu_ticks_before=0 (USER_HZ=100)
[17:25:14] inject req_prod = req_cons + 4294000000 with one event; pings run during the backend's loop
Running as unit: gx-ping.service; invocation ID: f8b1161406774b53b1d9b2d4fd3b60a0
t=6s shared_rsp_prod=854434322 ctrl_thread_cpu_ticks=559 netvm_loadavg=0.41 0.12 0.04 2/218 1510
t=11s shared_rsp_prod=1775558493 ctrl_thread_cpu_ticks=1122 netvm_loadavg=0.58 0.16 0.06 2/218 1576
t=17s shared_rsp_prod=2701607535 ctrl_thread_cpu_ticks=1696 netvm_loadavg=0.61 0.18 0.06 2/218 1642
t=23s shared_rsp_prod=3615114922 ctrl_thread_cpu_ticks=2272 netvm_loadavg=0.72 0.21 0.07 2/218 1708
t=29s shared_rsp_prod=4294000001 ctrl_thread_cpu_ticks=2633 netvm_loadavg=0.75 0.22 0.08 2/218 1774
ctrl_thread_cpu_ticks_after=2633 delta_ticks=2633 completed_after_s=29
[1797096344.983876] 64 bytes from 10.137.0.45: icmp_seq=148 ttl=64 time=0.240 ms
[1797096345.191826] 64 bytes from 10.137.0.45: icmp_seq=149 ttl=64 time=0.228 ms
[1797096345.399945] 64 bytes from 10.137.0.45: icmp_seq=150 ttl=64 time=0.265 ms
[1797096345.607839] 64 bytes from 10.137.0.45: icmp_seq=151 ttl=64 time=0.235 ms
151
time=0.940
time=1.07
time=1.30
PING 10.137.0.45 (10.137.0.45) 56(84) bytes of data.
64 bytes from 10.137.0.45: icmp_seq=1 ttl=64 time=0.244 ms
64 bytes from 10.137.0.45: icmp_seq=2 ttl=64 time=0.236 ms
64 bytes from 10.137.0.45: icmp_seq=3 ttl=64 time=0.287 ms

--- 10.137.0.45 ping statistics ---
3 packets transmitted, 3 received, 0% packet loss, time 2053ms
rtt min/avg/max/mdev = 0.236/0.255/0.287/0.022 ms
[17:25:48] netbackbig done
[17:25:50] e2e-gx-nb responsive; dmesg captured
[17:25:50] e2e-gx-nf responsive; dmesg captured
[   15.064422] nf_ctrl_fault: loading out-of-tree module taints kernel.
[2026-12-12 17:24:53] [   15.064441] nf_ctrl_fault: module verification failed: signature and/or required key missing - tainting kernel
```

</details>

<details><summary>xen-netback, after (patched), N=4294000000: logs/netbackbig-netbackbig-patched/transcript.txt</summary>

```
[17:26:22] case=netbackbig variant=patched label=netbackbig-patched
Linux dom0 6.18.64-1.qubes.fc41.x86_64 #1 SMP PREEMPT_DYNAMIC Tue Nov 24 07:25:54 UTC 2026 x86_64 GNU/Linux
dom0_boot_id=2b9452b8-8c8e-474c-81a2-e988c10e27da
xen_version            : 4.19.6
xen_caps               : xen-3.0-x86_64 hvm-3.0-x86_32 hvm-3.0-x86_32p hvm-3.0-x86_64 
e2e-gx-nb|Running|10.137.0.45|-|7.4.0-rc6-gxnkpatched|2|2000
e2e-gx-nf|Running|10.137.0.47|e2e-gx-nb|7.4.0-rc6-gxnkpatched|2|2000
e2e-gx-nb kernel=7.4.0-rc6-gxnkpatched kernelopts=swiotlb=2048
Linux e2e-gx-nb 7.4.0-rc6-gxnkpatched #1 SMP PREEMPT_DYNAMIC Sat Dec 12 14:53:16 UTC 2026 x86_64 GNU/Linux
qube_boot_id=3722006e-3bcd-4d84-bbde-d9b4926b607a
systemd.machine_id=<redacted> root=/dev/mapper/dmroot ro nomodeset console=hvc0 rd_NO_PLYMOUTH rd.plymouth.enable=0 plymouth.enable=0 xen_privcmd.unrestricted swiotlb=2048 selinux=1 security=selinux
CONFIG_KPROBES=y
CONFIG_XEN_NETDEV_FRONTEND=m
CONFIG_XEN_NETDEV_BACKEND=m
7.4.0-rc6-gxnkpatched
e2e-gx-nf kernel=7.4.0-rc6-gxnkpatched kernelopts=swiotlb=2048
Linux e2e-gx-nf 7.4.0-rc6-gxnkpatched #1 SMP PREEMPT_DYNAMIC Sat Dec 12 14:53:16 UTC 2026 x86_64 GNU/Linux
qube_boot_id=755ca6a6-472f-4c08-895c-c0b64034227f
systemd.machine_id=<redacted> root=/dev/mapper/dmroot ro nomodeset console=hvc0 rd_NO_PLYMOUTH rd.plymouth.enable=0 plymouth.enable=0 xen_privcmd.unrestricted swiotlb=2048 selinux=1 security=selinux
CONFIG_KPROBES=y
CONFIG_XEN_NETDEV_FRONTEND=m
CONFIG_XEN_NETDEV_BACKEND=m
7.4.0-rc6-gxnkpatched
[17:26:23] install the test-only control ring and reconnect the vif
4
PING 10.137.0.45 (10.137.0.45) 56(84) bytes of data.
64 bytes from 10.137.0.45: icmp_seq=1 ttl=64 time=0.264 ms
64 bytes from 10.137.0.45: icmp_seq=2 ttl=64 time=0.297 ms
64 bytes from 10.137.0.45: icmp_seq=3 ttl=64 time=0.238 ms

--- 10.137.0.45 ping statistics ---
3 packets transmitted, 3 received, 0% packet loss, time 2062ms
rtt min/avg/max/mdev = 0.238/0.266/0.297/0.024 ms
ifname=eth0 ring_ref=1877 evtchn=33 req_prod_pvt=1 shared_req_prod=1 shared_rsp_prod=1 rsp_cons=1 normal_sent=1 normal_responses=1 last_rsp=(id=0x0,type=7,status=0,data=0) fault_sent=0 fault_base=0 fault_target=0 fault_delta=0
ctrl_irq_thread_pid=1294
pid 1294's current scheduling policy: SCHED_FIFO
pid 1294's current scheduling priority: 50
pid 1294's current affinity mask: 1
2
[17:26:40] baseline: 20 pings from the frontend through the backend
20 packets transmitted, 20 received, 0% packet loss, time 3945ms
rtt min/avg/max/mdev = 0.205/0.280/0.451/0.057 ms
ctrl_thread_cpu_ticks_before=0 (USER_HZ=100)
[17:26:44] inject req_prod = req_cons + 4294000000 with one event; pings run during the backend's loop
Running as unit: gx-ping.service; invocation ID: a09344cbba6b4b59a1c61d86438212cc
t=6s shared_rsp_prod=1 ctrl_thread_cpu_ticks=0 netvm_loadavg=0.20 0.07 0.02 1/219 1503
t=11s shared_rsp_prod=1 ctrl_thread_cpu_ticks=0 netvm_loadavg=0.19 0.07 0.02 1/219 1569
t=17s shared_rsp_prod=1 ctrl_thread_cpu_ticks=0 netvm_loadavg=0.16 0.07 0.02 1/220 1636
ctrl_thread_cpu_ticks_after=0 delta_ticks=0 completed_after_s=not-completed
[1797096423.277874] 64 bytes from 10.137.0.45: icmp_seq=90 ttl=64 time=0.236 ms
[1797096423.485827] 64 bytes from 10.137.0.45: icmp_seq=91 ttl=64 time=0.241 ms
[1797096423.693804] 64 bytes from 10.137.0.45: icmp_seq=92 ttl=64 time=0.207 ms
[1797096423.901781] 64 bytes from 10.137.0.45: icmp_seq=93 ttl=64 time=0.200 ms
93
time=0.461
time=0.467
time=0.474
PING 10.137.0.45 (10.137.0.45) 56(84) bytes of data.
64 bytes from 10.137.0.45: icmp_seq=1 ttl=64 time=0.221 ms
64 bytes from 10.137.0.45: icmp_seq=2 ttl=64 time=0.241 ms
64 bytes from 10.137.0.45: icmp_seq=3 ttl=64 time=0.265 ms

--- 10.137.0.45 ping statistics ---
3 packets transmitted, 3 received, 0% packet loss, time 2061ms
rtt min/avg/max/mdev = 0.221/0.242/0.265/0.018 ms
[   43.959331] vif vif-1939-0 vif1939.0: Impossible number of control requests: req_prod 4294000001, req_cons 1
[17:27:06] netbackbig done
[17:27:09] e2e-gx-nb responsive; dmesg captured
[2026-12-12 17:26:44] [   43.959331] vif vif-1939-0 vif1939.0: Impossible number of control requests: req_prod 4294000001, req_cons 1
[17:27:09] e2e-gx-nf responsive; dmesg captured
[   14.591647] nf_ctrl_fault: loading out-of-tree module taints kernel.
[2026-12-12 17:26:23] [   14.591692] nf_ctrl_fault: module verification failed: signature and/or required key missing - tainting kernel
```

</details>

<details><summary>Normal use, stock: logs/regression-stock/transcript.txt</summary>

```
[16:13:44] case=regression variant=stock label=stock
Linux dom0 6.18.64-1.qubes.fc41.x86_64 #1 SMP PREEMPT_DYNAMIC Tue Nov 24 07:25:54 UTC 2026 x86_64 GNU/Linux
dom0_boot_id=2b9452b8-8c8e-474c-81a2-e988c10e27da
xen_version            : 4.19.6
xen_caps               : xen-3.0-x86_64 hvm-3.0-x86_32 hvm-3.0-x86_32p hvm-3.0-x86_64 
e2e-gx-nb|Running|10.137.0.45|-|7.4.0-rc6-gxnkstock|2|2000
e2e-gx-nf|Running|10.137.0.47|e2e-gx-nb|7.4.0-rc6-gxnkstock|2|2000
e2e-gx-nb kernel=7.4.0-rc6-gxnkstock kernelopts=swiotlb=2048
Linux e2e-gx-nb 7.4.0-rc6-gxnkstock #1 SMP PREEMPT_DYNAMIC Sat Dec 12 14:53:15 UTC 2026 x86_64 GNU/Linux
qube_boot_id=28d0ab00-7cd0-4074-804f-c331108c7749
systemd.machine_id=<redacted> root=/dev/mapper/dmroot ro nomodeset console=hvc0 rd_NO_PLYMOUTH rd.plymouth.enable=0 plymouth.enable=0 xen_privcmd.unrestricted swiotlb=2048 selinux=1 security=selinux
CONFIG_KPROBES=y
CONFIG_XEN_NETDEV_FRONTEND=m
CONFIG_XEN_NETDEV_BACKEND=m
7.4.0-rc6-gxnkstock
e2e-gx-nf kernel=7.4.0-rc6-gxnkstock kernelopts=swiotlb=2048
Linux e2e-gx-nf 7.4.0-rc6-gxnkstock #1 SMP PREEMPT_DYNAMIC Sat Dec 12 14:53:15 UTC 2026 x86_64 GNU/Linux
qube_boot_id=7d230740-0da6-40e6-96e0-82d08f14f7c2
systemd.machine_id=<redacted> root=/dev/mapper/dmroot ro nomodeset console=hvc0 rd_NO_PLYMOUTH rd.plymouth.enable=0 plymouth.enable=0 xen_privcmd.unrestricted swiotlb=2048 selinux=1 security=selinux
CONFIG_KPROBES=y
CONFIG_XEN_NETDEV_FRONTEND=m
CONFIG_XEN_NETDEV_BACKEND=m
7.4.0-rc6-gxnkstock
[16:13:47] ordinary ping and multi-slot ping
PING 10.137.0.45 (10.137.0.45) 56(84) bytes of data.
64 bytes from 10.137.0.45: icmp_seq=1 ttl=64 time=0.602 ms
64 bytes from 10.137.0.45: icmp_seq=2 ttl=64 time=0.347 ms
64 bytes from 10.137.0.45: icmp_seq=3 ttl=64 time=0.331 ms
64 bytes from 10.137.0.45: icmp_seq=4 ttl=64 time=0.426 ms
64 bytes from 10.137.0.45: icmp_seq=5 ttl=64 time=0.352 ms

--- 10.137.0.45 ping statistics ---
5 packets transmitted, 5 received, 0% packet loss, time 4089ms
rtt min/avg/max/mdev = 0.331/0.411/0.602/0.100 ms
PING 10.137.0.45 (10.137.0.45) 8000(8028) bytes of data.
8008 bytes from 10.137.0.45: icmp_seq=1 ttl=64 time=0.409 ms
8008 bytes from 10.137.0.45: icmp_seq=2 ttl=64 time=0.751 ms
8008 bytes from 10.137.0.45: icmp_seq=3 ttl=64 time=0.578 ms
8008 bytes from 10.137.0.45: icmp_seq=4 ttl=64 time=1.09 ms
8008 bytes from 10.137.0.45: icmp_seq=5 ttl=64 time=1.41 ms
8008 bytes from 10.137.0.45: icmp_seq=6 ttl=64 time=0.852 ms
8008 bytes from 10.137.0.45: icmp_seq=7 ttl=64 time=1.28 ms
8008 bytes from 10.137.0.45: icmp_seq=8 ttl=64 time=1.83 ms
8008 bytes from 10.137.0.45: icmp_seq=9 ttl=64 time=0.779 ms
8008 bytes from 10.137.0.45: icmp_seq=10 ttl=64 time=3.36 ms
8008 bytes from 10.137.0.45: icmp_seq=11 ttl=64 time=1.03 ms
8008 bytes from 10.137.0.45: icmp_seq=12 ttl=64 time=1.02 ms
8008 bytes from 10.137.0.45: icmp_seq=13 ttl=64 time=0.391 ms
8008 bytes from 10.137.0.45: icmp_seq=14 ttl=64 time=0.573 ms
8008 bytes from 10.137.0.45: icmp_seq=15 ttl=64 time=0.484 ms
8008 bytes from 10.137.0.45: icmp_seq=16 ttl=64 time=0.653 ms
8008 bytes from 10.137.0.45: icmp_seq=17 ttl=64 time=0.466 ms
8008 bytes from 10.137.0.45: icmp_seq=18 ttl=64 time=0.672 ms
8008 bytes from 10.137.0.45: icmp_seq=19 ttl=64 time=0.553 ms
8008 bytes from 10.137.0.45: icmp_seq=20 ttl=64 time=0.712 ms

--- 10.137.0.45 ping statistics ---
20 packets transmitted, 20 received, 0% packet loss, time 968ms
rtt min/avg/max/mdev = 0.391/0.944/3.356/0.659 ms
[16:13:53] 100 MiB HTTP transfer
e568ebdf496154f36046e1936009eb38c39a62c788f31d3fd0631dade5d9c9a4  /home/user/gx-www/data.bin
Running as unit: gx-http.service; invocation ID: 37049ecaafdc488f8c67301e2cc7ca33
active
bytes=104857600
e568ebdf496154f36046e1936009eb38c39a62c788f31d3fd0631dade5d9c9a4  /home/user/data.bin
http_sha256_backend=e568ebdf496154f36046e1936009eb38c39a62c788f31d3fd0631dade5d9c9a4
http_sha256_frontend=e568ebdf496154f36046e1936009eb38c39a62c788f31d3fd0631dade5d9c9a4
[16:13:56] qvm-firewall remains installed in the netvm
NO  ACTION  HOST  PROTOCOL  PORT(S)  SPECIAL TARGET  ICMP TYPE  EXPIRE  COMMENT
0   accept  -     -         -        -               -          -       -
		ip saddr 10.137.0.47 jump qbs-10-137-0-47
		ct state established,related accept
		iifname != "vif*" accept
		type filter hook prerouting priority raw; policy accept;
		iifname != "vif*" ip saddr 10.137.0.47 drop
		type filter hook postrouting priority raw; policy accept;
	chain qbs-10-137-0-47 {
		accept
		reject with icmp admin-prohibited
		elements = { 10.137.0.47 }
		elements = { "vif1890.0" . 10.137.0.47 }
		ip saddr 10.137.0.47 tcp dport 18080 accept
[16:13:56] restart both qubes, then repeat ping and HTTP checksum
7.4.0-rc6-gxnkstock
qube_boot_id=e89675b8-0929-4f47-851d-a8fc53dfa122
PING 10.137.0.45 (10.137.0.45) 56(84) bytes of data.
64 bytes from 10.137.0.45: icmp_seq=1 ttl=64 time=0.350 ms
64 bytes from 10.137.0.45: icmp_seq=2 ttl=64 time=0.301 ms
64 bytes from 10.137.0.45: icmp_seq=3 ttl=64 time=0.330 ms

--- 10.137.0.45 ping statistics ---
3 packets transmitted, 3 received, 0% packet loss, time 2045ms
rtt min/avg/max/mdev = 0.301/0.327/0.350/0.020 ms
7.4.0-rc6-gxnkstock
7.4.0-rc6-gxnkstock
Running as unit: gx-http.service; invocation ID: f49acd0370444a66b694b02a3a43c5bd
active
e568ebdf496154f36046e1936009eb38c39a62c788f31d3fd0631dade5d9c9a4  /home/user/gx-www/data.bin
bytes_after_restart=104857600
e568ebdf496154f36046e1936009eb38c39a62c788f31d3fd0631dade5d9c9a4  /home/user/data.bin
NO  ACTION  HOST  PROTOCOL  PORT(S)  SPECIAL TARGET  ICMP TYPE  EXPIRE  COMMENT
0   accept  -     -         -        -               -          -       -
[16:14:35] regression passed
[16:14:37] e2e-gx-nb responsive; dmesg captured
[16:14:38] e2e-gx-nf responsive; dmesg captured
```

</details>

<details><summary>Normal use, patched: logs/regression-regression-patched/transcript.txt</summary>

```
[17:13:50] case=regression variant=patched label=regression-patched
Linux dom0 6.18.64-1.qubes.fc41.x86_64 #1 SMP PREEMPT_DYNAMIC Tue Nov 24 07:25:54 UTC 2026 x86_64 GNU/Linux
dom0_boot_id=2b9452b8-8c8e-474c-81a2-e988c10e27da
xen_version            : 4.19.6
xen_caps               : xen-3.0-x86_64 hvm-3.0-x86_32 hvm-3.0-x86_32p hvm-3.0-x86_64 
e2e-gx-nb|Running|10.137.0.45|-|7.4.0-rc6-gxnkpatched|2|2000
e2e-gx-nf|Running|10.137.0.47|e2e-gx-nb|7.4.0-rc6-gxnkpatched|2|2000
e2e-gx-nb kernel=7.4.0-rc6-gxnkpatched kernelopts=swiotlb=2048
Linux e2e-gx-nb 7.4.0-rc6-gxnkpatched #1 SMP PREEMPT_DYNAMIC Sat Dec 12 14:53:16 UTC 2026 x86_64 GNU/Linux
qube_boot_id=c34b92bf-8eff-4575-a59d-88b3d400b704
systemd.machine_id=<redacted> root=/dev/mapper/dmroot ro nomodeset console=hvc0 rd_NO_PLYMOUTH rd.plymouth.enable=0 plymouth.enable=0 xen_privcmd.unrestricted swiotlb=2048 selinux=1 security=selinux
CONFIG_KPROBES=y
CONFIG_XEN_NETDEV_FRONTEND=m
CONFIG_XEN_NETDEV_BACKEND=m
7.4.0-rc6-gxnkpatched
e2e-gx-nf kernel=7.4.0-rc6-gxnkpatched kernelopts=swiotlb=2048
Linux e2e-gx-nf 7.4.0-rc6-gxnkpatched #1 SMP PREEMPT_DYNAMIC Sat Dec 12 14:53:16 UTC 2026 x86_64 GNU/Linux
qube_boot_id=78775c45-d505-471e-8535-1d5ed4ea451b
systemd.machine_id=<redacted> root=/dev/mapper/dmroot ro nomodeset console=hvc0 rd_NO_PLYMOUTH rd.plymouth.enable=0 plymouth.enable=0 xen_privcmd.unrestricted swiotlb=2048 selinux=1 security=selinux
CONFIG_KPROBES=y
CONFIG_XEN_NETDEV_FRONTEND=m
CONFIG_XEN_NETDEV_BACKEND=m
7.4.0-rc6-gxnkpatched
[17:13:51] ordinary ping and multi-slot ping
PING 10.137.0.45 (10.137.0.45) 56(84) bytes of data.
64 bytes from 10.137.0.45: icmp_seq=1 ttl=64 time=0.220 ms
64 bytes from 10.137.0.45: icmp_seq=2 ttl=64 time=0.225 ms
64 bytes from 10.137.0.45: icmp_seq=3 ttl=64 time=0.225 ms
64 bytes from 10.137.0.45: icmp_seq=4 ttl=64 time=0.283 ms
64 bytes from 10.137.0.45: icmp_seq=5 ttl=64 time=0.222 ms

--- 10.137.0.45 ping statistics ---
5 packets transmitted, 5 received, 0% packet loss, time 4132ms
rtt min/avg/max/mdev = 0.220/0.235/0.283/0.024 ms
PING 10.137.0.45 (10.137.0.45) 8000(8028) bytes of data.
8008 bytes from 10.137.0.45: icmp_seq=1 ttl=64 time=0.427 ms
8008 bytes from 10.137.0.45: icmp_seq=2 ttl=64 time=0.443 ms
8008 bytes from 10.137.0.45: icmp_seq=3 ttl=64 time=0.393 ms
8008 bytes from 10.137.0.45: icmp_seq=4 ttl=64 time=0.417 ms
8008 bytes from 10.137.0.45: icmp_seq=5 ttl=64 time=0.403 ms
8008 bytes from 10.137.0.45: icmp_seq=6 ttl=64 time=0.521 ms
8008 bytes from 10.137.0.45: icmp_seq=7 ttl=64 time=0.430 ms
8008 bytes from 10.137.0.45: icmp_seq=8 ttl=64 time=0.407 ms
8008 bytes from 10.137.0.45: icmp_seq=9 ttl=64 time=0.401 ms
8008 bytes from 10.137.0.45: icmp_seq=10 ttl=64 time=0.388 ms
8008 bytes from 10.137.0.45: icmp_seq=11 ttl=64 time=0.367 ms
8008 bytes from 10.137.0.45: icmp_seq=12 ttl=64 time=0.475 ms
8008 bytes from 10.137.0.45: icmp_seq=13 ttl=64 time=0.389 ms
8008 bytes from 10.137.0.45: icmp_seq=14 ttl=64 time=0.372 ms
8008 bytes from 10.137.0.45: icmp_seq=15 ttl=64 time=0.482 ms
8008 bytes from 10.137.0.45: icmp_seq=16 ttl=64 time=0.325 ms
8008 bytes from 10.137.0.45: icmp_seq=17 ttl=64 time=0.410 ms
8008 bytes from 10.137.0.45: icmp_seq=18 ttl=64 time=0.432 ms
8008 bytes from 10.137.0.45: icmp_seq=19 ttl=64 time=0.377 ms
8008 bytes from 10.137.0.45: icmp_seq=20 ttl=64 time=0.374 ms

--- 10.137.0.45 ping statistics ---
20 packets transmitted, 20 received, 0% packet loss, time 969ms
rtt min/avg/max/mdev = 0.325/0.411/0.521/0.043 ms
[17:13:56] 100 MiB HTTP transfer
e568ebdf496154f36046e1936009eb38c39a62c788f31d3fd0631dade5d9c9a4  /home/user/gx-www/data.bin
Running as unit: gx-http.service; invocation ID: 04f7cc8d166c46deb975523291039fd8
active
bytes=104857600
e568ebdf496154f36046e1936009eb38c39a62c788f31d3fd0631dade5d9c9a4  /home/user/data.bin
http_sha256_backend=e568ebdf496154f36046e1936009eb38c39a62c788f31d3fd0631dade5d9c9a4
http_sha256_frontend=e568ebdf496154f36046e1936009eb38c39a62c788f31d3fd0631dade5d9c9a4
[17:13:59] qvm-firewall remains installed in the netvm
NO  ACTION  HOST  PROTOCOL  PORT(S)  SPECIAL TARGET  ICMP TYPE  EXPIRE  COMMENT
0   accept  -     -         -        -               -          -       -
		ip saddr 10.137.0.47 jump qbs-10-137-0-47
		ct state established,related accept
		iifname != "vif*" accept
		type filter hook prerouting priority raw; policy accept;
		iifname != "vif*" ip saddr 10.137.0.47 drop
		type filter hook postrouting priority raw; policy accept;
	chain qbs-10-137-0-47 {
		accept
		reject with icmp admin-prohibited
		elements = { 10.137.0.47 }
		elements = { "vif1925.0" . 10.137.0.47 }
		ip saddr 10.137.0.47 tcp dport 18080 accept
[17:13:59] restart both qubes, then repeat ping and HTTP checksum
7.4.0-rc6-gxnkpatched
qube_boot_id=c45c8190-bce9-4ae8-b45b-9be5607635e2
PING 10.137.0.45 (10.137.0.45) 56(84) bytes of data.
64 bytes from 10.137.0.45: icmp_seq=1 ttl=64 time=0.303 ms
64 bytes from 10.137.0.45: icmp_seq=2 ttl=64 time=0.267 ms
64 bytes from 10.137.0.45: icmp_seq=3 ttl=64 time=0.526 ms

--- 10.137.0.45 ping statistics ---
3 packets transmitted, 3 received, 0% packet loss, time 2073ms
rtt min/avg/max/mdev = 0.267/0.365/0.526/0.114 ms
7.4.0-rc6-gxnkpatched
7.4.0-rc6-gxnkpatched
Running as unit: gx-http.service; invocation ID: ae313e9fbda04b18aecd00ae574e2fda
active
e568ebdf496154f36046e1936009eb38c39a62c788f31d3fd0631dade5d9c9a4  /home/user/gx-www/data.bin
bytes_after_restart=104857600
e568ebdf496154f36046e1936009eb38c39a62c788f31d3fd0631dade5d9c9a4  /home/user/data.bin
NO  ACTION  HOST  PROTOCOL  PORT(S)  SPECIAL TARGET  ICMP TYPE  EXPIRE  COMMENT
0   accept  -     -         -        -               -          -       -
[17:14:33] regression passed
[17:14:35] e2e-gx-nb responsive; dmesg captured
[17:14:35] e2e-gx-nf responsive; dmesg captured
```

</details>

<details><summary>vif unbind/bind, stock: logs/reload-stock/transcript.txt</summary>

```
[17:28:51] variant=stock dom0_boot_id=2b9452b8-8c8e-474c-81a2-e988c10e27da
7.4.0-rc6-gxnkstock
33f31775-2d17-48df-9c84-b77d2bc923b8
--- frontend: rmmod/modprobe xen_netfront, then ping
rmmod: ERROR: Module xen_netfront is in use
eth0             UP             10.137.0.47/32 fe80::216:3eff:fe5e:6c00/64 
PING 10.137.0.45 (10.137.0.45) 56(84) bytes of data.
64 bytes from 10.137.0.45: icmp_seq=1 ttl=64 time=0.232 ms
64 bytes from 10.137.0.45: icmp_seq=2 ttl=64 time=0.538 ms
64 bytes from 10.137.0.45: icmp_seq=3 ttl=64 time=0.555 ms

--- 10.137.0.45 ping statistics ---
3 packets transmitted, 3 received, 0% packet loss, time 2086ms
rtt min/avg/max/mdev = 0.232/0.441/0.555/0.148 ms
[    0.737285] xenbus_probe_frontend: Device with no driver: device/vif/0
[    3.949273] xen_netfront: Initialising Xen virtual ethernet driver
[    3.956479] xen_netfront: backend supports XDP headroom
[    3.956496] vif vif-0: bouncing transmitted data to zeroed pages
--- frontend: vif detach (unbind) and re-attach (bind), then ping
eth0             UP             10.137.0.47/32 fe80::216:3eff:fe5e:6c00/64 
PING 10.137.0.45 (10.137.0.45) 56(84) bytes of data.
64 bytes from 10.137.0.45: icmp_seq=1 ttl=64 time=0.293 ms
64 bytes from 10.137.0.45: icmp_seq=2 ttl=64 time=0.242 ms
64 bytes from 10.137.0.45: icmp_seq=3 ttl=64 time=0.517 ms

--- 10.137.0.45 ping statistics ---
3 packets transmitted, 3 received, 0% packet loss, time 2062ms
rtt min/avg/max/mdev = 0.242/0.350/0.517/0.119 ms
--- backend: dmesg
[   12.654238] vif vif-1941-0 vif1941.0: Guest Rx ready
[   27.963444] vif vif-1941-0 vif1941.0: Guest Rx ready
--- console BUG/WARNING count
0
0
```

</details>

<details><summary>vif unbind/bind, patched: logs/reload-patched/transcript.txt</summary>

```
[17:29:36] variant=patched dom0_boot_id=2b9452b8-8c8e-474c-81a2-e988c10e27da
7.4.0-rc6-gxnkpatched
52f8f62e-c109-4d73-9af9-adf8c78d0bf5
--- frontend: rmmod/modprobe xen_netfront, then ping
rmmod: ERROR: Module xen_netfront is in use
eth0             UP             10.137.0.47/32 fe80::216:3eff:fe5e:6c00/64 
PING 10.137.0.45 (10.137.0.45) 56(84) bytes of data.
64 bytes from 10.137.0.45: icmp_seq=1 ttl=64 time=0.310 ms
64 bytes from 10.137.0.45: icmp_seq=2 ttl=64 time=0.527 ms
64 bytes from 10.137.0.45: icmp_seq=3 ttl=64 time=0.605 ms

--- 10.137.0.45 ping statistics ---
3 packets transmitted, 3 received, 0% packet loss, time 2054ms
rtt min/avg/max/mdev = 0.310/0.480/0.605/0.124 ms
[    0.761954] xenbus_probe_frontend: Device with no driver: device/vif/0
[    4.104244] xen_netfront: Initialising Xen virtual ethernet driver
[    4.109482] xen_netfront: backend supports XDP headroom
[    4.109500] vif vif-0: bouncing transmitted data to zeroed pages
--- frontend: vif detach (unbind) and re-attach (bind), then ping
eth0             UP             10.137.0.47/32 fe80::216:3eff:fe5e:6c00/64 
PING 10.137.0.45 (10.137.0.45) 56(84) bytes of data.
64 bytes from 10.137.0.45: icmp_seq=1 ttl=64 time=0.281 ms
64 bytes from 10.137.0.45: icmp_seq=2 ttl=64 time=0.531 ms
64 bytes from 10.137.0.45: icmp_seq=3 ttl=64 time=0.558 ms

--- 10.137.0.45 ping statistics ---
3 packets transmitted, 3 received, 0% packet loss, time 2082ms
rtt min/avg/max/mdev = 0.281/0.456/0.558/0.124 ms
--- backend: dmesg
[   12.777456] vif vif-1943-0 vif1943.0: Guest Rx ready
[   27.730318] vif vif-1943-0 vif1943.0: Guest Rx ready
--- console BUG/WARNING count
0
0
```

</details>

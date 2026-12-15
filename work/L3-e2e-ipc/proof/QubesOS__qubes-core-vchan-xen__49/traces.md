<details><summary>Test script (dom0)</summary>

```sh
#!/bin/bash
# PR QubesOS/qubes-core-vchan-xen#49: libvchan peer checks via IOCTL_EVTCHN_STATUS.
set -u
L=/root/e2e/L3/log49; mkdir -p $L
exec > >(tee $L/run.log) 2>&1
K=/var/lib/qubes/vm-kernels
echo "== $(date -u +%FT%TZ) dom0 $(uname -r) xen $(xl info | awk '/xen_version/{print $3}')"
# kernel dirs: stock kernel and stock kernel + patched xen-evtchn.ko, each with and without xen_privcmd.unrestricted
for d in 6.18.64-1.fc41 6.18.64-1.fc41-l3evtchn; do
  r=$K/$d-l3r; [ "$d" = 6.18.64-1.fc41 ] && r=$K/6.18.64-1.fc41-l3stock-r
  [ "$d" = 6.18.64-1.fc41-l3evtchn ] && r=$K/6.18.64-1.fc41-l3evtchn-r
  mkdir -p $r
  for f in vmlinuz initramfs modules.img memory-hotplug-supported; do ln -f $K/$d/$f $r/$f; done
  sed 's/ xen_privcmd.unrestricted//' $K/$d/default-kernelopts-common.txt > $r/default-kernelopts-common.txt
  echo "$r: $(cat $r/default-kernelopts-common.txt)"
done
echo "xen-evtchn.ko in modules.img: stock $(debugfs -R 'stat /6.18.64-1.qubes.fc41.x86_64/kernel/drivers/xen/xen-evtchn.ko' $K/6.18.64-1.fc41/modules.img 2>/dev/null | grep -m1 -o 'Size: [0-9]*'), l3evtchn $(debugfs -R 'stat /6.18.64-1.qubes.fc41.x86_64/kernel/drivers/xen/xen-evtchn.ko' $K/6.18.64-1.fc41-l3evtchn/modules.img 2>/dev/null | grep -m1 -o 'Size: [0-9]*')"

# peer qube (stock) providing a 40 s service
qvm-check -q e2e-l3-peer 2>/dev/null || { qvm-create -q -C AppVM -t e2e-l3-tpl -l red --prop netvm= e2e-l3-peer; qvm-tags e2e-l3-peer add e2e-l3; }
qvm-check -q --running e2e-l3-peer && qvm-kill e2e-l3-peer
qvm-start -q e2e-l3-peer 2>/dev/null
qvm-run -q -u root --pass-io e2e-l3-peer 'mkdir -p /usr/local/etc/qubes-rpc; printf "#!/bin/sh\nsleep 40\necho done\n" > /usr/local/etc/qubes-rpc/test.L3Hold; chmod +x /usr/local/etc/qubes-rpc/test.L3Hold; sync'

# name template kernel
CASES="
v49-1 e2e-l3-tpl 6.18.64-1.fc41
v49-2 e2e-l3-tpl 6.18.64-1.fc41-l3evtchn-r
v49-3 e2e-l3-t49 6.18.64-1.fc41-l3evtchn-r
v49-4 e2e-l3-t49 6.18.64-1.fc41-l3stock-r
v49-5 e2e-l3-t49 6.18.64-1.fc41
v49-6 e2e-l3-t49 6.18.64-1.fc41-l3evtchn
"
exec 3<<<"$CASES"
while read -u 3 n t k; do
  [ -z "$n" ] && continue
  v=e2e-l3-$n
  echo; echo "=== $v: template $t, kernel $k"
  qvm-check -q $v 2>/dev/null && { qvm-kill $v 2>/dev/null; qvm-remove -f $v; }
  qvm-create -q -C AppVM -t $t -l red --prop netvm= --prop kernel=$k $v; qvm-tags $v add e2e-l3
  s=$(date +%s); timeout 150 qvm-start $v; rc=$?; e=$(date +%s)
  echo "qvm-start exit=$rc after $((e-s)) s (qvm-start waits for qrexec)"
  [ $rc = 0 ] || { echo "qube state: $(qvm-ls --raw-data --fields state $v)"; xl console -n 0 $v </dev/null 2>/dev/null | tail -3 & sleep 2; kill %1 2>/dev/null; qvm-kill $v; continue; }
  timeout 60 qvm-run -q -u root --pass-io $v '
    echo "kernel $(uname -r); cmdline privcmd: $(grep -o "xen_privcmd[^ ]*" /proc/cmdline || echo restricted)"
    echo "xen_evtchn module: $(modinfo -F filename xen_evtchn) sig=$(modinfo -F signer xen_evtchn || true) taint=$(cat /sys/module/xen_evtchn/taint)"
    echo "libvchan: $(rpm -q qubes-libvchan-xen)"
    echo "qubesdb-read /name: $(qubesdb-read /name)"
    echo "gui-agent: $(systemctl is-active qubes-gui-agent); Xorg: $(pgrep -x Xorg >/dev/null && echo running || echo not-running)"
    for p in qrexec-agent qubesdb-daemon qubes-gui; do
      pid=$(pgrep -o -x $p); [ -n "$pid" ] || continue
      echo "$p pid $pid: open /dev/xen fds: $(ls -l /proc/$pid/fd 2>/dev/null | grep -o "/dev/xen/[a-z]*" | sort | uniq -c | tr -s " " | tr "\n" ",")"
    done'
  echo "-- peer-death check: call into e2e-l3-peer, then qvm-kill the peer after 5 s"
  qvm-check -q --running e2e-l3-peer || qvm-start -q e2e-l3-peer
  qvm-run -q --pass-io $v 's=$(date +%s); timeout 60 qrexec-client-vm e2e-l3-peer test.L3Hold </dev/null >/tmp/hold.out 2>&1; rc=$?; e=$(date +%s); echo "caller exit=$rc after $((e-s)) s (124 = still waiting at 60 s)"; sed "s/^/  out: /" /tmp/hold.out' &
  sleep 6; qvm-kill e2e-l3-peer >/dev/null 2>&1; echo "peer killed at $(date +%T)"
  wait $!
  echo "-- normal call after peer restart"
  qvm-start -q e2e-l3-peer
  qvm-run -q --pass-io $v 'timeout 60 qrexec-client-vm e2e-l3-peer test.L3Hold </dev/null; echo "normal call exit=$?"' &
  wait $!
  echo "-- reverse call (this qube is the service side, i.e. vchan client): e2e-l3-peer -> $v test.L3Count with 3 MB"
  qvm-run -q -u root --pass-io $v 'mkdir -p /usr/local/etc/qubes-rpc; printf "#!/bin/sh\nwc -c\n" > /usr/local/etc/qubes-rpc/test.L3Count; chmod +x /usr/local/etc/qubes-rpc/test.L3Count; sync'
  qvm-run -q --pass-io e2e-l3-peer "head -c 3000000 /dev/zero | timeout 60 qrexec-client-vm $v test.L3Count; echo exit=\$?" | tr "\n" " "; echo
  echo "-- dom0 -> qube calls: $(for i in 1 2 3 4 5; do timeout 30 qvm-run -q --pass-io $v true && echo -n ok; echo -n ' '; done)"
  s=$(date +%s); qvm-shutdown --wait --timeout 60 $v; echo "shutdown exit=$? after $(( $(date +%s)-s )) s"
done
echo "== done $(date -u +%FT%TZ)"
```

</details>

<details><summary>Kernel patch used for the test kernel (xen-evtchn module)</summary>

```diff
diff -ruN a/drivers/xen/evtchn.c b/drivers/xen/evtchn.c
--- a/drivers/xen/evtchn.c	2026-12-12 09:21:41.557669008 +0000
+++ b/drivers/xen/evtchn.c	2026-12-12 09:21:41.563963785 +0000
@@ -610,6 +610,38 @@
 		break;
 	}
 
+	case IOCTL_EVTCHN_STATUS: {
+		struct ioctl_evtchn_status ist;
+		struct evtchn_status status = {};
+
+		rc = -EFAULT;
+		if (copy_from_user(&ist, uarg, sizeof(ist)))
+			break;
+
+		rc = -EINVAL;
+		if (ist.dom != DOMID_SELF && ist.dom >= DOMID_FIRST_RESERVED)
+			break;
+
+		rc = -EACCES;
+		if (u->restrict_domid != UNRESTRICTED_DOMID &&
+		    ist.dom != DOMID_SELF && ist.dom != u->restrict_domid)
+			break;
+
+		status.dom = ist.dom;
+		status.port = ist.port;
+		rc = HYPERVISOR_event_channel_op(EVTCHNOP_status, &status);
+		if (rc)
+			break;
+
+		ist.status = status.status;
+		rc = -EFAULT;
+		if (copy_to_user(uarg, &ist, sizeof(ist)))
+			break;
+
+		rc = 0;
+		break;
+	}
+
 	default:
 		rc = -ENOSYS;
 		break;
diff -ruN a/include/uapi/xen/evtchn.h b/include/uapi/xen/evtchn.h
--- a/include/uapi/xen/evtchn.h	2026-12-12 09:21:41.565784387 +0000
+++ b/include/uapi/xen/evtchn.h	2026-12-12 09:21:41.570745108 +0000
@@ -110,4 +110,19 @@
 	unsigned int port;
 };
 
+/*
+ * Query the status of event channel @port in domain @dom (or DOMID_SELF)
+ * with EVTCHNOP_status. On success, @status is one of the EVTCHNSTAT_*
+ * values from xen/interface/event_channel.h. Xen returns -ESRCH if the
+ * domain does not exist. A restricted file descriptor may only query
+ * DOMID_SELF and the domain it is restricted to.
+ */
+#define IOCTL_EVTCHN_STATUS				\
+	_IOC(_IOC_READ|_IOC_WRITE, 'E', 8, sizeof(struct ioctl_evtchn_status))
+struct ioctl_evtchn_status {
+	unsigned int dom;
+	unsigned int port;
+	unsigned int status;
+};
+
 #endif /* __LINUX_PUBLIC_EVTCHN_H__ */
```

</details>

<details><summary>Before: stock libvchan (v49-1 today's default; v49-2 restricted privcmd)</summary>

```
== 2026-12-12T10:14:01Z dom0 6.18.64-1.qubes.fc41.x86_64 xen 4.19.6
/var/lib/qubes/vm-kernels/6.18.64-1.fc41-l3stock-r: root=/dev/mapper/dmroot ro nomodeset console=hvc0 rd_NO_PLYMOUTH rd.plymouth.enable=0 plymouth.enable=0 clocksource=tsc xen_scrub_pages=0 
/var/lib/qubes/vm-kernels/6.18.64-1.fc41-l3evtchn-r: root=/dev/mapper/dmroot ro nomodeset console=hvc0 rd_NO_PLYMOUTH rd.plymouth.enable=0 plymouth.enable=0 clocksource=tsc xen_scrub_pages=0 
xen-evtchn.ko in modules.img: stock Size: 29953, l3evtchn Size: 30080

=== e2e-l3-v49-1: template e2e-l3-tpl, kernel 6.18.64-1.fc41
qvm-start exit=0 after 8 s (qvm-start waits for qrexec)
kernel 6.18.64-1.qubes.fc41.x86_64; cmdline privcmd: xen_privcmd.unrestricted
xen_evtchn module: /lib/modules/6.18.64-1.qubes.fc41.x86_64/kernel/drivers/xen/xen-evtchn.ko sig=Build time autogenerated kernel key taint=
libvchan: qubes-libvchan-xen-4.2.8-1.fc44.x86_64
qubesdb-read /name: e2e-l3-v49-1
gui-agent: active; Xorg: not-running
qrexec-agent pid 617: open /dev/xen fds:  1 /dev/xen/evtchn, 1 /dev/xen/gntalloc, 2 /dev/xen/hypercall, 4 /dev/xen/privcmd,
qubesdb-daemon pid 256: open /dev/xen fds:  1 /dev/xen/evtchn, 1 /dev/xen/gntdev, 2 /dev/xen/hypercall, 4 /dev/xen/privcmd,
qubes-gui pid 629: open /dev/xen fds:  1 /dev/xen/evtchn, 1 /dev/xen/gntalloc, 2 /dev/xen/hypercall, 4 /dev/xen/privcmd,
-- peer-death check: call into e2e-l3-peer, then qvm-kill the peer after 5 s
caller exit=255 after 10 s (124 = still waiting at 60 s)
  out: 2026-12-12 10:14:35.751 qrexec-client-vm[880]: process_io.c:251:qrexec_process_io: vchan connection closed early (fds: 1 -1 -1, status: -1 -1)
peer killed at 10:14:36
-- normal call after peer restart
done
normal call exit=0
-- reverse call (this qube is the service side, i.e. vchan client): e2e-l3-peer -> e2e-l3-v49-1 test.L3Count with 3 MB
3000000 exit=0 
-- dom0 -> qube calls: ok ok ok ok ok 
shutdown exit=0 after 3 s

=== e2e-l3-v49-2: template e2e-l3-tpl, kernel 6.18.64-1.fc41-l3evtchn-r
Error: Cannot connect to qrexec agent for 60 seconds, see /var/log/xen/console/guest-e2e-l3-v49-2.log for details
qvm-start exit=1 after 65 s (qvm-start waits for qrexec)
qube state: Halted


console of v49-2:
[2026-12-12 10:15:42] [    2.621750] xen_evtchn: loading out-of-tree module taints kernel.
[2026-12-12 10:15:42] [    2.621782] xen_evtchn: module verification failed: signature and/or required key missing - tainting kernel
[2026-12-12 10:15:42] [    2.622325] xen:xen_evtchn: Event-channel device installed
[2026-12-12 10:15:42] [    2.642103] xen:xen_privcmd: No target domain found, blocking all hypercalls
Job qubes-sysinit.service/start running (57s / no limit)
```

</details>

<details><summary>After: this change with the ioctl kernel and restricted privcmd (v49-3)</summary>

```
=== e2e-l3-v49-3: template e2e-l3-t49, kernel 6.18.64-1.fc41-l3evtchn-r
qvm-start exit=0 after 9 s (qvm-start waits for qrexec)
kernel 6.18.64-1.qubes.fc41.x86_64; cmdline privcmd: restricted
xen_evtchn module: /lib/modules/6.18.64-1.qubes.fc41.x86_64/kernel/drivers/xen/xen-evtchn.ko sig= taint=OE
libvchan: qubes-libvchan-xen-4.2.8-1.fc44.l3pr49.x86_64
qubesdb-read /name: e2e-l3-v49-3
gui-agent: active; Xorg: not-running
qrexec-agent pid 616: open /dev/xen fds:  1 /dev/xen/evtchn, 1 /dev/xen/gntalloc,
qubesdb-daemon pid 258: open /dev/xen fds:  1 /dev/xen/evtchn, 1 /dev/xen/gntdev,
qubes-gui pid 622: open /dev/xen fds:  1 /dev/xen/evtchn, 1 /dev/xen/gntalloc,
-- peer-death check: call into e2e-l3-peer, then qvm-kill the peer after 5 s
peer killed at 10:17:05
caller exit=255 after 10 s (124 = still waiting at 60 s)
  out: 2026-12-12 10:17:07.080 qrexec-client-vm[878]: process_io.c:251:qrexec_process_io: vchan connection closed early (fds: 1 -1 -1, status: -1 -1)
-- normal call after peer restart
done
normal call exit=0
-- reverse call (this qube is the service side, i.e. vchan client): e2e-l3-peer -> e2e-l3-v49-3 test.L3Count with 3 MB
3000000 exit=0 
-- dom0 -> qube calls: ok ok ok ok ok 
shutdown exit=0 after 3 s
```

</details>

<details><summary>Fallbacks and regression: no ioctl (v49-4, v49-5), ioctl with unrestricted privcmd (v49-6)</summary>

```
=== e2e-l3-v49-4: template e2e-l3-t49, kernel 6.18.64-1.fc41-l3stock-r
qvm-start exit=0 after 7 s (qvm-start waits for qrexec)
kernel 6.18.64-1.qubes.fc41.x86_64; cmdline privcmd: restricted
xen_evtchn module: /lib/modules/6.18.64-1.qubes.fc41.x86_64/kernel/drivers/xen/xen-evtchn.ko sig=Build time autogenerated kernel key taint=
libvchan: qubes-libvchan-xen-4.2.8-1.fc44.l3pr49.x86_64
qubesdb-read /name: e2e-l3-v49-4
gui-agent: active; Xorg: not-running
qrexec-agent pid 613: open /dev/xen fds:  1 /dev/xen/evtchn, 1 /dev/xen/gntalloc, 2 /dev/xen/hypercall, 3 /dev/xen/privcmd,
qubesdb-daemon pid 257: open /dev/xen fds:  1 /dev/xen/evtchn, 1 /dev/xen/gntdev, 2 /dev/xen/hypercall, 3 /dev/xen/privcmd,
qubes-gui pid 626: open /dev/xen fds:  1 /dev/xen/evtchn, 1 /dev/xen/gntalloc, 2 /dev/xen/hypercall, 3 /dev/xen/privcmd,
-- peer-death check: call into e2e-l3-peer, then qvm-kill the peer after 5 s
peer killed at 10:18:17
caller exit=124 after 60 s (124 = still waiting at 60 s)
-- normal call after peer restart
done
normal call exit=0
-- reverse call (this qube is the service side, i.e. vchan client): e2e-l3-peer -> e2e-l3-v49-4 test.L3Count with 3 MB
3000000 exit=0 
-- dom0 -> qube calls: ok ok ok ok ok 
shutdown exit=0 after 4 s

=== e2e-l3-v49-5: template e2e-l3-t49, kernel 6.18.64-1.fc41
qvm-start exit=0 after 10 s (qvm-start waits for qrexec)
kernel 6.18.64-1.qubes.fc41.x86_64; cmdline privcmd: xen_privcmd.unrestricted
xen_evtchn module: /lib/modules/6.18.64-1.qubes.fc41.x86_64/kernel/drivers/xen/xen-evtchn.ko sig=Build time autogenerated kernel key taint=
libvchan: qubes-libvchan-xen-4.2.8-1.fc44.l3pr49.x86_64
qubesdb-read /name: e2e-l3-v49-5
gui-agent: active; Xorg: not-running
qrexec-agent pid 620: open /dev/xen fds:  1 /dev/xen/evtchn, 1 /dev/xen/gntalloc, 2 /dev/xen/hypercall, 4 /dev/xen/privcmd,
qubesdb-daemon pid 257: open /dev/xen fds:  1 /dev/xen/evtchn, 1 /dev/xen/gntdev, 2 /dev/xen/hypercall, 4 /dev/xen/privcmd,
qubes-gui pid 627: open /dev/xen fds:  1 /dev/xen/evtchn, 1 /dev/xen/gntalloc, 2 /dev/xen/hypercall, 4 /dev/xen/privcmd,
-- peer-death check: call into e2e-l3-peer, then qvm-kill the peer after 5 s
peer killed at 10:20:33
caller exit=255 after 10 s (124 = still waiting at 60 s)
  out: 2026-12-12 10:20:35.743 qrexec-client-vm[975]: process_io.c:251:qrexec_process_io: vchan connection closed early (fds: 1 -1 -1, status: -1 -1)
-- normal call after peer restart
done
normal call exit=0
-- reverse call (this qube is the service side, i.e. vchan client): e2e-l3-peer -> e2e-l3-v49-5 test.L3Count with 3 MB
3000000 exit=0 
-- dom0 -> qube calls: ok ok ok ok ok 
shutdown exit=0 after 7 s

=== e2e-l3-v49-6: template e2e-l3-t49, kernel 6.18.64-1.fc41-l3evtchn
qvm-start exit=0 after 8 s (qvm-start waits for qrexec)
kernel 6.18.64-1.qubes.fc41.x86_64; cmdline privcmd: xen_privcmd.unrestricted
xen_evtchn module: /lib/modules/6.18.64-1.qubes.fc41.x86_64/kernel/drivers/xen/xen-evtchn.ko sig= taint=OE
libvchan: qubes-libvchan-xen-4.2.8-1.fc44.l3pr49.x86_64
qubesdb-read /name: e2e-l3-v49-6
gui-agent: active; Xorg: not-running
qrexec-agent pid 619: open /dev/xen fds:  1 /dev/xen/evtchn, 1 /dev/xen/gntalloc,
qubesdb-daemon pid 257: open /dev/xen fds:  1 /dev/xen/evtchn, 1 /dev/xen/gntdev,
qubes-gui pid 628: open /dev/xen fds:  1 /dev/xen/evtchn, 1 /dev/xen/gntalloc,
-- peer-death check: call into e2e-l3-peer, then qvm-kill the peer after 5 s
caller exit=255 after 11 s (124 = still waiting at 60 s)
  out: 2026-12-12 10:22:03.030 qrexec-client-vm[885]: process_io.c:251:qrexec_process_io: vchan connection closed early (fds: 1 -1 -1, status: -1 -1)
peer killed at 10:22:03
-- normal call after peer restart
done
normal call exit=0
-- reverse call (this qube is the service side, i.e. vchan client): e2e-l3-peer -> e2e-l3-v49-6 test.L3Count with 3 MB
3000000 exit=0 
-- dom0 -> qube calls: ok ok ok ok ok 
shutdown exit=0 after 7 s
== done 2026-12-12T10:23:01Z
```

</details>

<details><summary>Rerun with the second kernel variant (stricter ioctl patch)</summary>

```
== 2026-12-12T13:02:58Z dom0 6.18.64-1.qubes.fc41.x86_64 xen 4.19.6
/var/lib/qubes/vm-kernels/6.18.64-1.fc41-l3stock-r: root=/dev/mapper/dmroot ro nomodeset console=hvc0 rd_NO_PLYMOUTH rd.plymouth.enable=0 plymouth.enable=0 clocksource=tsc xen_scrub_pages=0 
/var/lib/qubes/vm-kernels/6.18.64-1.fc41-l3t14-r: root=/dev/mapper/dmroot ro nomodeset console=hvc0 rd_NO_PLYMOUTH rd.plymouth.enable=0 plymouth.enable=0 clocksource=tsc xen_scrub_pages=0 
xen-evtchn.ko in modules.img: stock Size: 29953, l3evtchn 

=== e2e-l3-v49-1: template e2e-l3-tpl, kernel 6.18.64-1.fc41
qvm-start exit=0 after 7 s (qvm-start waits for qrexec)
kernel 6.18.64-1.qubes.fc41.x86_64; cmdline privcmd: xen_privcmd.unrestricted
xen_evtchn module: /lib/modules/6.18.64-1.qubes.fc41.x86_64/kernel/drivers/xen/xen-evtchn.ko sig=Build time autogenerated kernel key taint=
libvchan: qubes-libvchan-xen-4.2.8-1.fc44.x86_64
qubesdb-read /name: e2e-l3-v49-1
gui-agent: active; Xorg: not-running
qrexec-agent pid 623: open /dev/xen fds:  1 /dev/xen/evtchn, 1 /dev/xen/gntalloc, 2 /dev/xen/hypercall, 4 /dev/xen/privcmd,
qubesdb-daemon pid 258: open /dev/xen fds:  1 /dev/xen/evtchn, 1 /dev/xen/gntdev, 2 /dev/xen/hypercall, 4 /dev/xen/privcmd,
qubes-gui pid 629: open /dev/xen fds:  1 /dev/xen/evtchn, 1 /dev/xen/gntalloc, 2 /dev/xen/hypercall, 4 /dev/xen/privcmd,
-- peer-death check: call into e2e-l3-peer, then qvm-kill the peer after 5 s
peer killed at 13:03:27
caller exit=255 after 10 s (124 = still waiting at 60 s)
  out: 2026-12-12 13:03:28.652 qrexec-client-vm[852]: process_io.c:251:qrexec_process_io: vchan connection closed early (fds: 1 -1 -1, status: -1 -1)
-- normal call after peer restart
done
normal call exit=0
-- reverse call (this qube is the service side, i.e. vchan client): e2e-l3-peer -> e2e-l3-v49-1 test.L3Count with 3 MB
3000000 exit=0 
-- dom0 -> qube calls: ok ok ok ok ok 
shutdown exit=0 after 4 s

=== e2e-l3-v49-2: template e2e-l3-tpl, kernel 6.18.64-1.fc41-l3t14-r
Error: Cannot connect to qrexec agent for 60 seconds, see /var/log/xen/console/guest-e2e-l3-v49-2.log for details
qvm-start exit=1 after 62 s (qvm-start waits for qrexec)
qube state: Halted

=== e2e-l3-v49-3: template e2e-l3-t49, kernel 6.18.64-1.fc41-l3t14-r
qvm-start exit=0 after 7 s (qvm-start waits for qrexec)
kernel 6.18.64-1.qubes.fc41.x86_64; cmdline privcmd: restricted
xen_evtchn module: /lib/modules/6.18.64-1.qubes.fc41.x86_64/kernel/drivers/xen/xen-evtchn.ko sig= taint=OE
libvchan: qubes-libvchan-xen-4.2.8-1.fc44.l3pr49.x86_64
qubesdb-read /name: e2e-l3-v49-3
gui-agent: active; Xorg: not-running
qrexec-agent pid 618: open /dev/xen fds:  1 /dev/xen/evtchn, 1 /dev/xen/gntalloc,
qubesdb-daemon pid 259: open /dev/xen fds:  1 /dev/xen/evtchn, 1 /dev/xen/gntdev,
qubes-gui pid 628: open /dev/xen fds:  1 /dev/xen/evtchn, 1 /dev/xen/gntalloc,
-- peer-death check: call into e2e-l3-peer, then qvm-kill the peer after 5 s
peer killed at 13:05:45
caller exit=255 after 10 s (124 = still waiting at 60 s)
  out: 2026-12-12 13:05:46.780 qrexec-client-vm[852]: process_io.c:251:qrexec_process_io: vchan connection closed early (fds: 1 -1 -1, status: -1 -1)
-- normal call after peer restart
done
normal call exit=0
-- reverse call (this qube is the service side, i.e. vchan client): e2e-l3-peer -> e2e-l3-v49-3 test.L3Count with 3 MB
3000000 exit=0 
-- dom0 -> qube calls: ok ok ok ok ok 
shutdown exit=0 after 4 s

=== e2e-l3-v49-6: template e2e-l3-t49, kernel 6.18.64-1.fc41-l3t14
qvm-start exit=0 after 8 s (qvm-start waits for qrexec)
kernel 6.18.64-1.qubes.fc41.x86_64; cmdline privcmd: xen_privcmd.unrestricted
xen_evtchn module: /lib/modules/6.18.64-1.qubes.fc41.x86_64/kernel/drivers/xen/xen-evtchn.ko sig= taint=OE
libvchan: qubes-libvchan-xen-4.2.8-1.fc44.l3pr49.x86_64
qubesdb-read /name: e2e-l3-v49-6
gui-agent: active; Xorg: not-running
qrexec-agent pid 628: open /dev/xen fds:  1 /dev/xen/evtchn, 1 /dev/xen/gntalloc,
qubesdb-daemon pid 257: open /dev/xen fds:  1 /dev/xen/evtchn, 1 /dev/xen/gntdev,
qubes-gui pid 629: open /dev/xen fds:  1 /dev/xen/evtchn, 1 /dev/xen/gntalloc,
-- peer-death check: call into e2e-l3-peer, then qvm-kill the peer after 5 s
peer killed at 13:06:58
caller exit=255 after 10 s (124 = still waiting at 60 s)
  out: 2026-12-12 13:06:58.705 qrexec-client-vm[881]: process_io.c:251:qrexec_process_io: vchan connection closed early (fds: 1 -1 -1, status: -1 -1)
-- normal call after peer restart
done
normal call exit=0
-- reverse call (this qube is the service side, i.e. vchan client): e2e-l3-peer -> e2e-l3-v49-6 test.L3Count with 3 MB
3000000 exit=0 
-- dom0 -> qube calls: ok ok ok ok ok 
shutdown exit=0 after 7 s
Connection to qubesd terminated, reconnecting in 1.0 seconds
Connection to qubesd terminated, reconnecting in 1.0 seconds
Connection to qubesd terminated, reconnecting in 1.0 seconds
Connection to qubesd terminated, reconnecting in 1.0 seconds
== done 2026-12-12T13:08:01Z


console of v49-2:
[2026-12-12 13:04:27] [    2.485078] xen_evtchn: module verification failed: signature and/or required key missing - tainting kernel
[2026-12-12 13:04:27] [    2.491003] xen:xen_evtchn: Event-channel device installed
[2026-12-12 13:04:27] [    2.655481] xen:xen_privcmd: No target domain found, blocking all hypercalls
Job qubes-sysinit.service/start running (57s / no limit)
```

</details>

<details><summary>Unit tests / CI on the PR head (GitHub checks)</summary>

```
PR QubesOS/qubes-core-vchan-xen#49 head 505731685e9f4b78f219ebf16dfa7b433c9ebbbc
status     success    policy/qubesos/code-signing  https://www.qubes-os.org/doc/code-signing/
status     pending    policy/qubesos/maintainer-tag  
status     success    continuous-integration/pullrequest  https://gitlab.com/QubesOS/qubes-core-vchan-xen/-/pipelines/3187760321
```

</details>

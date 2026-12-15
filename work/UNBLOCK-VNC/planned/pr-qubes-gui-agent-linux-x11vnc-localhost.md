# Title
`qubes-gui-vnc: bind x11vnc to localhost as documented [bug:low]`

# Target
- Repository: `QubesOS/qubes-gui-agent-linux`, base branch `main` (tested against `2ff799ab8542`, the same `qubes-run-x11vnc` as `v4.3.21`)
- Commit (author faycalbaklouti, unsigned until the judge signs it): `/srv/qubes-lab/runs/completion-20261212/UNBLOCK-VNC/patches/0001-qubes-gui-vnc-bind-x11vnc-to-localhost.patch`
- Proof: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/c2bd812b042666fbeb1b1598d9416ad68e9da2a0/proofs/QubesOS__qubes-gui-agent-linux__x11vnc-localhost-live/README.md

# PR Body

`qubes-run-x11vnc` starts x11vnc without `-localhost`, so the VNC server in `sys-gui-vnc` listens on `0.0.0.0:5900` and `[::]:5900`, with no password. The [GUI domain documentation](https://doc.qubes-os.org/en/latest/user/advanced-topics/gui-domain.html) says it runs on `localhost:5900` and is reached from another qube through `qubes.ConnectTCP`. This adds `-localhost`, so x11vnc listens on `127.0.0.1:5900` and `[::1]:5900` only. `qubes.ConnectTCP` connects to `127.0.0.1`, so `qvm-connect-tcp` keeps working.

Nothing is exposed in the default setup. `sys-gui-vnc` has no NetVM, and even with one attached the qube's own firewall drops inbound connections. The listener only becomes reachable if port 5900 is also opened in that firewall; then the NetVM side gets a VNC session with no password. With `-localhost` that connection is refused, and the only way in is the `qubes.ConnectTCP` policy, as the documentation describes. A setup that reaches x11vnc directly over a NetVM today would need `qvm-connect-tcp` from another qube instead.

Tested on Qubes OS 4.3.2 (Xen 4.19.6, nested lab) in a qube set up like `sys-gui-vnc` by the salt formula (Fedora 44, `qubes-gui-vnc-4.3.21`, lightdm, SELinux enforcing), booted fresh for each run with a NetVM attached:

| | Stock 4.3.21 | With `-localhost` |
|---|---|---|
| x11vnc listens on | `0.0.0.0:5900`, `[::]:5900` | `127.0.0.1:5900`, `[::1]:5900` |
| NetVM to the qube's port 5900, firewall as shipped | timed out | timed out |
| NetVM to the qube's port 5900, port opened in the qube's firewall | RFB 3.8, security type None | connection refused |
| `qvm-connect-tcp 5900:<qube>:5900` from a second qube | lightdm login screen | lightdm login screen |

The screen received through `qvm-connect-tcp` with this change:

![sys-gui-vnc-style qube's screen received through qvm-connect-tcp with -localhost](https://github.com/faycalbaklouti/qubes-os-security-lab/raw/c2bd812b042666fbeb1b1598d9416ad68e9da2a0/proofs/QubesOS__qubes-gui-agent-linux__x11vnc-localhost-live/vnc-patched.png)

Full record with both screenshots, the scripts and the qube setup: [proof README](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/c2bd812b042666fbeb1b1598d9416ad68e9da2a0/proofs/QubesOS__qubes-gui-agent-linux__x11vnc-localhost-live/README.md).

<details><summary>Before: stock qubes-gui-vnc 4.3.21, fresh boot with a NetVM attached</summary>

```text
[dom0]# bash run-phase.sh stock; bash local-check.sh stock
### [stock] dom0 dom0: boot_id 67a87fa9-1d40-4abe-a6a0-7488be1aa60a, kernel 6.18.66-2.qubes.fc41.x86_64, Xen 4.19.6 (2026-12-12T23:29:45Z)
qubes-core-dom0-4.3.53-1.fc41.noarch
qubes-core-qrexec-dom0-4.3.15-1.fc41.x86_64
qubes-gui-dom0-4.3.20-1.fc41.x86_64

### [stock] dom0: fresh boot of e2e-vnc-gui (2026-12-12T23:29:45Z)
e2e-vnc-cli|AppVM|Running|e2e-vnc-tpl|-|-
e2e-vnc-gui|AppVM|Running|e2e-vnc-tpl|e2e-vnc-net|10.137.0.24
e2e-vnc-net|AppVM|Running|e2e-vnc-tpl|-|10.137.0.26
e2e-vnc-tpl|TemplateVM|Halted|-|-|-
e2e-vnc-gui netvm=e2e-vnc-net
e2e-vnc-gui guivm=dom0
e2e-vnc-gui audiovm=
e2e-vnc-gui maxmem=4000
e2e-vnc-gui label=black
lightdm    on
guivm      on
guivm-vnc  on
dom0 /etc/qubes/policy.d/30-e2e-vnc.policy: qubes.ConnectTCP +5900 e2e-vnc-cli e2e-vnc-gui allow
x11vnc listening on port 5900 (3 s after qvm-start returned)

### [stock] e2e-vnc-gui: packages, SELinux, script, x11vnc process (2026-12-12T23:31:08Z)
qubes-gui-vnc-4.3.21-1.fc44.x86_64
qubes-gui-agent-4.3.21-1.fc44.x86_64
x11vnc-0.9.17-3.fc44.x86_64
lightdm-1.33.1-2.fc44.x86_64
lightdm-gtk-2.0.8-16.fc44.x86_64
qubes-vm-guivm-4.3.9-1.fc44.noarch
qubes-core-agent-4.3.48-1.fc44.x86_64
selinux-policy-targeted-44.13-1.fc44.noarch
getenforce: Enforcing
lightdm.service: active
system_u:object_r:bin_t:s0 /usr/bin/qubes-run-x11vnc
fd5bf54937e8454647cffeef15083fcdbb0594e9b0a5ff7302828524a7aa62b6  /usr/bin/qubes-run-x11vnc
rpm -V qubes-gui-vnc exit code: 0
129:    OPTIONS_VNC="-display :0 -auth /var/run/lightdm/root/:0 -forever"
    676 system_u:system_r:xserver_t:s0  /usr/bin/x11vnc -display :0 -auth /var/run/lightdm/root/:0 -forever
    793 system_u:system_r:xdm_t:s0-s0:c0.c1023 /usr/bin/lightdm-gtk-greeter

### [stock] e2e-vnc-gui: ss -ltnp 'sport = :5900' (2026-12-12T23:31:15Z)
State  Recv-Q Send-Q Local Address:Port Peer Address:PortProcess                         
LISTEN 0      32           0.0.0.0:5900      0.0.0.0:*    users:(("x11vnc",pid=676,fd=8))
LISTEN 0      32              [::]:5900         [::]:*    users:(("x11vnc",pid=676,fd=9))

### [stock] peer: e2e-vnc-net (the NetVM of e2e-vnc-gui) -> 10.137.0.24:5900, input firewall of e2e-vnc-gui as shipped (2026-12-12T23:31:20Z)
		type filter hook input priority filter; policy drop;
		counter packets 0 bytes 0
[rfb  8.041s] connect 10.137.0.24:5900 FAILED: timed out
		type filter hook input priority filter; policy drop;
		counter packets 7 bytes 364

### [stock] e2e-vnc-gui: open tcp/5900 in its own firewall (firewall doc, port forwarding, rule for the destination qube) (2026-12-12T23:31:30Z)
table ip qubes {
	chain custom-input {
		tcp dport 5900 ip daddr 10.137.0.24 ct state established,related,new counter packets 0 bytes 0 accept
	}
}

### [stock] peer: e2e-vnc-net -> 10.137.0.24:5900, tcp/5900 open in e2e-vnc-gui (2026-12-12T23:31:30Z)
[rfb  0.013s] TCP connected 10.137.0.24:5900 (local 10.137.0.26:51430)
[rfb  0.190s] server ProtocolVersion b'RFB 003.008\n'
[rfb  0.193s] security types offered [1] (1=None, 2=VNCAuth)
[rfb  0.196s] SecurityResult 0 (OK)
[rfb  0.200s] ServerInit 2048x1536 bpp=32 depth=24 name='e2e-vnc-gui:0'
[rfb  0.200s] handshake complete
table ip qubes {
	chain custom-input {
		tcp dport 5900 ip daddr 10.137.0.24 ct state established,related,new counter packets 8 bytes 346 accept
	}
}
custom-input flushed

### [stock] client: e2e-vnc-cli runs qvm-connect-tcp 5900:e2e-vnc-gui:5900, then an RFB client on 127.0.0.1:5900 saves the full screen (2026-12-12T23:31:32Z)
$ qvm-connect-tcp 5900:e2e-vnc-gui:5900
Binding TCP 'e2e-vnc-gui:5900' to 'localhost:5900'...
State  Recv-Q Send-Q Local Address:Port Peer Address:PortProcess                         
LISTEN 0      5            0.0.0.0:5900      0.0.0.0:*    users:(("socat",pid=1046,fd=5))
[rfb  0.020s] TCP connected 127.0.0.1:5900 (local 127.0.0.1:51130)
[rfb  0.183s] server ProtocolVersion b'RFB 003.008\n'
[rfb  0.188s] security types offered [1] (1=None, 2=VNCAuth)
[rfb  0.196s] SecurityResult 0 (OK)
[rfb  0.202s] ServerInit 2048x1536 bpp=32 depth=24 name='e2e-vnc-gui:0'
[rfb  1.016s] FramebufferUpdate received: 3145728 of 3145728 pixels
[rfb  1.439s] saved /tmp/vnc-stock.png (2048x1536 PNG, 19499 bytes)
rfb_probe.py exit code: 0
stopped the qvm-connect-tcp socat
5cf41c3557c327d2b63b01963c24fb2362c2b842affd61c677e19092385176e4  /root/e2e/unblock-vnc/vnc-stock.png
/root/e2e/unblock-vnc/vnc-stock.png: PNG image data, 2048 x 1536, 8-bit/color RGB, non-interlaced

### [stock] e2e-vnc-gui: x11vnc connection log and SELinux denials this boot (2026-12-12T23:31:38Z)
2026-12-12T23:31:05+00:00 e2e-vnc-gui qubes-run-x11vnc[676]: 12/12/2026 23:31:05 listen6: bind: Address already in use
2026-12-12T23:31:05+00:00 e2e-vnc-gui qubes-run-x11vnc[676]: 12/12/2026 23:31:05 Not listening on IPv6 interface.
2026-12-12T23:31:28+00:00 e2e-vnc-gui qubes-run-x11vnc[676]: 12/12/2026 23:31:28 Got connection from client 10.137.0.26
2026-12-12T23:31:28+00:00 e2e-vnc-gui qubes-run-x11vnc[676]: 12/12/2026 23:31:28 rfbProcessClientSecurityType: executing handler for type 1
2026-12-12T23:31:28+00:00 e2e-vnc-gui qubes-run-x11vnc[676]: 12/12/2026 23:31:28 rfbProcessClientSecurityType: returning securityResult for client rfb version >= 3.8
2026-12-12T23:31:28+00:00 e2e-vnc-gui qubes-run-x11vnc[676]: 12/12/2026 23:31:28 client_count: 0
2026-12-12T23:31:30+00:00 e2e-vnc-gui qubes-run-x11vnc[676]: 12/12/2026 23:31:30 Got connection from client 127.0.0.1
2026-12-12T23:31:30+00:00 e2e-vnc-gui qubes-run-x11vnc[676]: 12/12/2026 23:31:30 rfbProcessClientSecurityType: executing handler for type 1
2026-12-12T23:31:30+00:00 e2e-vnc-gui qubes-run-x11vnc[676]: 12/12/2026 23:31:30 rfbProcessClientSecurityType: returning securityResult for client rfb version >= 3.8
2026-12-12T23:31:31+00:00 e2e-vnc-gui qubes-run-x11vnc[676]: 12/12/2026 23:31:31 client_count: 0
SELinux AVC denials this boot: 1
Dec 12 23:30:22 fedora audit[350]: AVC avc:  denied  { sendto } for  pid=350 comm="systemd-oomd" path="/run/systemd/journal/socket" scontext=system_u:system_r:systemd_oomd_t:s0 tcontext=system_u:system_r:syslogd_t:s0 tclass=unix_dgram_socket permissive=1

### [stock] end of run (2026-12-12T23:31:39Z)

### [stock] local clients inside e2e-vnc-gui: 127.0.0.1:5900 and [::1]:5900 (2026-12-12T23:31:50Z)
[rfb  0.021s] TCP connected 127.0.0.1:5900 (local 127.0.0.1:36438)
[rfb  0.124s] server ProtocolVersion b'RFB 003.008\n'
[rfb  0.130s] security types offered [1] (1=None, 2=VNCAuth)
[rfb  0.130s] SecurityResult 0 (OK)
[rfb  0.130s] ServerInit 2048x1536 bpp=32 depth=24 name='e2e-vnc-gui:0'
[rfb  0.130s] handshake complete
[rfb  0.032s] TCP connected ::1:5900 (local ::1:47830)
[rfb  0.188s] server ProtocolVersion b'RFB 003.008\n'
[rfb  0.190s] security types offered [1] (1=None, 2=VNCAuth)
[rfb  0.191s] SecurityResult 0 (OK)
[rfb  0.193s] ServerInit 2048x1536 bpp=32 depth=24 name='e2e-vnc-gui:0'
[rfb  0.194s] handshake complete
```

</details>

<details><summary>After: the diff applied to qubes-run-x11vnc in the template, fresh boot with a NetVM attached</summary>

```text
[dom0]# bash prep-patched.sh
### [prep-patched] dom0 dom0: boot_id 67a87fa9-1d40-4abe-a6a0-7488be1aa60a (2026-12-12T23:38:02Z)

### [prep-patched] shut down e2e-vnc-gui, start the throwaway template e2e-vnc-tpl (2026-12-12T23:38:02Z)

### [prep-patched] e2e-vnc-tpl: apply the upstream diff to /usr/bin/qubes-run-x11vnc (package qubes-gui-vnc) (2026-12-12T23:39:22Z)
qubes-gui-vnc-4.3.21-1.fc44.x86_64
fd5bf54937e8454647cffeef15083fcdbb0594e9b0a5ff7302828524a7aa62b6  /usr/bin/qubes-run-x11vnc
patch(1) is not in this template; installing it in the throwaway clone
2026-12-12 23:43:33.181 qrexec-client-vm[4149]: qrexec-agent-data.c:371:handle_data_client: Data vchan connection failed
Error: Command `qrexec-client-vm dom0 qubes.FeaturesRequest` returned exit code 1
[4/4] Installing patch-0:2.8-4.fc44.x86 100% |   1.0 KiB/s | 228.1 KiB |  03m45s
patch-2.8-4.fc44.x86_64
diff --git a/appvm-scripts/usrbin/qubes-run-x11vnc b/appvm-scripts/usrbin/qubes-run-x11vnc
index 07bc40c..161efc1 100644
--- a/appvm-scripts/usrbin/qubes-run-x11vnc
+++ b/appvm-scripts/usrbin/qubes-run-x11vnc
@@ -126,7 +126,7 @@ guivm_vnc() {
     X11VNC=/usr/bin/x11vnc
 
     # WIP: Ensure to have the good set of x11vnc options.
-    OPTIONS_VNC="-display :0 -auth /var/run/lightdm/root/:0 -forever"
+    OPTIONS_VNC="-display :0 -auth /var/run/lightdm/root/:0 -localhost -forever"
 
     if [ -e /sys/fs/selinux ] && command -v runcon >/dev/null; then
         X11VNC="runcon -t xserver_t $X11VNC"
patching file /usr/bin/qubes-run-x11vnc
-rwxr-xr-x. 1 root root system_u:object_r:bin_t:s0 4336 Dec 12 23:43 /usr/bin/qubes-run-x11vnc
--- /root/qubes-run-x11vnc.stock	2026-09-03 00:00:00.000000000 +0000
+++ /usr/bin/qubes-run-x11vnc	2026-12-12 23:43:35.486571015 +0000
@@ -126,7 +126,7 @@
     X11VNC=/usr/bin/x11vnc
 
     # WIP: Ensure to have the good set of x11vnc options.
-    OPTIONS_VNC="-display :0 -auth /var/run/lightdm/root/:0 -forever"
+    OPTIONS_VNC="-display :0 -auth /var/run/lightdm/root/:0 -localhost -forever"
 
     if [ -e /sys/fs/selinux ] && command -v runcon >/dev/null; then
         X11VNC="runcon -t xserver_t $X11VNC"
diff exit code: 1
71441749d8580df254f1a034a9d6d61f2de5d03013ad3679b3dcc7f9f38e55c9  /usr/bin/qubes-run-x11vnc
bash -n: OK
S.5....T.    /usr/bin/qubes-run-x11vnc
rpm -V qubes-gui-vnc exit code: 1
template step exit code: 0

### [prep-patched] shut down e2e-vnc-tpl (2026-12-12T23:43:36Z)
e2e-vnc-cli|Running
e2e-vnc-gui|Halted
e2e-vnc-net|Running
e2e-vnc-tpl|Halted
[dom0]# bash run-phase.sh patched; bash local-check.sh patched
### [patched] dom0 dom0: boot_id 67a87fa9-1d40-4abe-a6a0-7488be1aa60a, kernel 6.18.66-2.qubes.fc41.x86_64, Xen 4.19.6 (2026-12-12T23:43:45Z)
qubes-core-dom0-4.3.53-1.fc41.noarch
qubes-core-qrexec-dom0-4.3.15-1.fc41.x86_64
qubes-gui-dom0-4.3.20-1.fc41.x86_64

### [patched] dom0: fresh boot of e2e-vnc-gui (2026-12-12T23:43:45Z)
e2e-vnc-cli|AppVM|Running|e2e-vnc-tpl|-|-
e2e-vnc-gui|AppVM|Running|e2e-vnc-tpl|e2e-vnc-net|10.137.0.24
e2e-vnc-net|AppVM|Running|e2e-vnc-tpl|-|10.137.0.26
e2e-vnc-tpl|TemplateVM|Halted|-|-|-
e2e-vnc-gui netvm=e2e-vnc-net
e2e-vnc-gui guivm=dom0
e2e-vnc-gui audiovm=
e2e-vnc-gui maxmem=4000
e2e-vnc-gui label=black
lightdm    on
guivm      on
guivm-vnc  on
dom0 /etc/qubes/policy.d/30-e2e-vnc.policy: qubes.ConnectTCP +5900 e2e-vnc-cli e2e-vnc-gui allow
x11vnc listening on port 5900 (3 s after qvm-start returned)

### [patched] e2e-vnc-gui: packages, SELinux, script, x11vnc process (2026-12-12T23:45:18Z)
qubes-gui-vnc-4.3.21-1.fc44.x86_64
qubes-gui-agent-4.3.21-1.fc44.x86_64
x11vnc-0.9.17-3.fc44.x86_64
lightdm-1.33.1-2.fc44.x86_64
lightdm-gtk-2.0.8-16.fc44.x86_64
qubes-vm-guivm-4.3.9-1.fc44.noarch
qubes-core-agent-4.3.48-1.fc44.x86_64
selinux-policy-targeted-44.13-1.fc44.noarch
getenforce: Enforcing
lightdm.service: active
system_u:object_r:bin_t:s0 /usr/bin/qubes-run-x11vnc
71441749d8580df254f1a034a9d6d61f2de5d03013ad3679b3dcc7f9f38e55c9  /usr/bin/qubes-run-x11vnc
S.5....T.    /usr/bin/qubes-run-x11vnc
rpm -V qubes-gui-vnc exit code: 1
129:    OPTIONS_VNC="-display :0 -auth /var/run/lightdm/root/:0 -localhost -forever"
    677 system_u:system_r:xserver_t:s0  /usr/bin/x11vnc -display :0 -auth /var/run/lightdm/root/:0 -localhost -forever
    792 system_u:system_r:xdm_t:s0-s0:c0.c1023 /usr/bin/lightdm-gtk-greeter

### [patched] e2e-vnc-gui: ss -ltnp 'sport = :5900' (2026-12-12T23:45:25Z)
State  Recv-Q Send-Q Local Address:Port Peer Address:PortProcess                         
LISTEN 0      32         127.0.0.1:5900      0.0.0.0:*    users:(("x11vnc",pid=677,fd=8))
LISTEN 0      32             [::1]:5900         [::]:*    users:(("x11vnc",pid=677,fd=9))

### [patched] peer: e2e-vnc-net (the NetVM of e2e-vnc-gui) -> 10.137.0.24:5900, input firewall of e2e-vnc-gui as shipped (2026-12-12T23:45:30Z)
		type filter hook input priority filter; policy drop;
		counter packets 0 bytes 0
[rfb  8.032s] connect 10.137.0.24:5900 FAILED: timed out
		type filter hook input priority filter; policy drop;
		counter packets 7 bytes 364

### [patched] e2e-vnc-gui: open tcp/5900 in its own firewall (firewall doc, port forwarding, rule for the destination qube) (2026-12-12T23:45:39Z)
table ip qubes {
	chain custom-input {
		tcp dport 5900 ip daddr 10.137.0.24 ct state established,related,new counter packets 0 bytes 0 accept
	}
}

### [patched] peer: e2e-vnc-net -> 10.137.0.24:5900, tcp/5900 open in e2e-vnc-gui (2026-12-12T23:45:40Z)
[rfb  0.016s] connect 10.137.0.24:5900 FAILED: [Errno 111] Connection refused
table ip qubes {
	chain custom-input {
		tcp dport 5900 ip daddr 10.137.0.24 ct state established,related,new counter packets 1 bytes 52 accept
	}
}
custom-input flushed

### [patched] client: e2e-vnc-cli runs qvm-connect-tcp 5900:e2e-vnc-gui:5900, then an RFB client on 127.0.0.1:5900 saves the full screen (2026-12-12T23:45:41Z)
$ qvm-connect-tcp 5900:e2e-vnc-gui:5900
Binding TCP 'e2e-vnc-gui:5900' to 'localhost:5900'...
State  Recv-Q Send-Q Local Address:Port Peer Address:PortProcess                         
LISTEN 0      5            0.0.0.0:5900      0.0.0.0:*    users:(("socat",pid=1526,fd=5))
[rfb  0.033s] TCP connected 127.0.0.1:5900 (local 127.0.0.1:43858)
[rfb  0.215s] server ProtocolVersion b'RFB 003.008\n'
[rfb  0.220s] security types offered [1] (1=None, 2=VNCAuth)
[rfb  0.224s] SecurityResult 0 (OK)
[rfb  0.229s] ServerInit 2048x1536 bpp=32 depth=24 name='e2e-vnc-gui:0'
[rfb  2.239s] FramebufferUpdate received: 3145728 of 3145728 pixels
[rfb  2.820s] saved /tmp/vnc-patched.png (2048x1536 PNG, 19714 bytes)
rfb_probe.py exit code: 0
stopped the qvm-connect-tcp socat
ddbf3fabe4fdf98c72cb4b04ec3fc7804887694e07ac95b0de9492f74ead6e0f  /root/e2e/unblock-vnc/vnc-patched.png
/root/e2e/unblock-vnc/vnc-patched.png: PNG image data, 2048 x 1536, 8-bit/color RGB, non-interlaced

### [patched] e2e-vnc-gui: x11vnc connection log and SELinux denials this boot (2026-12-12T23:45:47Z)
2026-12-12T23:45:01+00:00 e2e-vnc-gui qubes-run-x11vnc[677]: #@  You are using the -localhost option and that is a good   @#
2026-12-12T23:45:17+00:00 e2e-vnc-gui qubes-run-x11vnc[677]: 12/12/2026 23:45:17 listen6: bind: Address already in use
2026-12-12T23:45:17+00:00 e2e-vnc-gui qubes-run-x11vnc[677]: 12/12/2026 23:45:17 Not listening on IPv6 interface.
2026-12-12T23:45:17+00:00 e2e-vnc-gui qubes-run-x11vnc[677]: The VNC desktop is:      localhost:0
2026-12-12T23:45:42+00:00 e2e-vnc-gui qubes-run-x11vnc[677]: 12/12/2026 23:45:42 Got connection from client 127.0.0.1
2026-12-12T23:45:43+00:00 e2e-vnc-gui qubes-run-x11vnc[677]: 12/12/2026 23:45:43 rfbProcessClientSecurityType: executing handler for type 1
2026-12-12T23:45:43+00:00 e2e-vnc-gui qubes-run-x11vnc[677]: 12/12/2026 23:45:43 rfbProcessClientSecurityType: returning securityResult for client rfb version >= 3.8
2026-12-12T23:45:45+00:00 e2e-vnc-gui qubes-run-x11vnc[677]: 12/12/2026 23:45:45 client_count: 0
SELinux AVC denials this boot: 1
Dec 12 23:44:23 fedora audit[352]: AVC avc:  denied  { sendto } for  pid=352 comm="systemd-oomd" path="/run/systemd/journal/socket" scontext=system_u:system_r:systemd_oomd_t:s0 tcontext=system_u:system_r:syslogd_t:s0 tclass=unix_dgram_socket permissive=1

### [patched] end of run (2026-12-12T23:45:47Z)

### [patched] local clients inside e2e-vnc-gui: 127.0.0.1:5900 and [::1]:5900 (2026-12-12T23:45:47Z)
[rfb  0.032s] TCP connected 127.0.0.1:5900 (local 127.0.0.1:37186)
[rfb  0.185s] server ProtocolVersion b'RFB 003.008\n'
[rfb  0.189s] security types offered [1] (1=None, 2=VNCAuth)
[rfb  0.189s] SecurityResult 0 (OK)
[rfb  0.189s] ServerInit 2048x1536 bpp=32 depth=24 name='e2e-vnc-gui:0'
[rfb  0.190s] handshake complete
[rfb  0.011s] TCP connected ::1:5900 (local ::1:45606)
[rfb  0.267s] server ProtocolVersion b'RFB 003.008\n'
[rfb  0.267s] security types offered [1] (1=None, 2=VNCAuth)
[rfb  0.267s] SecurityResult 0 (OK)
[rfb  0.267s] ServerInit 2048x1536 bpp=32 depth=24 name='e2e-vnc-gui:0'
[rfb  0.267s] handshake complete
```

</details>

Written with AI assistance.

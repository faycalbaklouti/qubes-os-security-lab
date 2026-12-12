<details><summary>Before: stock f433e66 on FreeBSD 14.5-RELEASE (ZFS jails + Xorg/Xephyr)</summary>

```text
Warning: Permanently added '[127.0.0.1]:22888' (ED25519) to the list of known hosts.
=== BawdyAnarchist/quBSD#14 Live FreeBSD 14.5 End-to-End Proof ===
Date (UTC): 2026-12-12T11:00:07Z
OS: FreeBSD qubsdhost 14.5-RELEASE FreeBSD 14.5-RELEASE releng/14.5-n274872-4099b5c82880 GENERIC amd64
freebsd-version -kru: 14.5-RELEASE 14.5-RELEASE 14.5-RELEASE 
Host KVM KSM: enabled on AWS host (functional isolation & X11 test; no timing claims)
Compiler: FreeBSD clang version 21.1.8 (https://github.com/llvm/llvm-project.git llvmorg-21.1.8-0-g2078da43e25a)
Stock base SHA: f433e66c89b804bc17f1e8ad759d419994ab76f0
PR #14 head SHA: 86d7cc8bd59dddbb33c7958554bbb4e20e4f5ba1
xorg-server-21.1.26_1,1
xf86-video-vesa-2.6.0
xephyr-21.1.26_1,1
xclip-0.13.99
xrdb-1.2.3
xterm-411_1
scrot-2.0.0
xdotool-4.20260303.1,1
socat-1.8.1.3_1
bspwm-0.9.12
libX11-1.8.14_1,1
libXi-1.8.4_1,1
libXfixes-6.0.2_1
Host real Xorg (:0 on VM VGA framebuffer) pid: 6186

============================================================
TESTING VARIANT: stock(SHA f433e66c89b804bc17f1e8ad759d419994ab76f0)
============================================================
testcell: created
   JID  IP Address      Hostname                      Path
    24                  testcell                      /qubsd/testcell
[stock] TEST 1a (_CMD quote-breakout eval on host): rc=0 host_exec=YES_HOST_ROOT_EXEC(uid=0(root) gid=0(wheel) groups=0(wheel),5(operator))
[stock] TEST 1b (-d DPI eval injection on host): host_exec=YES_HOST_ROOT_EXEC(uid=0(root) gid=0(wheel) groups=0(wheel),5(operator)) msg=Xft.dpi: 96 
testcell: created
[stock] TEST 2a (jail .Xresources #include host file): host_secret_leaked=YES_LEAKED_HOST_FILE xrdb=*secretHash:	SUPERSECRET_HOST_MASTER_PASSWD_HASH;XTerm*background:	black;
testcell: created
[stock] TEST 2b (jail .Xresources TOCTOU symlink swap race): host_secret_leaked=YES_LEAKED_HOST_FILE xrdb=*secretHash:	SUPERSECRET_HOST_MASTER_PASSWD_HASH;
testcell: created
[stock] REGRESSION normal qb-cmd -w xterm + xrdb -query: XTerm*background:	darkslateblue;XTerm*foreground:	white;
[stock] TEST 3 (xephyr-xclip XI_RawKeyRelease): after_released_mods_then_plain_c='HOST_INITIAL_CLIP' after_real_CtrlShiftC='HOST_RESET_CLIP'
```

</details>

<details><summary>After + regression: PR #14 (86d7cc8) on FreeBSD 14.5-RELEASE (ZFS jails + Xorg/Xephyr)</summary>

```text
Warning: Permanently added '[127.0.0.1]:22888' (ED25519) to the list of known hosts.
=== BawdyAnarchist/quBSD#14 Live FreeBSD 14.5 End-to-End Proof ===
Date (UTC): 2026-12-12T11:00:07Z
OS: FreeBSD qubsdhost 14.5-RELEASE FreeBSD 14.5-RELEASE releng/14.5-n274872-4099b5c82880 GENERIC amd64
freebsd-version -kru: 14.5-RELEASE 14.5-RELEASE 14.5-RELEASE 
Host KVM KSM: enabled on AWS host (functional isolation & X11 test; no timing claims)
Compiler: FreeBSD clang version 21.1.8 (https://github.com/llvm/llvm-project.git llvmorg-21.1.8-0-g2078da43e25a)
Stock base SHA: f433e66c89b804bc17f1e8ad759d419994ab76f0
PR #14 head SHA: 86d7cc8bd59dddbb33c7958554bbb4e20e4f5ba1
xorg-server-21.1.26_1,1
xf86-video-vesa-2.6.0
xephyr-21.1.26_1,1
xclip-0.13.99
xrdb-1.2.3
xterm-411_1
scrot-2.0.0
xdotool-4.20260303.1,1
socat-1.8.1.3_1
bspwm-0.9.12
libX11-1.8.14_1,1
libXi-1.8.4_1,1
libXfixes-6.0.2_1
Host real Xorg (:0 on VM VGA framebuffer) pid: 6186

============================================================
TESTING VARIANT: patched(SHA 86d7cc8bd59dddbb33c7958554bbb4e20e4f5ba1)
============================================================
X connection to :270 broken (explicit kill or server shutdown).
testcell: created
   JID  IP Address      Hostname                      Path
    28                  testcell                      /qubsd/testcell
[patched] TEST 1a (_CMD quote-breakout eval on host): rc=0 host_exec=no
[patched] TEST 1b (-d DPI eval injection on host): host_exec=no msg=  Invalid DPI value: 96 ; id > /tmp/host_eval_dpi ; echo 96 
testcell: created
[patched] TEST 2a (jail .Xresources #include host file): host_secret_leaked=no xrdb=XTerm*background:	black;
testcell: created
[patched] TEST 2b (jail .Xresources TOCTOU symlink swap race): host_secret_leaked=no xrdb=;
testcell: created
[patched] REGRESSION normal qb-cmd -w xterm + xrdb -query: XTerm*background:	darkslateblue;XTerm*foreground:	white;
[patched] TEST 3 (xephyr-xclip XI_RawKeyRelease): after_released_mods_then_plain_c='HOST_INITIAL_CLIP' after_real_CtrlShiftC='HOST_RESET_CLIP'
=== QUBSD #14 FREEBSD 14.5 END-TO-END PROOF COMPLETE ===
X connection to :310 broken (explicit kill or server shutdown).
```

</details>

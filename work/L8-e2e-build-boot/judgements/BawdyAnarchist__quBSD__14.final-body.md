On stock quBSD, a crafted `qb-cmd` argument or `-d` DPI value runs commands as root on the host, and a jail's `.Xresources` can load a root-only host file into the jail's Xephyr. This fixes the bugs reported in #13, on top of `f433e66` and keeping `append _CMDS`, `execute_commands`, `QB_DRY_RUN` and `TRY` as they are.

```text
[stock] TEST 1a (_CMD quote-breakout eval on host): rc=0 host_exec=YES_HOST_ROOT_EXEC(uid=0(root) gid=0(wheel) groups=0(wheel),5(operator))
[stock] TEST 1b (-d DPI eval injection on host): host_exec=YES_HOST_ROOT_EXEC(uid=0(root) gid=0(wheel) groups=0(wheel),5(operator)) msg=Xft.dpi: 96 
[stock] TEST 2a (jail .Xresources #include host file): host_secret_leaked=YES_LEAKED_HOST_FILE xrdb=*secretHash:	SUPERSECRET_HOST_MASTER_PASSWD_HASH;XTerm*background:	black;
[stock] TEST 2b (jail .Xresources TOCTOU symlink swap race): host_secret_leaked=YES_LEAKED_HOST_FILE xrdb=*secretHash:	SUPERSECRET_HOST_MASTER_PASSWD_HASH;
[patched] TEST 1a (_CMD quote-breakout eval on host): rc=0 host_exec=no
[patched] TEST 1b (-d DPI eval injection on host): host_exec=no msg=  Invalid DPI value: 96 ; id > /tmp/host_eval_dpi ; echo 96 
[patched] TEST 2a (jail .Xresources #include host file): host_secret_leaked=no xrdb=XTerm*background:	black;
[patched] TEST 2b (jail .Xresources TOCTOU symlink swap race): host_secret_leaked=no xrdb=;
[patched] REGRESSION normal qb-cmd -w xterm + xrdb -query: XTerm*background:	darkslateblue;XTerm*foreground:	white;
```

What changes:

- `$CELL`, `$_USER`, `$_SHELL`, `$_COMPAT`, `$_DPI`, `$_socket` and `$_REDIRECT` are checked as whole strings with POSIX `case`, so multi-line values can't be smuggled through the line-by-line `eval` or into `master.passwd.local`. `$_CMD`, `$_xresources` and `daemon -t` titles are single-quoted, and `/compat` commands are passed as positional parameters.
- The jail's `.Xresources` is read with `jexec -l -U "$_USER" ... cat` and piped to `xrdb -nocpp`, and symlinks on the file and its parent directories are rejected. Reading it inside the jail matters because the jail controls how long `life_await_xephyr_launch` waits, so it could swap the file for a symlink to a host file before host-root `xrdb` opened it.
- `exec.poststart` rejects unsafe or multi-line `/compat/*` names, `exec.created` removes `resolvconf.conf` symlinks inside `chroot`, and `ops.sh` mounts VM zvols `nosuid,noexec`.
- `c_code/xephyr-xclip.c` no longer leaves `ctrl_dn`/`shift_dn` stuck on `XI_RawKeyRelease`. The live `TEST 3` line prints the same result on stock and with this PR, so it doesn't show this fix; that change rests on the non-live tests below and the native compile.

Tested end to end on a booted FreeBSD 14.5-RELEASE amd64 ZFS system under KVM (`clang 21.1.8`, `xorg-server 21.1.26`, `xephyr 21.1.26`, `xrdb 1.2.3`, `xterm 411`, `bspwm 0.9.12`) with real jails (`jail -c`, `jexec`, `nullfs`), host `Xorg :0` on the VM's VGA framebuffer, and a `Xephyr` per jail. With PR head `86d7cc8`, `c_code/xephyr-xclip.c` builds with the native FreeBSD Clang (`-Wall -Wextra -Werror -std=c11`) and jailed `qb-cmd -w` GUI apps render in Xephyr with the sanitized `.Xresources` applied.

Other tests: `/bin/sh -n` and `bash --posix -n` (5/5), Clang ASan/UBSan (4/4), shell security suite (8/8), and functional `qb-cmd` `DRY_RUN`/`TRY` tests (3/3). The `.Xresources` change was also tested on Linux with Xvfb, running the real `compose_xresources_modifications` with `jexec` stubbed by `chroot`: a symlink swapped in after the check no longer loads the host file, and normal jail and host `.Xresources` still load.

Record, logs and screenshot: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/87acd18ff848b5585c5e010965087904affa41a4/proofs/BawdyAnarchist__quBSD__14/README.md

Whole-VM FreeBSD 14.5-RELEASE framebuffer capture (`Xorg :0`, `bspwm`, `Xephyr :311`, jailed `xterm`):

![FreeBSD 14.5-RELEASE whole-VM framebuffer](https://github.com/faycalbaklouti/qubes-os-security-lab/raw/87acd18ff848b5585c5e010965087904affa41a4/proofs/BawdyAnarchist__quBSD__14/qubsd-freebsd-vm-framebuffer.png)

Fixes #13

Full traces of the runs above (verbatim; lab host names removed):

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

Full file: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/87acd18ff848b5585c5e010965087904affa41a4/proofs/BawdyAnarchist__quBSD__14/trace-before-stock.log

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

Full file: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/87acd18ff848b5585c5e010965087904affa41a4/proofs/BawdyAnarchist__quBSD__14/trace-after-pr14.log

</details>

Written with AI assistance.

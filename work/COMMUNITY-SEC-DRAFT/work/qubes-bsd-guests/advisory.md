Title: OpenBSD drop 1 template ships without seven userland security fixes [sec:mid]

A malicious net qube controls the DNS answers that reach the OpenBSD qubes behind it. In qubes made from the drop 1 template, the libc resolver that parses those answers lacks OpenBSD erratum 015, the fix for "a buffer overflow in the libc stub DNS resolver". With a crafted answer the attacker can attempt to exploit that overflow in any program in the qube that looks up a name. That would cross from the net qube into a qube it serves. At most it gives control of that program, inside that one qube. I didn't write an exploit and didn't analyse whether it gets that far. I verified on Qubes OS 4.3.2 that the shipped template lists no installed OpenBSD patch.

This affects networked qubes made from the template until the template's own updater has run. The drop is for testers, and the README says ["Not for daily use or production networks yet"](https://github.com/Nio692001/qubes-bsd-guests/blob/2394eb61fc8ed344264e222c86eb3087f40e5c7c/README.md#L3). The libc in the image still has the limit that erratum 015 lowers. I read that from the image file, not in the running qube.

OpenBSD's errata page labels seven of the nine userland errata that the image lacks "SECURITY FIX". Besides the resolver, they fix nsd, zlib, the X libraries, the X server, the X font libraries and the tool that updates the CA certificates and time zone data. The Xen kernel is built with all 26 kernel errata, which matches the README row ["8.0, errata up to 035"](https://github.com/Nio692001/qubes-bsd-guests/blob/2394eb61fc8ed344264e222c86eb3087f40e5c7c/README.md#L23). The rest of the base system is the 8.0 release as built. `/var/syspatch` in the image is empty, so `syspatch` offers all 35 patches, the kernel ones too.

The [tester guide](https://github.com/Nio692001/qubes-bsd-guests/blob/2394eb61fc8ed344264e222c86eb3087f40e5c7c/docs/TESTER-GUIDE.md#L62) says errata come through `syspatch` in the template, but its [test steps](https://github.com/Nio692001/qubes-bsd-guests/blob/2394eb61fc8ed344264e222c86eb3087f40e5c7c/docs/TESTER-GUIDE.md#L58) never run it. The template's update check doesn't start under the default dom0 settings either. [`qubes_update_check`](https://github.com/Nio692001/qubes-bsd-guests/blob/2394eb61fc8ed344264e222c86eb3087f40e5c7c/openbsd/agent/qubes-vm-agent/files/etc/rc.d/qubes_update_check#L12-L14) waits for the service key `qubes-update-check` to be 1, and dom0 sets no such key. So dom0 shows no pending update.

Affected: release `openbsd-drop1` at commit `2394eb6`, package `qubes-template-openbsd-8` 8.0.1-1. In my tests the template's own updater, `qubes.InstallUpdatesGUI`, installed the missing patches:

| In the template | Shipped | After the updater |
|---|---|---|
| Patches that `syspatch -l` lists | 0 | 35 |
| Patches that `syspatch -c` still offers | 35 | 0 |
| sha256 of the three static Qubes binaries | as built | unchanged |

On my nested test system the updater stopped with exit 24 when I started it right after boot, because `reorder_kernel` was still running. Once that had finished, it installed all 35 patches, and a qube created from the updated template started. On fast hardware the window is probably shorter.

Three of the template's Qubes binaries are statically linked: `qubes-img-rgba`, `qubes-set-monitor-layout` and `qgui-xwin`. OpenBSD's patch for 015 says to rebuild statically linked programs after libc, and the updater doesn't change these three. I don't claim an attack through them.

A new drop could ship the base patched and recorded in `/var/syspatch`, with the three static binaries rebuilt against it. The agent could start the update check when dom0 sets no service key, as the [Linux agent does](https://github.com/QubesOS/qubes-core-agent-linux/blob/573c5c057134b6966c2d507e671d7f55dfbd5e1b/vm-systemd/qubes-sysinit.sh#L11-L12). Until then, the README could give the kernel and userland patch levels separately. The tester guide could ask testers to run the updater once `reorder_kernel` has finished, and drop the [line](https://github.com/Nio692001/qubes-bsd-guests/blob/2394eb61fc8ed344264e222c86eb3087f40e5c7c/docs/TESTER-GUIDE.md#L74) that X is only updated with a new template package. I didn't build or test any of these changes.

The logs, the scripts of the second run and the file comparisons are already public, in my tracker. They contain no exploit: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/TRACKER_SHA/proofs/Nio692001__qubes-bsd-guests__openbsd-drop1-base-errata/README.md

<details>
<summary>First run on Qubes OS 4.3.2: the commands and their output, before and after the updater</summary>

```text
### environment
$ cat /proc/sys/kernel/random/boot_id
<redacted>
[rc=0]
$ date -u
Mon Dec 14 12:28:47 PM UTC 2026
[rc=0]
$ qvm-prefs openbsd-8 qrexec_timeout
600
[rc=0]
$ qvm-features openbsd-8 updates-available
[rc=1]

### start the template; base patches before the update
$ qvm-start openbsd-8
[rc=0]
start took 218 s
$ qvm-run -p -u root openbsd-8 echo "installed patches: $(syspatch -l | wc -l)"; ls -l /usr/lib/libz.so.7.2 /usr/lib/libssl.so.60.2 /usr/X11R6/lib/libX11.so.19.0 /usr/X11R6/lib/libXpm.so.10.0 /usr/X11R6/bin/Xorg; sha256 /usr/lib/libz.so.7.2 /usr/X11R6/lib/libXpm.so.10.0 /usr/X11R6/bin/Xorg
installed patches:        0
-rwxr-xr-x  1 root  bin  3049880 Oct  7 05:46 /usr/X11R6/bin/Xorg
-rw-r--r--  1 root  bin  1562376 Oct  7 05:28 /usr/X11R6/lib/libX11.so.19.0
-rw-r--r--  1 root  bin    88032 Oct  7 05:30 /usr/X11R6/lib/libXpm.so.10.0
-r--r--r--  1 root  bin  1748088 Oct  7 04:40 /usr/lib/libssl.so.60.2
-r--r--r--  1 root  bin   301832 Oct  7 04:40 /usr/lib/libz.so.7.2
SHA256 (/usr/lib/libz.so.7.2) = 2e31a93681362b560f789a605bbc0e64a512ccccdfff0b28f7a8cf881d5b8b67
SHA256 (/usr/X11R6/lib/libXpm.so.10.0) = 3a7904185606cdb32a74240afcc6c6c5234523f83419c25b98c268c183c2d416
SHA256 (/usr/X11R6/bin/Xorg) = dc8edd6c700bd0a4bf1edd3c68bd6060513654494ad56ff16070e0a45033c0bf
[rc=0]

### the template's own check, run once by hand (it does not start by itself, see the note on the update check)
$ qvm-run -p -u root openbsd-8 /usr/local/libexec/qubes/upgrades-status-notify started-by-init; echo "notify rc=$?"; grep qubes-update-check /var/log/messages | tail -1
notify rc=0
Dec 14 12:38:34 openbsd-8 qubes-update-check: told dom0: updates-available=1
[rc=0]
$ qvm-features openbsd-8 updates-available
1
[rc=0]

### the update, through the template's own update service (what dom0's updater runs)
$ qvm-run -p -u root openbsd-8 /etc/qubes-rpc/qubes.InstallUpdatesGUI
qubes-update-run: OpenBSD 8.0, proxy http://127.0.0.1:8082
our repository: off
run: syspatch
Get/Verify syspatch80-001_ppp.tgz
Installing patch 001_ppp
Get/Verify syspatch80-002_nsd.tgz
Installing patch 002_nsd
Get/Verify syspatch80-003_aesgmac.tgz
Installing patch 003_aesgmac
Get/Verify syspatch80-004_video.tgz
Installing patch 004_video
Get/Verify syspatch80-005_dbupdate.tgz
Installing patch 005_dbupdate
Get/Verify syspatch80-006_isakmpd.tgz
Installing patch 006_isakmpd
Get/Verify syspatch80-007_xlibs.tgz
Installing patch 007_xlibs
Get/Verify syspatch80-008_pffq.tgz
Installing patch 008_pffq
Get/Verify syspatch80-009_unveil.tgz
Installing patch 009_unveil
Get/Verify syspatch80-010_xserver.tgz
Installing patch 010_xserver
Get/Verify syspatch80-011_zlib.tgz
Installing patch 011_zlib
Get/Verify syspatch80-012_syszlib.tgz
Installing patch 012_syszlib
Get/Verify syspatch80-013_libressl.tgz
Installing patch 013_libressl
Get/Verify syspatch80-014_kbind.tgz
Installing patch 014_kbind
Get/Verify syspatch80-015_libcasr.tgz
Installing patch 015_libcasr
Get/Verify syspatch80-016_tcpsack.tgz
Installing patch 016_tcpsack
Get/Verify syspatch80-017_tcpsyn.tgz
Installing patch 017_tcpsyn
Get/Verify syspatch80-018_nd6dad.tgz
Installing patch 018_nd6dad
Get/Verify syspatch80-019_wscons.tgz
Installing patch 019_wscons
Get/Verify syspatch80-020_xfontlibs.tgz
Installing patch 020_xfontlibs
Get/Verify syspatch80-021_pty.tgz
Installing patch 021_pty
Get/Verify syspatch80-022_kqueue.tgz
Installing patch 022_kqueue
Get/Verify syspatch80-023_vnode.tgz
Installing patch 023_vnode
Get/Verify syspatch80-024_swpgonly.tgz
Installing patch 024_swpgonly
Get/Verify syspatch80-025_mxcsr.tgz
Installing patch 025_mxcsr
Get/Verify syspatch80-026_wsdelete.tgz
Installing patch 026_wsdelete
Get/Verify syspatch80-027_sppp.tgz
Installing patch 027_sppp
Get/Verify syspatch80-028_tcpqlen.tgz
Installing patch 028_tcpqlen
Get/Verify syspatch80-029_tcpfinwait.tgz
Installing patch 029_tcpfinwait
Get/Verify syspatch80-030_uvmiomin.tgz
Installing patch 030_uvmiomin
Get/Verify syspatch80-031_pfkeyunref.tgz
Installing patch 031_pfkeyunref
Get/Verify syspatch80-032_sysvmin.tgz
Installing patch 032_sysvmin
Get/Verify syspatch80-033_tcpfinkeep.tgz
Installing patch 033_tcpfinkeep
Get/Verify syspatch80-034_pfscrub.tgz
Installing patch 034_pfscrub
Get/Verify syspatch80-035_pfafto.tgz
Installing patch 035_pfafto
Relinking to create unique kernel... failed!
!!! "/usr/libexec/reorder_kernel" must be run manually to install the new kernel
syspatch: patches installed; the /bsd relink (KARL) failed: not fatal here, this qube boots /bsd.xen, not /bsd
run: pkg_add -u -I bzip2-1.0.8p0 gettext-runtime-1.0 libffi-3.8.0 libiconv-1.19 libunistring-0.9.7 lz4-1.10.0 png-1.6.59 python-3.14.7p0 quirks-7.227 sqlite3-3.53.2 updatedb-0p0 xz-5.8.4 zstd-1.5.7p0
quirks-7.228 signed on 2026-12-13T21:42:39Z
run: pkg_delete -a -I
updated
Done.
[rc=0] elapsed 565 s

### base patches after the update
$ qvm-run -p -u root openbsd-8 syspatch -l | tr "\n" " "; echo; echo "installed patches: $(syspatch -l | wc -l)"; . /usr/local/libexec/qubes/qubes-update-env; echo "still missing: $(syspatch -c | tr "\n" " ")"
001_ppp 002_nsd 003_aesgmac 004_video 005_dbupdate 006_isakmpd 007_xlibs 008_pffq 009_unveil 010_xserver 011_zlib 012_syszlib 013_libressl 014_kbind 015_libcasr 016_tcpsack 017_tcpsyn 018_nd6dad 019_wscons 020_xfontlibs 021_pty 022_kqueue 023_vnode 024_swpgonly 025_mxcsr 026_wsdelete 027_sppp 028_tcpqlen 029_tcpfinwait 030_uvmiomin 031_pfkeyunref 032_sysvmin 033_tcpfinkeep 034_pfscrub 035_pfafto 
installed patches:       35
still missing: 
[rc=0]
$ qvm-run -p -u root openbsd-8 ls -l /usr/lib/libz.so.7.2 /usr/lib/libssl.so.60.2 /usr/X11R6/lib/libX11.so.19.0 /usr/X11R6/lib/libXpm.so.10.0 /usr/X11R6/bin/Xorg; sha256 /usr/lib/libz.so.7.2 /usr/X11R6/lib/libXpm.so.10.0 /usr/X11R6/bin/Xorg; ls -l /usr/local/libexec/qubes/qubes-img-rgba /bsd*; cat /var/db/qubes/kernel-errata 2>/dev/null; sysctl -n kern.version | head -1
-rwxr-xr-x  1 root  bin  3050104 Nov 10 12:02 /usr/X11R6/bin/Xorg
-rw-r--r--  1 root  bin  1562896 Nov  4 17:15 /usr/X11R6/lib/libX11.so.19.0
-rw-r--r--  1 root  bin    88000 Nov  4 17:15 /usr/X11R6/lib/libXpm.so.10.0
-r--r--r--  1 root  bin  1748160 Nov 10 14:24 /usr/lib/libssl.so.60.2
-r--r--r--  1 root  bin   303184 Nov 10 13:52 /usr/lib/libz.so.7.2
SHA256 (/usr/lib/libz.so.7.2) = 4ec3a37d702ad9907467659d27bce472c53ec41c6b43d5d129877d3d1e48faed
SHA256 (/usr/X11R6/lib/libXpm.so.10.0) = 5f74302e535b04302b65dcaff1e7cea46818cd46b1ddc0d21bb662d6de302aeb
SHA256 (/usr/X11R6/bin/Xorg) = 26866ef0c6990b0ae8937388272604a1a30bdeee483edf22422fd40cdd021bd8
-rw-r--r--  1 root  wheel  33543402 Dec 13 22:31 /bsd.xen
-rw-r--r--  1 root  wheel  33507445 Dec  2 18:28 /bsd.xen.prev
-rwxr-xr-x  1 root  wheel  33482922 Dec  2 18:28 /bsd.xen.t13
-r-xr-xr-x  1 root  wheel   2138592 Dec 13 22:15 /usr/local/libexec/qubes/qubes-img-rgba
OpenBSD 8.0 (GENERIC.MP) #0: Sat Dec 12 21:16:49 CST 2026
[rc=0]
$ qvm-run -p -u root openbsd-8 tail -n 30 /var/log/qubes/qubes-update/update-agent.log
Installing patch 024_swpgonly
Get/Verify syspatch80-025_mxcsr.tgz
Installing patch 025_mxcsr
Get/Verify syspatch80-026_wsdelete.tgz
Installing patch 026_wsdelete
Get/Verify syspatch80-027_sppp.tgz
Installing patch 027_sppp
Get/Verify syspatch80-028_tcpqlen.tgz
Installing patch 028_tcpqlen
Get/Verify syspatch80-029_tcpfinwait.tgz
Installing patch 029_tcpfinwait
Get/Verify syspatch80-030_uvmiomin.tgz
Installing patch 030_uvmiomin
Get/Verify syspatch80-031_pfkeyunref.tgz
Installing patch 031_pfkeyunref
Get/Verify syspatch80-032_sysvmin.tgz
Installing patch 032_sysvmin
Get/Verify syspatch80-033_tcpfinkeep.tgz
Installing patch 033_tcpfinkeep
Get/Verify syspatch80-034_pfscrub.tgz
Installing patch 034_pfscrub
Get/Verify syspatch80-035_pfafto.tgz
Installing patch 035_pfafto
Relinking to create unique kernel... failed!
!!! "/usr/libexec/reorder_kernel" must be run manually to install the new kernel
2026-12-14 12:46:26 syspatch: patches installed; the /bsd relink (KARL) failed: not fatal here, this qube boots /bsd.xen, not /bsd
2026-12-14 12:46:26 run: pkg_add -u -I bzip2-1.0.8p0 gettext-runtime-1.0 libffi-3.8.0 libiconv-1.19 libunistring-0.9.7 lz4-1.10.0 png-1.6.59 python-3.14.7p0 quirks-7.227 sqlite3-3.53.2 updatedb-0p0 xz-5.8.4 zstd-1.5.7p0
quirks-7.228 signed on 2026-12-13T21:42:39Z
2026-12-14 12:47:47 run: pkg_delete -a -I
2026-12-14 12:48:00 updated
[rc=0]
$ qvm-features openbsd-8 updates-available

[rc=0]
$ qvm-shutdown --wait --timeout 240 openbsd-8
[rc=0]
```

</details>

<details>
<summary>Second run: the libraries change, the three static Qubes binaries keep their hashes</summary>

The script ran this command in the template before and after `qubes.InstallUpdatesGUI`. The whole script is `scripts/second-run-05-full-update.sh` on the proof page.

```text
sha256 /usr/lib/libz.so.7.2 /usr/X11R6/lib/libXpm.so.10.0 /usr/X11R6/lib/libX11.so.19.0 /usr/X11R6/bin/Xorg /usr/local/libexec/qubes/qubes-img-rgba /usr/local/libexec/qubes/qubes-set-monitor-layout /usr/local/libexec/qubes/qgui-xwin
```

```text
--- hashes before ---
SHA256 (/usr/lib/libz.so.7.2) = 2e31a93681362b560f789a605bbc0e64a512ccccdfff0b28f7a8cf881d5b8b67
SHA256 (/usr/X11R6/lib/libXpm.so.10.0) = 3a7904185606cdb32a74240afcc6c6c5234523f83419c25b98c268c183c2d416
SHA256 (/usr/X11R6/lib/libX11.so.19.0) = 97a716400e2bf438d4ac8dff9df905bf3265a02706f4f6d733666434df3092a4
SHA256 (/usr/X11R6/bin/Xorg) = dc8edd6c700bd0a4bf1edd3c68bd6060513654494ad56ff16070e0a45033c0bf
SHA256 (/usr/local/libexec/qubes/qubes-img-rgba) = ec53fe3ef5f470f7d4b3e425238e271e39d6401af3a0a1ca09d9e95e23564446
SHA256 (/usr/local/libexec/qubes/qubes-set-monitor-layout) = ff659b9ca5a3ff6948d3098900ff65d55587c014f37eee074cb4f10cdbe3545d
SHA256 (/usr/local/libexec/qubes/qgui-xwin) = 464e2b037ac9f8c354f932fc2de4eea5fd4cc5ea5af5c981cbc63a9953dca7d1
--- hashes after ---
SHA256 (/usr/lib/libz.so.7.2) = 4ec3a37d702ad9907467659d27bce472c53ec41c6b43d5d129877d3d1e48faed
SHA256 (/usr/X11R6/lib/libXpm.so.10.0) = 5f74302e535b04302b65dcaff1e7cea46818cd46b1ddc0d21bb662d6de302aeb
SHA256 (/usr/X11R6/lib/libX11.so.19.0) = 7c36aea15c3055796ffa5b5876c1e981331b037d9b9fe48f6f74e71b6f32eecf
SHA256 (/usr/X11R6/bin/Xorg) = 26866ef0c6990b0ae8937388272604a1a30bdeee483edf22422fd40cdd021bd8
SHA256 (/usr/local/libexec/qubes/qubes-img-rgba) = ec53fe3ef5f470f7d4b3e425238e271e39d6401af3a0a1ca09d9e95e23564446
SHA256 (/usr/local/libexec/qubes/qubes-set-monitor-layout) = ff659b9ca5a3ff6948d3098900ff65d55587c014f37eee074cb4f10cdbe3545d
SHA256 (/usr/local/libexec/qubes/qgui-xwin) = 464e2b037ac9f8c354f932fc2de4eea5fd4cc5ea5af5c981cbc63a9953dca7d1
```

</details>

<details>
<summary>Second run: right after boot the updater stops, and the update check stays off</summary>

On the nested system, right after the template had started, the script ran `qvm-run -p -u root openbsd-8 /etc/qubes-rpc/qubes.InstallUpdatesGUI` in dom0:

```text
=== RUN qubes.InstallUpdatesGUI ===
qubes-update-run: OpenBSD 8.0, proxy http://127.0.0.1:8082
our repository: off
run: syspatch
syspatch: cannot apply patches while reorder_kernel is running
syspatch failed (rc 1)
update_rc=24 elapsed=3s
```

On bare metal, the boot log of the template (`cat /var/log/qubes/qubes-late.log` in the template), then `qubesdb-read -d openbsd-8 /qubes-service/qubes-update-check` in dom0:

```text
Mon Dec 14 13:48:01 UTC 2026 qubes_update_check: the qubes-update-check service is off for this qube: not started
--- dom0 qubesdb qubes-update-check ---
Failed to read /qubes-service/qubes-update-check
rc=2
```

</details>

<details>
<summary>Analysis host: the libc limit in the image and in OpenBSD's patched libc, and the three static binaries</summary>

OpenBSD's patch changes `e > MAXDNAME` to `e > MAXCDNAME` in `unpack_dname`. The image's libc compares with `0x402` there, and the libc of OpenBSD's signed archive for 015 with `0x100`. The two static binaries that are not stripped carry the same `0x402` compare.

```text
$ sha256sum ./work/bins/img-libc.so.104.0 ./work/sp-ext/syspatch80-015_libcasr/usr/lib/libc.so.104.0
71b42e896a5b8c7edb7513d26e3a1e28db152a4deb772fd2a287f91c622bb39c  ./work/bins/img-libc.so.104.0
ed1f2917998052608623e8ef32cac4dda66a33206e9d002e73ee3018c14c6b65  ./work/sp-ext/syspatch80-015_libcasr/usr/lib/libc.so.104.0

$ file ./work/bins/img-qubes-img-rgba ./work/bins/img-qubes-set-monitor-layout ./work/bins/img-qgui-xwin
./work/bins/img-qubes-img-rgba:           ELF 64-bit LSB pie executable, x86-64, version 1 (OpenBSD), static-pie linked, for OpenBSD, not stripped
./work/bins/img-qubes-set-monitor-layout: ELF 64-bit LSB pie executable, x86-64, version 1 (OpenBSD), static-pie linked, for OpenBSD, not stripped
./work/bins/img-qgui-xwin:                ELF 64-bit LSB pie executable, x86-64, version 1 (OpenBSD), static-pie linked, for OpenBSD, stripped
[rc=0]
=== ERRATUM 015: unpack_dname cmp $0x402 (unpatched MAXDNAME=1025) vs cmp $0x100 (patched MAXCDNAME=255) ===
$ objdump -d --disassemble=unpack_dname ./work/bins/img-libc.so.104.0 | grep -E '0x402|0x401|0x100'
   a5269:	41 b9 01 04 00 00    	mov    $0x401,%r9d
   a5397:	49 81 f8 02 04 00 00 	cmp    $0x402,%r8
[rc=0]
$ objdump -d --disassemble=unpack_dname ./work/sp-ext/syspatch80-015_libcasr/usr/lib/libc.so.104.0 | grep -E '0x402|0x401|0x100'
   a5269:	41 b9 01 04 00 00    	mov    $0x401,%r9d
   a5397:	49 81 f8 00 01 00 00 	cmp    $0x100,%r8
[rc=0]
$ objdump -d --disassemble=unpack_dname ./work/bins/img-qubes-img-rgba | grep -E '0x402|0x401|0x100'
  1a7579:	41 b9 01 04 00 00    	mov    $0x401,%r9d
  1a76a7:	49 81 f8 02 04 00 00 	cmp    $0x402,%r8
[rc=0]
$ objdump -d --disassemble=unpack_dname ./work/bins/img-qubes-set-monitor-layout | grep -E '0x402|0x401|0x100'
  145de9:	41 b9 01 04 00 00    	mov    $0x401,%r9d
  145f17:	49 81 f8 02 04 00 00 	cmp    $0x402,%r8
[rc=0]
```

</details>

Models used: finding and first test run by Claude Fable 5.2, verification by Gemini 4 Neon, review by GPT 6.3 Astra, Gemini 4 Neon, Claude Opus 5.5 and Claude Fable 5.2, text by Claude Opus 5.5.
Written with AI assistance.

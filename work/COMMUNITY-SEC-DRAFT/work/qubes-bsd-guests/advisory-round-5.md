Title: OpenBSD template lacks seven security errata and its update check is off by default [sec:mid]

A malicious net qube, or anyone who can forge DNS answers on the network path, can answer the DNS queries of an OpenBSD qube. Programs in that qube parse those answers with the template's libc, which lacks OpenBSD erratum 015, the fix for "a buffer overflow in the libc stub DNS resolver". With a crafted answer the attacker can attempt to exploit that overflow in a program that looks up a name. I didn't establish whether a malicious answer could give the attacker control of that program in the OpenBSD qube, and I didn't write an exploit. I verified that the shipped resolver lacks the fix in drop 1 and in drop 2. On Qubes OS 4.3.2, `syspatch -l` lists no patch in either template as shipped. The libc in both images has the old bound that erratum 015 lowers. I read it from the image files, not in a running qube.

The template installs the fix with `syspatch`, which is how the [tester guide](https://github.com/Nio692001/qubes-bsd-guests/blob/7824c4da4eaa4ec72137f46003bce1b0fcde88e0/docs/TESTER-GUIDE.md?plain=1#L63-L66) says errata arrive. But dom0 isn't told that the update is waiting, because the template's update check is off unless dom0 turns it on. dom0 doesn't turn it on with its default settings. The README row ["8.0, errata up to 035"](https://github.com/Nio692001/qubes-bsd-guests/blob/7824c4da4eaa4ec72137f46003bce1b0fcde88e0/README.md?plain=1#L23) also suggests that the base system is patched. And an update doesn't reach everything: two statically linked Qubes programs keep the old resolver code.

Affected: qubes with a net qube that are based on the template as shipped, `qubes-template-openbsd-8` 8.0.1-1 from drop 1 or 8.0.2-1 from drop 2. Drop 2 ships the same libc, libz and libXpm as drop 1, byte for byte, and `/var/syspatch` is empty in both images. A running qube keeps the old files until it restarts after the template update. The drops are for testers, and the README says ["Not for daily use or production networks yet"](https://github.com/Nio692001/qubes-bsd-guests/blob/7824c4da4eaa4ec72137f46003bce1b0fcde88e0/README.md?plain=1#L3).

Both images lack nine userland errata, and OpenBSD's errata page labels seven of them "SECURITY FIX". Besides the resolver, they cover nsd, zlib, the X libraries, the X server and the X font libraries, and one adds the `dbupdate` tool with a newer CA certificate file. In drop 1 only the Xen kernel matches the README row: it is built with all 26 kernel errata.

The template starts its update check only when the qubesdb key `qubes-update-check` is 1 ([rc script](https://github.com/Nio692001/qubes-bsd-guests/blob/7824c4da4eaa4ec72137f46003bce1b0fcde88e0/openbsd/agent/qubes-vm-agent/files/etc/rc.d/qubes_update_check#L12-L14), [starter](https://github.com/Nio692001/qubes-bsd-guests/blob/7824c4da4eaa4ec72137f46003bce1b0fcde88e0/openbsd/agent/qubes-vm-agent/files/usr/local/libexec/qubes/qubes-late-start#L23)). The comment of the rc script says that dom0 turns it on by default ([line 4](https://github.com/Nio692001/qubes-bsd-guests/blob/7824c4da4eaa4ec72137f46003bce1b0fcde88e0/openbsd/agent/qubes-vm-agent/files/etc/rc.d/qubes_update_check#L4)). But dom0 sets that service only to turn it off, for new qubes when `check_updates_vm` is false ([qubesvm.py lines 1306-1309](https://github.com/QubesOS/qubes-core-admin/blob/fb2b66d8a11b8d11ded97decce978ce9b18c6f28/qubes/vm/qubesvm.py#L1306-L1309)). The Linux agent turns the check on unless dom0 turns it off, for app qubes, templates and net qubes ([lines 9-12](https://github.com/QubesOS/qubes-core-agent-linux/blob/573c5c057134b6966c2d507e671d7f55dfbd5e1b/vm-systemd/qubes-sysinit.sh#L9-L12) and [66-82](https://github.com/QubesOS/qubes-core-agent-linux/blob/573c5c057134b6966c2d507e671d7f55dfbd5e1b/vm-systemd/qubes-sysinit.sh#L66-L82)). In drop 2 the boot log of the template said "the qubes-update-check service is off for this qube: not started", and dom0 showed no `updates-available` feature for it. Drop 1 has the same check, and a bare-metal run of drop 1 logged the same line.

Going by the dom0 code, the update widget then shows no notice for the template ([updates.py lines 259-270](https://github.com/QubesOS/qubes-desktop-linux-manager/blob/364dc8a94d3d22c4073ce9b1b4dc08d3e1d7e9f2/qui/tray/updates.py#L259-L270)). The Qubes Update tool doesn't preselect it either ([intro_page.py lines 129-163](https://github.com/QubesOS/qubes-desktop-linux-manager/blob/364dc8a94d3d22c4073ce9b1b4dc08d3e1d7e9f2/qui/updater/intro_page.py#L129-L163)). Among qubes that haven't been checked recently, it counts only Linux qubes ([utils.py lines 93-97](https://github.com/QubesOS/qubes-core-admin-linux/blob/2532b67d2b53c8fd70f602c180edbab4c949d0a2/vmupdate/utils.py#L93-L97)). The OpenBSD agent reports its system as OpenBSD ([line 16](https://github.com/Nio692001/qubes-bsd-guests/blob/7824c4da4eaa4ec72137f46003bce1b0fcde88e0/openbsd/agent/qubes-vm-agent/files/etc/qubes/post-install.d/10-qubes-agent-features.sh#L16)).

The template's own updater, `qubes.InstallUpdatesGUI`, installs the missing patches. I ran it on drop 1:

| In the template | Drop 1 as shipped | Drop 1 after the updater | Drop 2 as shipped |
|---|---|---|---|
| Patches that `syspatch -l` lists | 0 | 35 | 0 |
| Patches that `syspatch -c` offers | 35 | 0 | 17, all nine userland errata among them |

The updater left three statically linked Qubes programs unchanged: `qubes-img-rgba`, `qubes-set-monitor-layout` and `qgui-xwin`. In both drops, the two that aren't stripped have the old bound in their copy of the resolver code. Drop 2 rebuilt `qubes-set-monitor-layout`, but the new copy still has the old bound. OpenBSD's patch for 015 says to rebuild statically linked programs after libc. I don't claim an attack through these programs.

A new drop could ship the base with the patches applied and recorded in `/var/syspatch`, and build the static programs against the patched libraries. The agent could start the update check unless dom0 turns the service off, as the Linux agent does. Until then, the README could give the kernel and userland patch levels separately, and the tester guide could ask testers to update the template once after installing it. `syspatch` updates X too: 007, 010 and 020 are X errata. So lines [67-68](https://github.com/Nio692001/qubes-bsd-guests/blob/7824c4da4eaa4ec72137f46003bce1b0fcde88e0/docs/TESTER-GUIDE.md?plain=1#L67-L68) and [85](https://github.com/Nio692001/qubes-bsd-guests/blob/7824c4da4eaa4ec72137f46003bce1b0fcde88e0/docs/TESTER-GUIDE.md?plain=1#L85) of the tester guide are wrong where they say X is only updated with a new template package. I didn't build or test any of these changes.

I've already published the test logs, scripts and file comparisons in my tracker. The missing fixes are OpenBSD's published errata, and the page holds no exploit:

https://github.com/faycalbaklouti/qubes-os-security-lab/blob/TRACKER_SHA/proofs/Nio692001__qubes-bsd-guests__openbsd-base-errata/README.md

<details>
<summary>Nested Qubes OS 4.3.2, drop 2 as shipped: syspatch -l, the update check, syspatch -c, and dom0 afterwards</summary>

In the template, as root through `qvm-run -p -u root openbsd-8 'sh -s'`, the script ran `syspatch -l`, `ls -la /var/syspatch`, `qubesdb-read /qubes-service/qubes-update-check`, `pgrep -lf qubes-update-check-loop`, `grep -i update_check /var/log/qubes/qubes-late.log` and, from a root login shell, `syspatch -c`. In dom0 it then ran `qvm-features openbsd-8 updates-available`. The whole script is `scripts/drop2-template-checks.sh` on the proof page.

```text
$ qubes-prefs check_updates_vm
True
[rc=0]
$ qvm-features openbsd-8
default-menu-items    xterm.desktop
menu-items            xterm.desktop
netvm-menu-items      
gui                   1
qrexec                1
template-name         openbsd-8
template-epoch        0
template-version      8.0.2
template-release      1
template-reponame     @commandline
template-buildtime    2026-12-15 00:02:07
template-installtime  2026-12-15 06:09:18
template-license      ISC+BSD-2-Clause+GPL-2.0-only+GPL-2.0-or-later+LGPL-2.1-or-later
template-url          https://github.com/Nio692001/qubes-bsd-guests
template-summary      OpenBSD 8.0 template for Qubes OS (tester drop 2)
template-description  OpenBSD 8.0 template for Qubes OS 4.3, for testers: Qubes agents, GUI agent and X built in,|HVM mode with no Linux kernel. Kernel 8.0.35.11, agent 0.1.6.20, GUI agent 0.1.0.11.|Not part of Qubes OS or OpenBSD.
[rc=0]
[... lines 36-50 of the log: test settings for the template and its start ...]
### inside the template, as root
$ qvm-run -p -u root openbsd-8 'sh -s' < guest-L2.sh
late.done after 5s: Tue Dec 15 06:11:40 UTC 2026 done: qubes_update_check qubes_audio qubes_gui
OpenBSD openbsd-8 8.0 GENERIC.MP#0 amd64
qubes-vm-agent-0.1.6.20
qubes-vm-gui-agent-0.1.0.12
qubes-vm-kernel-xen-8.0.35.11
== qubesdb vm type: TemplateVM
== syspatch -l (installed OpenBSD patches)
syspatch_l_rc=0
total 8
drwxr-xr-x   2 root  wheel  512 Oct  7 04:39 .
drwxr-xr-x  24 root  wheel  512 Oct  7 05:50 ..
== update check: qubesdb key and process
Failed to read /qubes-service/qubes-update-check
qdb_rc=2
pgrep_rc=1
Tue Dec 15 06:11:37 UTC 2026 qubes_update_check: the qubes-update-check service is off for this qube: not started
[... lines 69-102 of the log: checks that belong to other findings ...]
== syspatch -c (patches available and not installed), login shell so /etc/profile sets the updates proxy
001_ppp
002_nsd
003_aesgmac
005_dbupdate
006_isakmpd
007_xlibs
010_xserver
011_zlib
013_libressl
015_libcasr
020_xfontlibs
030_uvmiomin
031_pfkeyunref
032_sysvmin
033_tcpfinkeep
034_pfscrub
035_pfafto
syspatch_c_rc=0
GUEST-L2-END
[rc=0]

### dom0 view after the template ran: no update notice expected
$ qvm-features openbsd-8 updates-available
[rc=1]
```

</details>

<details>
<summary>Nested Qubes OS 4.3.2, drop 1: syspatch -l, syspatch -c and the hashes before and after the updater (the table above)</summary>

The script ran `syspatch -l`, `syspatch -c` and this `sha256` command in the template through `qvm-run`, before and after `qubes.InstallUpdatesGUI`. The whole script is `scripts/second-run-05-full-update.sh` on the proof page.

```text
sha256 /usr/lib/libz.so.7.2 /usr/X11R6/lib/libXpm.so.10.0 /usr/X11R6/lib/libX11.so.19.0 /usr/X11R6/bin/Xorg /usr/local/libexec/qubes/qubes-img-rgba /usr/local/libexec/qubes/qubes-set-monitor-layout /usr/local/libexec/qubes/qgui-xwin
```

```text
=== WAIT FOR UPDATES PROXY AND REORDER_KERNEL ===
proxy_ready=http://127.0.0.1:8082 reorder_running=no
syspatch_l_before=       0
var_syspatch_before=       0
--- syspatch -c before ---
001_ppp
002_nsd
003_aesgmac
004_video
005_dbupdate
006_isakmpd
007_xlibs
008_pffq
009_unveil
010_xserver
011_zlib
012_syszlib
013_libressl
014_kbind
015_libcasr
016_tcpsack
017_tcpsyn
018_nd6dad
019_wscons
020_xfontlibs
021_pty
022_kqueue
023_vnode
024_swpgonly
025_mxcsr
026_wsdelete
027_sppp
028_tcpqlen
029_tcpfinwait
030_uvmiomin
031_pfkeyunref
032_sysvmin
033_tcpfinkeep
034_pfscrub
035_pfafto
syspatch_c_before_rc=0
--- hashes before ---
SHA256 (/usr/lib/libz.so.7.2) = 2e31a93681362b560f789a605bbc0e64a512ccccdfff0b28f7a8cf881d5b8b67
SHA256 (/usr/X11R6/lib/libXpm.so.10.0) = 3a7904185606cdb32a74240afcc6c6c5234523f83419c25b98c268c183c2d416
SHA256 (/usr/X11R6/lib/libX11.so.19.0) = 97a716400e2bf438d4ac8dff9df905bf3265a02706f4f6d733666434df3092a4
SHA256 (/usr/X11R6/bin/Xorg) = dc8edd6c700bd0a4bf1edd3c68bd6060513654494ad56ff16070e0a45033c0bf
SHA256 (/usr/local/libexec/qubes/qubes-img-rgba) = ec53fe3ef5f470f7d4b3e425238e271e39d6401af3a0a1ca09d9e95e23564446
SHA256 (/usr/local/libexec/qubes/qubes-set-monitor-layout) = ff659b9ca5a3ff6948d3098900ff65d55587c014f37eee074cb4f10cdbe3545d
SHA256 (/usr/local/libexec/qubes/qgui-xwin) = 464e2b037ac9f8c354f932fc2de4eea5fd4cc5ea5af5c981cbc63a9953dca7d1
[... lines 75-159 of the log: the manual check and the output of the updater ...]
update_rc=0 elapsed=113s
=== AFTER SYSPATCH ===
syspatch_l_after=      35
001_ppp
002_nsd
003_aesgmac
004_video
005_dbupdate
006_isakmpd
007_xlibs
008_pffq
009_unveil
010_xserver
011_zlib
012_syszlib
013_libressl
014_kbind
015_libcasr
016_tcpsack
017_tcpsyn
018_nd6dad
019_wscons
020_xfontlibs
021_pty
022_kqueue
023_vnode
024_swpgonly
025_mxcsr
026_wsdelete
027_sppp
028_tcpqlen
029_tcpfinwait
030_uvmiomin
031_pfkeyunref
032_sysvmin
033_tcpfinkeep
034_pfscrub
035_pfafto
--- syspatch -c after ---
syspatch_c_after_rc=0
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
<summary>Analysis host, drop 2: hashes of the shipped files, and the resolver bound in them and in OpenBSD's patched libc</summary>

OpenBSD's patch changes `e > MAXDNAME` to `e > MAXCDNAME` in `unpack_dname`. The shipped libc and the two static programs that aren't stripped compare with `0x402` there, and the libc of OpenBSD's relink archive for 015 with `0x100`. The drop 1 hashes of the same files are in the other folds: libc in the drop 1 file comparison below, libz, libXpm and `qubes-img-rgba` under "hashes before" above.

```text
### base libraries and static helpers: sha256 (drop 1 image values from the earlier review: libc 71b42e89..., libz 2e31a936..., libXpm 3a790418..., qubes-img-rgba ec53fe3e..., qubes-set-monitor-layout ff659b9c...)
$ sha256sum usr/lib/libc.so.104.0 usr/lib/libz.so.7.2 usr/X11R6/lib/libXpm.so.10.0 usr/local/libexec/qubes/qubes-img-rgba usr/local/libexec/qubes/qubes-set-monitor-layout bsd.xen
71b42e896a5b8c7edb7513d26e3a1e28db152a4deb772fd2a287f91c622bb39c  usr/lib/libc.so.104.0
2e31a93681362b560f789a605bbc0e64a512ccccdfff0b28f7a8cf881d5b8b67  usr/lib/libz.so.7.2
3a7904185606cdb32a74240afcc6c6c5234523f83419c25b98c268c183c2d416  usr/X11R6/lib/libXpm.so.10.0
ec53fe3ef5f470f7d4b3e425238e271e39d6401af3a0a1ca09d9e95e23564446  usr/local/libexec/qubes/qubes-img-rgba
644381f7b2b4433e01f432c7425da5d56adc934e1f43c52157f708e5ef7fd50c  usr/local/libexec/qubes/qubes-set-monitor-layout
4b9954b4f99430db7aa21add590176f9c6abfe872fc8a9702709051268048633  bsd.xen
[rc=0]
$ file usr/local/libexec/qubes/qubes-img-rgba usr/local/libexec/qubes/qubes-set-monitor-layout
usr/local/libexec/qubes/qubes-img-rgba:           ELF 64-bit LSB pie executable, x86-64, version 1 (OpenBSD), static-pie linked, for OpenBSD, not stripped
usr/local/libexec/qubes/qubes-set-monitor-layout: ELF 64-bit LSB pie executable, x86-64, version 1 (OpenBSD), static-pie linked, for OpenBSD, not stripped
[rc=0]

### resolver bound in unpack_dname (erratum 015 changes it): shipped files vs OpenBSD's signed syspatch 015
$ objdump -d --disassemble=unpack_dname usr/lib/libc.so.104.0 | grep cmp
   a5391:	cmp    $0xffffffffffffffff,%r8
   a5397:	cmp    $0x402,%r8
[end]
$ objdump -d --disassemble=unpack_dname usr/local/libexec/qubes/qubes-img-rgba | grep cmp
  1a76a1:	cmp    $0xffffffffffffffff,%r8
  1a76a7:	cmp    $0x402,%r8
[end]
$ objdump -d --disassemble=unpack_dname usr/local/libexec/qubes/qubes-set-monitor-layout | grep cmp
  145f31:	cmp    $0xffffffffffffffff,%r8
  145f37:	cmp    $0x402,%r8
[end]
$ sha256sum ./work/syspatch/p015/usr/share/relink/usr/lib/libc.so.104.0.a
caec1f9e279632d6a1a630fd8331448181ee45144bce7c9767ecbb3883d1873a  ./work/syspatch/p015/usr/share/relink/usr/lib/libc.so.104.0.a
[rc=0]
$ objdump -d --disassemble=unpack_dname (syspatch 015 relink archive) | grep cmp
     4d1:	cmp    $0xffffffffffffffff,%r8
     4d7:	cmp    $0x100,%r8
[end]
```

</details>

<details>
<summary>Analysis host, drop 1: the libc limit in the image and in OpenBSD's patched libc, and the three static programs</summary>

```text
$ sha256sum ./work/bins/img-libc.so.104.0 ./work/sp-ext/syspatch80-015_libcasr/usr/lib/libc.so.104.0
71b42e896a5b8c7edb7513d26e3a1e28db152a4deb772fd2a287f91c622bb39c  ./work/bins/img-libc.so.104.0
ed1f2917998052608623e8ef32cac4dda66a33206e9d002e73ee3018c14c6b65  ./work/sp-ext/syspatch80-015_libcasr/usr/lib/libc.so.104.0
[rc=0]
[... lines 18-39 of the log: hashes of other files ...]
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

<details>
<summary>Bare metal, drop 1: the update check stays off, and dom0 has no service key for it</summary>

The boot log of the template (`cat /var/log/qubes/qubes-late.log` in the template), then `qubesdb-read -d openbsd-8 /qubes-service/qubes-update-check` in dom0:

```text
Mon Dec 14 13:48:01 UTC 2026 qubes_update_check: the qubes-update-check service is off for this qube: not started
[... lines 116-178 of the log ...]
--- dom0 qubesdb qubes-update-check ---
Failed to read /qubes-service/qubes-update-check
rc=2
```

</details>

Models used: drop 1 finding and first test run by Claude Fable 5.2, drop 1 verification by Gemini 4 Neon, drop 2 finding by Gemini 4 Neon, drop 2 verification by Claude Opus 5.5, review by GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon, Claude Opus 5.5 and Claude Fable 5.2, text by Claude Opus 5.5.
Written with AI assistance.

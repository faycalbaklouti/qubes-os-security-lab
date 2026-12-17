The OpenBSD template ships a libc without OpenBSD erratum 015, the fix for "a buffer overflow in the libc stub DNS resolver". A malicious net qube can forge DNS answers. So can an attacker on the network path. Either can attempt to exploit that overflow when a program in an OpenBSD qube looks up a name. I didn't establish whether a malicious answer could give the attacker control of that program, and I didn't write an exploit. I tested the templates of drop 1 and drop 2 as shipped on Qubes OS 4.3.2, and `syspatch -l` listed no patch in either. The libc in both images has the old bound that erratum 015 lowers. I read the bound from the image files, not in a running qube.

The [tester guide](https://github.com/Nio692001/qubes-bsd-guests/blob/7824c4da4eaa4ec72137f46003bce1b0fcde88e0/docs/TESTER-GUIDE.md?plain=1#L63-L66) says errata arrive through `syspatch` in the template, and on drop 1 the template's updater installed them all. But the template's update check stays off unless dom0 turns it on, and by default dom0 doesn't. So the template doesn't tell dom0 that updates are waiting. On drop 1, the update also left two statically linked Qubes programs with the old resolver code.

Affected: networked qubes based on the template as shipped, `qubes-template-openbsd-8` 8.0.1-1 from drop 1 or 8.0.2-1 from drop 2. The two drops are the releases `openbsd-drop1` of 14 December 2026 and `openbsd-drop2` of 15 December 2026. Drop 2 ships the same libc, libz and libXpm as drop 1, byte for byte, and `/var/syspatch` is empty in both images. The drops are for testers, and the README says ["Not for daily use or production networks yet"](https://github.com/Nio692001/qubes-bsd-guests/blob/7824c4da4eaa4ec72137f46003bce1b0fcde88e0/README.md?plain=1#L3). I'd rate the severity as moderate.

[SECURITY.md](https://github.com/Nio692001/qubes-bsd-guests/blob/7824c4da4eaa4ec72137f46003bce1b0fcde88e0/SECURITY.md?plain=1#L3-L5) asks reporters to use GitHub's "Report a vulnerability" button and not to open a public issue. Private vulnerability reporting is off for this repository, so its Security tab has no such button. SECURITY.md names no other private contact. I decided to report this in public anyway, since OpenBSD's errata already describe the vulnerabilities themselves.

Both images lack nine userland errata, and OpenBSD's errata page labels seven of them "SECURITY FIX". Six fix the resolver, nsd, zlib, the X libraries, the X server and the X font libraries. The seventh, 005, adds the `dbupdate` tool and an updated CA certificate file. The README lists OpenBSD as ["8.0, errata up to 035"](https://github.com/Nio692001/qubes-bsd-guests/blob/7824c4da4eaa4ec72137f46003bce1b0fcde88e0/README.md?plain=1#L23). That holds for the drop 1 Xen kernel, which has all 26 kernel errata, but not for the base system of either drop. I didn't check the drop 2 Xen kernel for those errata.

The template starts its update check only when the `qubes-update-check` service is on. The agent checks for a value of 1 in qubesdb ([rc script](https://github.com/Nio692001/qubes-bsd-guests/blob/7824c4da4eaa4ec72137f46003bce1b0fcde88e0/openbsd/agent/qubes-vm-agent/files/etc/rc.d/qubes_update_check#L12-L14), [starter](https://github.com/Nio692001/qubes-bsd-guests/blob/7824c4da4eaa4ec72137f46003bce1b0fcde88e0/openbsd/agent/qubes-vm-agent/files/usr/local/libexec/qubes/qubes-late-start#L23)). A comment in the rc script says that dom0 turns the service on by default ([line 4](https://github.com/Nio692001/qubes-bsd-guests/blob/7824c4da4eaa4ec72137f46003bce1b0fcde88e0/openbsd/agent/qubes-vm-agent/files/etc/rc.d/qubes_update_check#L4)). But dom0 sets that service only to turn it off, for new qubes when `check_updates_vm` is false ([qubesvm.py lines 1306-1309](https://github.com/QubesOS/qubes-core-admin/blob/fb2b66d8a11b8d11ded97decce978ce9b18c6f28/qubes/vm/qubesvm.py#L1306-L1309)). The Linux agent turns the check on unless dom0 turns it off, for app qubes, templates and net qubes ([lines 9-12](https://github.com/QubesOS/qubes-core-agent-linux/blob/573c5c057134b6966c2d507e671d7f55dfbd5e1b/vm-systemd/qubes-sysinit.sh#L9-L12), [30-39](https://github.com/QubesOS/qubes-core-agent-linux/blob/573c5c057134b6966c2d507e671d7f55dfbd5e1b/vm-systemd/qubes-sysinit.sh#L30-L39) and [66-82](https://github.com/QubesOS/qubes-core-agent-linux/blob/573c5c057134b6966c2d507e671d7f55dfbd5e1b/vm-systemd/qubes-sysinit.sh#L66-L82)). In drop 2 the boot log of the template said "the qubes-update-check service is off for this qube: not started", and dom0 showed no `updates-available` feature for the template. Drop 1 logged the same line on bare metal. On drop 1, running the check by hand set `updates-available` to 1.

From the dom0 code, I'd expect no notice in the update widget and no preselection in the Qubes Update tool. I didn't check that on screen. The proof page linked below lists the lines of code.

On drop 1, the template's own updater, `qubes.InstallUpdatesGUI`, installed the missing patches. On drop 2 I checked for installed and available patches but didn't run the updater:

| In the template | Drop 1 as shipped | Drop 1 after the updater | Drop 2 as shipped |
|---|---|---|---|
| Patches that `syspatch -l` lists | 0 | 35 | 0 |
| Patches that `syspatch -c` offers | 35 | 0 | 17: the nine userland errata and eight kernel errata |

On drop 1, the updater left three statically linked Qubes programs unchanged. Two of them, `qubes-img-rgba` and `qubes-set-monitor-layout`, aren't stripped, and in both drops their copy of the resolver code has the old bound. In drop 1 the third, `qgui-xwin`, is stripped, so I couldn't check it by symbol name. The drop 2 copy of `qubes-set-monitor-layout` differs from drop 1 but still has the old bound. OpenBSD's patch for 015 says to rebuild statically linked programs after libc. I don't claim an attack through these programs.

The agent should start the update check unless dom0 turns the service off, as the Linux agent does in app qubes, templates and net qubes. Drop 2 already reads a missing `qubes-user-doas` service as on ([qubes-user-calls-setup lines 51-55](https://github.com/Nio692001/qubes-bsd-guests/blob/7824c4da4eaa4ec72137f46003bce1b0fcde88e0/openbsd/agent/qubes-vm-agent/files/usr/local/libexec/qubes/qubes-user-calls-setup#L51-L55)). The static programs should be built against the patched libraries. A new drop could also ship the base with the patches applied and recorded in `/var/syspatch`. I didn't build or test any of these changes.

Until then, the README could give the kernel and userland patch levels separately, and the tester guide could ask testers to update the template once after installing it. The tester guide says only a new template package updates X ([lines 67-68](https://github.com/Nio692001/qubes-bsd-guests/blob/7824c4da4eaa4ec72137f46003bce1b0fcde88e0/docs/TESTER-GUIDE.md?plain=1#L67-L68), [85](https://github.com/Nio692001/qubes-bsd-guests/blob/7824c4da4eaa4ec72137f46003bce1b0fcde88e0/docs/TESTER-GUIDE.md?plain=1#L85)), but on drop 1 `syspatch` installed the three X errata 007, 010 and 020.

The test logs, scripts and file comparisons are on this page, which holds no exploit:

https://github.com/faycalbaklouti/qubes-os-security-lab/blob/3aedc61d844cff164b077d468ce34458675c3e24/proofs/Nio692001__qubes-bsd-guests__openbsd-base-errata/README.md

<details>
<summary>Nested Qubes OS 4.3.2, drop 2 as shipped: syspatch -l, the update check, syspatch -c, and dom0 afterwards</summary>

The first installation timed out during startup, so I reinstalled the template with `qvm-template install --skip-start`. That reinstall is `logs/drop2-reinstall.log` on the proof page. In the template, as root through `qvm-run -p -u root openbsd-8 'sh -s'`, the script below ran `syspatch -l`, `ls -la /var/syspatch`, `qubesdb-read /qubes-service/qubes-update-check`, `pgrep -lf qubes-update-check-loop`, `grep -i update_check /var/log/qubes/qubes-late.log` and, from a root login shell, `syspatch -c`. In dom0 it then ran `qvm-features openbsd-8 updates-available`. The whole script is `scripts/drop2-template-checks.sh` on the proof page.

```text
### environment
$ hostname
dom0
[rc=0]
$ cat /proc/sys/kernel/random/boot_id
<boot-id removed>
[rc=0]
$ date -u
Tue Dec 15 06:09:19 AM UTC 2026
[rc=0]
$ xl info free_memory
2658
[rc=0]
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
template-description  OpenBSD 8.0 template for Qubes OS 4.3, for testers: Qubes agents, GUI agent and X built in,|HVM mode with no Linux kernel. Kernel <version>, agent 0.1.6.20, GUI agent 0.1.0.11.|Not part of Qubes OS or OpenBSD.
[rc=0]

### qrexec feature after install
qrexec feature present: 1

### test settings for X and the startup timeout
$ qvm-prefs openbsd-8 memory 1024
[rc=0]
$ qvm-prefs openbsd-8 maxmem 1024
[rc=0]
$ qvm-prefs openbsd-8 qrexec_timeout 3600
[rc=0]
$ qvm-start openbsd-8
[rc=0]
openbsd-8 start took 136 s

### inside the template, as root
$ qvm-run -p -u root openbsd-8 'sh -s' < guest-checks.sh
late.done after 5s: Tue Dec 15 06:11:40 UTC 2026 done: qubes_update_check qubes_audio qubes_gui
OpenBSD openbsd-8 8.0 GENERIC.MP#0 amd64
qubes-vm-agent-0.1.6.20
qubes-vm-gui-agent-0.1.0.12
qubes-vm-kernel-xen-<version>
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
GUEST-CHECKS-END
[rc=0]

### dom0 view after the template ran: no update notice expected
$ qvm-features openbsd-8 updates-available
[rc=1]
$ qvm-shutdown --wait openbsd-8
[rc=0]
CHECKS-DONE
```

</details>

<details>
<summary>Nested Qubes OS 4.3.2, drop 1: install, syspatch -l, syspatch -c, the manual check and the updater (the table above)</summary>

The script installed the template and ran `syspatch -l`, `syspatch -c` and this `sha256` command in it through `qvm-run`, before and after `qubes.InstallUpdatesGUI`. Before the updater it read `qvm-features openbsd-8 updates-available` in dom0, ran `/usr/local/libexec/qubes/upgrades-status-notify started-by-init` in the template and read the feature again. Then dom0 started the updater with `qvm-run -p -u root openbsd-8 /etc/qubes-rpc/qubes.InstallUpdatesGUI`. The whole script is `scripts/second-run-05-full-update.sh` on the proof page.

```text
sha256 /usr/lib/libz.so.7.2 /usr/X11R6/lib/libXpm.so.10.0 /usr/X11R6/lib/libX11.so.19.0 /usr/X11R6/bin/Xorg /usr/local/libexec/qubes/qubes-img-rgba /usr/local/libexec/qubes/qubes-set-monitor-layout /usr/local/libexec/qubes/qgui-xwin
```

```text
=== ENV ===
Mon Dec 14 01:56:25 PM UTC 2026
dom0
<redacted>
6.18.66-2.qubes.fc41.x86_64
qubes-core-dom0-4.3.53-1.fc41.noarch
qubes-core-admin-client-4.3.36-1.fc41.noarch
xen-hypervisor-4.19.6-7.fc41.x86_64
5feb8e4c491346dbd261d2f4c8e7fa98def5fc6612b9ffdd3ed6732725e490e2  /tmp/openbsd-check/qubes-template-openbsd-8-8.0.1-1.noarch.rpm
af9eabcc2ec85b33bda5edf840c1b20d7054038446dbe72bae5ae7f366abee6f  /tmp/openbsd-check/RPM-GPG-KEY-qubes-bsd-guests
Installing template 'openbsd-8'...
openbsd-8: Importing data
Traceback (most recent call last):
  File "/usr/bin/qvm-appmenus", line 33, in <module>
    sys.exit(load_entry_point('qubesdesktop==4.3.1', 'console_scripts', 'qvm-appmenus')())
             ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~^^
  File "/usr/lib/python3.13/site-packages/qubesappmenus/__init__.py", line 841, in main
    whitelist = retrieve_list(args.set_default_whitelist)
  File "/usr/lib/python3.13/site-packages/qubesappmenus/__init__.py", line 791, in retrieve_list
    with open(path, 'r', encoding='utf-8') as file:
         ~~~~^^^^^^^^^^^^^^^^^^^^^^^^^^^^^
PermissionError: [Errno 13] Permission denied: '/var/tmp/tmp78ly72e5/var/lib/qubes/vm-templates/openbsd-8/vm-whitelisted-appmenus.list'
openbsd-8: Failed to set default application list: Command '['runuser', '-u', 'user', '--', 'env', 'DISPLAY=:0', 'qvm-appmenus', '--set-default-whitelist=/var/tmp/tmp78ly72e5/var/lib/qubes/vm-templates/openbsd-8/vm-whitelisted-appmenus.list', 'openbsd-8']' returned non-zero exit status 1.
install_rc=0
start_rc=0 elapsed=122s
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
dom0_updates_available_before=UNSET
notify_rc=0
dom0_updates_available_after_manual_notify=1
=== RUN qubes.InstallUpdatesGUI ===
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
--- unpack_dname check in patched libc ---
no objdump in guest
dom0_updates_available_after=
DOM0_UPDATE_FULL_OK
=== CLEANUP ===
CLEAN_DOM0_QVM_LS
DOM0_UPDATE_FULL_FINISHED
```

</details>

<details>
<summary>Analysis host, drop 2: hashes of the shipped files, and the resolver bound in them and in OpenBSD's patched libc</summary>

OpenBSD's patch changes `e > MAXDNAME` to `e > MAXCDNAME` in `unpack_dname`. The shipped libc and the two static programs that aren't stripped compare with `0x402` there, and the libc of OpenBSD's relink archive for 015 with `0x100`. The drop 1 hashes of these files are in two other folds. The drop 1 file comparison below has libc. The drop 1 update fold above has libz, libXpm, `qubes-img-rgba` and `qubes-set-monitor-layout` under "hashes before". The script is `scripts/drop2-static-checks.sh` on the proof page. The lines with `objdump` are labels that it printed. The commands it ran also pass `--no-show-raw-insn` and filter with `grep -E`, and the last label names the relink archive in words.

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
<summary>Analysis host, drop 1: the resolver bound in the image libc and in OpenBSD's patched libc, and the three static programs</summary>

Lines 14-17 and 40-61 of `logs/second-run-02-file-comparison.log` on the proof page:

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
<summary>Bare metal, drop 1: install, first boot, the update check that stays off, and no service key in dom0</summary>

The script installed the template, started it, printed its boot log (`cat /var/log/qubes/qubes-late.log` in the template) and then ran `qubesdb-read -d openbsd-8 /qubes-service/qubes-update-check` in dom0. The whole script is `scripts/second-run-04-bare-metal.sh` on the proof page. The libc hash here was taken in the running template. It differs from the hash of the image file, probably because OpenBSD relinks libc at every boot ([`reorder_libs`](https://github.com/openbsd/src/blob/455d0c2370c879afd49be313c0f68bf0323c718e/etc/rc#L177-L274)).

```text
=== ENV ===
Mon Dec 14 01:45:28 PM UTC 2026
dom0
<redacted>
6.18.66-2.qubes.fc41.x86_64
qubes-core-dom0-4.3.53-1.fc41.noarch
qubes-core-admin-client-4.3.36-1.fc41.noarch
xen-hypervisor-4.19.6-7.fc41.x86_64
nr_cpus                : 6
total_memory           : 32658
free_memory            : 18786
xen_version            : 4.19.6
[... line 13 of the log: a memory setting of the host that no claim here depends on ...]
check_updates_vm=True
default_qrexec_timeout=60
5feb8e4c491346dbd261d2f4c8e7fa98def5fc6612b9ffdd3ed6732725e490e2  /tmp/openbsd-check/qubes-template-openbsd-8-8.0.1-1.noarch.rpm
af9eabcc2ec85b33bda5edf840c1b20d7054038446dbe72bae5ae7f366abee6f  /tmp/openbsd-check/RPM-GPG-KEY-qubes-bsd-guests
=== TEST 1: LOCAL RPM INSTALL WITH STOCK TIMEOUT (60s) ON BARE METAL ===
Installing template 'openbsd-8'...
openbsd-8: Importing data
openbsd-8: qubes.PostInstall service failed
install_rc=0 elapsed=128s
package qubes-template-openbsd-8 is not installed
GPG_RPMDB_UNCHANGED
--- features right after install ---
default-menu-items                          xterm.desktop
menu-items                                  xterm.desktop
netvm-menu-items                            
gui                                         1
qrexec                                      1
supported-service.qubes-firewall            1
supported-service.qubes-update-check        1
supported-service.qubes-network             1
supported-service.gui-agent-clipboard-wipe  1
supported-rpc.qubes.Filecopy                1
supported-rpc.qubes.SelectDirectory         1
supported-rpc.qubes.VMExec                  1
supported-rpc.qubes.PostInstall             1
supported-rpc.qubes.SetDateTime             1
supported-rpc.qubes.InstallUpdatesGUI       1
supported-rpc.qubes.USBDetach               1
supported-rpc.qubes.ShowInTerminal          1
supported-rpc.qubes.SetMonitorLayout        1
supported-rpc.qubes.WaitForNetworkUplink    1
supported-rpc.qubes.VMRootExec              1
supported-rpc.qubes.GetAppmenus             1
supported-rpc.qubes.GetImageRGBA            1
supported-rpc.qubes.ResizeDisk              1
supported-rpc.qubes.VMRootShell             1
supported-rpc.qubes.WaitForRunningSystem    1
supported-rpc.qubes.USBAttach               1
supported-rpc.qubes.WaitForSession          1
supported-rpc.qubes.VMExecGUI               1
supported-rpc.qubes.VMShell                 1
supported-rpc.qubes.SelectFile              1
supported-rpc.qubes.StartApp                1
supported-feature.late-gui-daemon           1
os-distribution                             openbsd
os-version                                  8.0
qubes-agent-version                         4.3
qubes-firewall                              1
vmexec                                      
template-name                               openbsd-8
template-epoch                              0
template-version                            8.0.1
template-release                            1
template-reponame                           @commandline
template-buildtime                          2026-12-14 01:07:09
template-installtime                        2026-12-14 13:47:37
template-license                            ISC+BSD-2-Clause+GPL-2.0-only+GPL-2.0-or-later+LGPL-2.1-or-later
template-url                                https://github.com/Nio692001/qubes-bsd-guests
template-summary                            OpenBSD 8.0 template for Qubes OS (tester drop 1)
template-description                        OpenBSD 8.0 template for Qubes OS 4.3, for testers: Qubes agents, GUI agent and X built in,|HVM mode with no Linux kernel. Kernel <version>, agent 0.1.6.14, GUI agent 0.1.0.7.|Not part of Qubes OS or OpenBSD.
Dec 14 13:45:56 dom0 qubesd[339444]: INFO: vm.openbsd-8: Creating directory: /var/lib/qubes/vm-templates/openbsd-8
Dec 14 13:45:57 dom0 qubesd[339444]: INFO: Updating appmenus for 'openbsd-8' in 'dom0'
Dec 14 13:46:43 dom0 qubesd[339444]: INFO: Updating appmenus for 'openbsd-8' in 'dom0'
Dec 14 13:46:43 dom0 qubesd[339444]: INFO: vm.openbsd-8: Starting qube openbsd-8
Dec 14 13:46:44 dom0 qubes.UpdateAppMenusFor+openbsd-8-dom0[362082]: Removing appmenu '/home/user/.local/share/qubes-appmenus/openbsd-8/apps/org.qubes-os.vm._openbsd_d8.qubes-start.desktop'
Dec 14 13:46:45 dom0 qubesd[339444]: INFO: vm.openbsd-8: Setting Qubes DB info for the qube
Dec 14 13:46:45 dom0 qubesd[339444]: INFO: vm.openbsd-8: Starting Qubes DB
Dec 14 13:46:45 dom0 qubesd[339444]: INFO: vm.openbsd-8: Activating qube
Dec 14 13:47:19 dom0 qubesd[339444]: WARNING: protocol error for call b'admin.vm.device.webcam.Attached'+b'' (b'dom0' → b'openbsd-8') with payload of 0 bytes
QREXEC_KEPT_ON_BARE_METAL_60S
=== TEST 2: TEMPLATE BOOT ===
template_boot_elapsed=25s
uname: OpenBSD openbsd-8 8.0 GENERIC.MP#0 amd64
syspatch_l_count:        0
var_syspatch_count:        0
SHA256 (/usr/lib/libc.so.104.0) = 99496a8959020c044c84cfda92334d9d31113ee5711912c9c9011673f5ea06fb
SHA256 (/usr/lib/libz.so.7.2) = 2e31a93681362b560f789a605bbc0e64a512ccccdfff0b28f7a8cf881d5b8b67
SHA256 (/usr/X11R6/lib/libXpm.so.10.0) = 3a7904185606cdb32a74240afcc6c6c5234523f83419c25b98c268c183c2d416
SHA256 (/usr/X11R6/bin/Xorg) = dc8edd6c700bd0a4bf1edd3c68bd6060513654494ad56ff16070e0a45033c0bf
SHA256 (/usr/local/libexec/qubes/qubes-img-rgba) = ec53fe3ef5f470f7d4b3e425238e271e39d6401af3a0a1ca09d9e95e23564446
SHA256 (/usr/local/libexec/qubes/qubes-set-monitor-layout) = ff659b9ca5a3ff6948d3098900ff65d55587c014f37eee074cb4f10cdbe3545d
-rw-r--r--  1 root  wheel  33543402 Dec 13 22:31 /bsd.xen
-rw-r--r--  1 root  wheel  33507445 Dec  2 18:28 /bsd.xen.prev
-rwxr-xr-x  1 root  wheel  33482922 Dec  2 18:28 /bsd.xen.t13
-rwxr-xr-x  1 root  wheel    231792 Dec  2 18:29 /usr/local/libexec/qubes/qrexec-fork-server
myname: openbsd-8
qubes_late_log:
qubes-user-calls: off (vm type TemplateVM (only AppVM/DispVM))
Mon Dec 14 07:47:18 CST 2026 not the clock VM: stopping ntpd
ntpd(ok)
Mon Dec 14 07:47:18 CST 2026 not the clock VM: ntpd disabled
qubes-sync-time: qubes.GetDate failed
Mon Dec 14 07:47:18 CST 2026 qubes-sync-time failed
Mon Dec 14 07:47:18 CST 2026 qubes_update_check: the qubes-update-check service is off for this qube: not started
Mon Dec 14 07:47:18 CST 2026 start qubes_audio (qubesdb after 1 s)
qubes_audio(ok)
Mon Dec 14 07:47:18 CST 2026 start qubes_gui (qubesdb after 1 s)
qubes_gui(ok)
qubes-user-calls: off (vm type TemplateVM (only AppVM/DispVM))
qubes-sync-time: qubes.GetDate failed
Mon Dec 14 13:48:01 UTC 2026 qubes-sync-time failed
Mon Dec 14 13:48:01 UTC 2026 qubes_update_check: the qubes-update-check service is off for this qube: not started
Mon Dec 14 13:48:01 UTC 2026 start qubes_audio (qubesdb after 1 s)
qubes_audio(ok)
Mon Dec 14 13:48:02 UTC 2026 start qubes_gui (qubesdb after 1 s)
qubes_gui(ok)
update_check_proc:
rc=1
xnb_net_proc:
rc=1
readvertise_log:
2026-12-13 16:32:27 qrexec agent or qubesdb not up after 60 s: not advertised
2026-12-14 13:47:23 features committed (qubes.PostInstall after 2 s)
openinvm_exists:
ls: /etc/qubes-rpc/qubes.OpenInVM: No such file or directory
ls: /etc/qubes-rpc/qubes.OpenURL: No such file or directory
--- dom0 features after first complete template boot ---
default-menu-items                          xterm.desktop
menu-items                                  xterm.desktop
netvm-menu-items                            
gui                                         1
qrexec                                      1
supported-service.qubes-firewall            1
supported-service.qubes-update-check        1
supported-service.qubes-network             1
supported-service.gui-agent-clipboard-wipe  1
supported-rpc.qubes.Filecopy                1
supported-rpc.qubes.SelectDirectory         1
supported-rpc.qubes.VMExec                  1
supported-rpc.qubes.PostInstall             1
supported-rpc.qubes.SetDateTime             1
supported-rpc.qubes.InstallUpdatesGUI       1
supported-rpc.qubes.USBDetach               1
supported-rpc.qubes.ShowInTerminal          1
supported-rpc.qubes.SetMonitorLayout        1
supported-rpc.qubes.WaitForNetworkUplink    1
supported-rpc.qubes.VMRootExec              1
supported-rpc.qubes.GetAppmenus             1
supported-rpc.qubes.GetImageRGBA            1
supported-rpc.qubes.ResizeDisk              1
supported-rpc.qubes.VMRootShell             1
supported-rpc.qubes.WaitForRunningSystem    1
supported-rpc.qubes.USBAttach               1
supported-rpc.qubes.WaitForSession          1
supported-rpc.qubes.VMExecGUI               1
supported-rpc.qubes.VMShell                 1
supported-rpc.qubes.SelectFile              1
supported-rpc.qubes.StartApp                1
supported-feature.late-gui-daemon           1
os-distribution                             openbsd
os-version                                  8.0
qubes-agent-version                         4.3
qubes-firewall                              1
vmexec                                      
template-name                               openbsd-8
template-epoch                              0
template-version                            8.0.1
template-release                            1
template-reponame                           @commandline
template-buildtime                          2026-12-14 01:07:09
template-installtime                        2026-12-14 13:47:37
template-license                            ISC+BSD-2-Clause+GPL-2.0-only+GPL-2.0-or-later+LGPL-2.1-or-later
template-url                                https://github.com/Nio692001/qubes-bsd-guests
template-summary                            OpenBSD 8.0 template for Qubes OS (tester drop 1)
template-description                        OpenBSD 8.0 template for Qubes OS 4.3, for testers: Qubes agents, GUI agent and X built in,|HVM mode with no Linux kernel. Kernel <version>, agent 0.1.6.14, GUI agent 0.1.0.7.|Not part of Qubes OS or OpenBSD.
--- dom0 qubesdb qubes-update-check ---
Failed to read /qubes-service/qubes-update-check
rc=2
[... lines 182-186 of the log: a check that belongs to another finding ...]
```

</details>

Models used: drop 1 finding and first test run by Claude Fable 5.2, drop 1 verification by Gemini 4 Neon, drop 2 finding by Gemini 4 Neon, drop 2 verification by Claude Opus 5.5, review by GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon, Claude Opus 5.5 and Claude Fable 5.2, text by Claude Opus 5.5.
Written with AI assistance.

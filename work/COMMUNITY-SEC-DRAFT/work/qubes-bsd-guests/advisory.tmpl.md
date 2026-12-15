Title: OpenBSD template ships an unpatched DNS resolver, and its update check is off [sec:mid]

The OpenBSD template ships a libc without OpenBSD erratum 015, the fix for "a buffer overflow in the libc stub DNS resolver". A malicious net qube can forge DNS answers. So can an attacker on the network path. Either can attempt to exploit that overflow when a program in an OpenBSD qube looks up a name. I didn't establish whether a malicious answer could give the attacker control of that program, and I didn't write an exploit. I tested the templates of drop 1 and drop 2 as shipped on Qubes OS 4.3.2, and `syspatch -l` listed no patch in either. The libc in both images has the old bound that erratum 015 lowers. I read the bound from the image files, not in a running qube.

The [tester guide](https://github.com/Nio692001/qubes-bsd-guests/blob/7824c4da4eaa4ec72137f46003bce1b0fcde88e0/docs/TESTER-GUIDE.md?plain=1#L63-L66) says errata arrive through `syspatch` in the template, and on drop 1 the template's updater installed them all. But the template's update check stays off unless dom0 turns it on, and by default dom0 doesn't. So the template doesn't tell dom0 that updates are waiting. On drop 1, the update also left two statically linked Qubes programs with the old resolver code.

Affected: networked qubes based on the template as shipped, `qubes-template-openbsd-8` 8.0.1-1 from drop 1 or 8.0.2-1 from drop 2. Drop 2 ships the same libc, libz and libXpm as drop 1, byte for byte, and `/var/syspatch` is empty in both images. The drops are for testers, and the README says ["Not for daily use or production networks yet"](https://github.com/Nio692001/qubes-bsd-guests/blob/7824c4da4eaa4ec72137f46003bce1b0fcde88e0/README.md?plain=1#L3).

Both images lack nine userland errata, and OpenBSD's errata page labels seven of them "SECURITY FIX". Six fix the resolver, nsd, zlib, the X libraries, the X server and the X font libraries. The seventh, 005, adds the `dbupdate` tool and an updated CA certificate file. The README row ["8.0, errata up to 035"](https://github.com/Nio692001/qubes-bsd-guests/blob/7824c4da4eaa4ec72137f46003bce1b0fcde88e0/README.md?plain=1#L23) holds for the drop 1 Xen kernel, which has all 26 kernel errata, but not for the base system of either drop.

The template starts its update check only when the `qubes-update-check` service is on. The agent checks for a value of 1 in qubesdb ([rc script](https://github.com/Nio692001/qubes-bsd-guests/blob/7824c4da4eaa4ec72137f46003bce1b0fcde88e0/openbsd/agent/qubes-vm-agent/files/etc/rc.d/qubes_update_check#L12-L14), [starter](https://github.com/Nio692001/qubes-bsd-guests/blob/7824c4da4eaa4ec72137f46003bce1b0fcde88e0/openbsd/agent/qubes-vm-agent/files/usr/local/libexec/qubes/qubes-late-start#L23)). A comment in the rc script says that dom0 turns the service on by default ([line 4](https://github.com/Nio692001/qubes-bsd-guests/blob/7824c4da4eaa4ec72137f46003bce1b0fcde88e0/openbsd/agent/qubes-vm-agent/files/etc/rc.d/qubes_update_check#L4)). But dom0 sets that service only to turn it off, for new qubes when `check_updates_vm` is false ([qubesvm.py lines 1306-1309](https://github.com/QubesOS/qubes-core-admin/blob/fb2b66d8a11b8d11ded97decce978ce9b18c6f28/qubes/vm/qubesvm.py#L1306-L1309)). The Linux agent turns the check on unless dom0 turns it off, for app qubes, templates and net qubes ([lines 9-12](https://github.com/QubesOS/qubes-core-agent-linux/blob/573c5c057134b6966c2d507e671d7f55dfbd5e1b/vm-systemd/qubes-sysinit.sh#L9-L12) and [66-82](https://github.com/QubesOS/qubes-core-agent-linux/blob/573c5c057134b6966c2d507e671d7f55dfbd5e1b/vm-systemd/qubes-sysinit.sh#L66-L82)). In drop 2 the boot log of the template said "the qubes-update-check service is off for this qube: not started", and dom0 showed no `updates-available` feature for the template. Drop 1 logged the same line on bare metal. On drop 1, running the check by hand set `updates-available` to 1.

From the dom0 code, I'd expect no notice in the update widget and no preselection in the Qubes Update tool. I didn't check that on screen. The proof page linked below lists the lines of code.

On drop 1, the template's own updater, `qubes.InstallUpdatesGUI`, installed the missing patches. On drop 2 I only listed the patches that `syspatch -c` offers:

| In the template | Drop 1 as shipped | Drop 1 after the updater | Drop 2 as shipped |
|---|---|---|---|
| Patches that `syspatch -l` lists | 0 | 35 | 0 |
| Patches that `syspatch -c` offers | 35 | 0 | 17: the nine userland errata and eight kernel errata |

On drop 1, the updater left three statically linked Qubes programs unchanged. Two of them, `qubes-img-rgba` and `qubes-set-monitor-layout`, aren't stripped, and in both drops their copy of the resolver code has the old bound. In drop 1 the third, `qgui-xwin`, is stripped, so I couldn't check it by symbol name. The drop 2 copy of `qubes-set-monitor-layout` differs from drop 1 but still has the old bound. OpenBSD's patch for 015 says to rebuild statically linked programs after libc. I don't claim an attack through these programs.

The agent should start the update check unless dom0 turns the service off, as the Linux agent does. Drop 2 already reads a missing `qubes-user-doas` service as on ([qubes-user-calls-setup lines 51-55](https://github.com/Nio692001/qubes-bsd-guests/blob/7824c4da4eaa4ec72137f46003bce1b0fcde88e0/openbsd/agent/qubes-vm-agent/files/usr/local/libexec/qubes/qubes-user-calls-setup#L51-L55)). The static programs should be built against the patched libraries. A new drop could also ship the base with the patches applied and recorded in `/var/syspatch`. I didn't build or test any of these changes.

Until then, the README could give the kernel and userland patch levels separately, and the tester guide could ask testers to update the template once after installing it. The tester guide says only a new template package updates X ([lines 67-68](https://github.com/Nio692001/qubes-bsd-guests/blob/7824c4da4eaa4ec72137f46003bce1b0fcde88e0/docs/TESTER-GUIDE.md?plain=1#L67-L68), [85](https://github.com/Nio692001/qubes-bsd-guests/blob/7824c4da4eaa4ec72137f46003bce1b0fcde88e0/docs/TESTER-GUIDE.md?plain=1#L85)), but on drop 1 `syspatch` installed the three X errata 007, 010 and 020.

I've already published the test logs, scripts and file comparisons in a public repository. The missing fixes are OpenBSD's published errata, and the page holds no exploit:

https://github.com/faycalbaklouti/qubes-os-security-lab/blob/TRACKER_SHA/proofs/Nio692001__qubes-bsd-guests__openbsd-base-errata/README.md

<details>
<summary>Nested Qubes OS 4.3.2, drop 2 as shipped: syspatch -l, the update check, syspatch -c, and dom0 afterwards</summary>

The first installation timed out during startup, so I reinstalled the template with `qvm-template install --skip-start`. That reinstall is `logs/drop2-reinstall.log` on the proof page. In the template, as root through `qvm-run -p -u root openbsd-8 'sh -s'`, the script below ran `syspatch -l`, `ls -la /var/syspatch`, `qubesdb-read /qubes-service/qubes-update-check`, `pgrep -lf qubes-update-check-loop`, `grep -i update_check /var/log/qubes/qubes-late.log` and, from a root login shell, `syspatch -c`. In dom0 it then ran `qvm-features openbsd-8 updates-available`. The whole script is `scripts/drop2-template-checks.sh` on the proof page.

```text
{{lines:logs/drop2-template-checks.log:2-68}}
[... lines 69-102 of the log: checks that belong to other findings ...]
{{lines:logs/drop2-template-checks.log:103-130}}
```

</details>

<details>
<summary>Nested Qubes OS 4.3.2, drop 1: install, syspatch -l, syspatch -c, the manual check and the updater (the table above)</summary>

The script installed the template and ran `syspatch -l`, `syspatch -c` and this `sha256` command in it through `qvm-run`, before and after `qubes.InstallUpdatesGUI`. Before the updater it read `qvm-features openbsd-8 updates-available` in dom0, ran `/usr/local/libexec/qubes/upgrades-status-notify started-by-init` in the template and read the feature again. Then dom0 started the updater with `qvm-run -p -u root openbsd-8 /etc/qubes-rpc/qubes.InstallUpdatesGUI`. The whole script is `scripts/second-run-05-full-update.sh` on the proof page.

```text
sha256 /usr/lib/libz.so.7.2 /usr/X11R6/lib/libXpm.so.10.0 /usr/X11R6/lib/libX11.so.19.0 /usr/X11R6/bin/Xorg /usr/local/libexec/qubes/qubes-img-rgba /usr/local/libexec/qubes/qubes-set-monitor-layout /usr/local/libexec/qubes/qgui-xwin
```

```text
{{file:logs/second-run-05-full-update.log:}}
```

</details>

<details>
<summary>Analysis host, drop 2: hashes of the shipped files, and the resolver bound in them and in OpenBSD's patched libc</summary>

OpenBSD's patch changes `e > MAXDNAME` to `e > MAXCDNAME` in `unpack_dname`. The shipped libc and the two static programs that aren't stripped compare with `0x402` there, and the libc of OpenBSD's relink archive for 015 with `0x100`. The drop 1 hashes of these files are in two other folds. The drop 1 file comparison below has libc. The drop 1 update fold above has libz, libXpm, `qubes-img-rgba` and `qubes-set-monitor-layout` under "hashes before". The script is `scripts/drop2-static-checks.sh` on the proof page. The lines with `objdump` are labels that it printed. The commands it ran also pass `--no-show-raw-insn` and filter with `grep -E`, and the last label names the relink archive in words.

```text
{{lines:logs/drop2-static-checks.log:194-227}}
```

</details>

<details>
<summary>Analysis host, drop 1: the resolver bound in the image libc and in OpenBSD's patched libc, and the three static programs</summary>

Lines 14-17 and 40-61 of `logs/second-run-02-file-comparison.log` on the proof page:

```text
{{lines:logs/second-run-02-file-comparison.log:14-17}}
[... lines 18-39 of the log: hashes of other files ...]
{{lines:logs/second-run-02-file-comparison.log:40-61}}
```

</details>

<details>
<summary>Bare metal, drop 1: install, first boot, the update check that stays off, and no service key in dom0</summary>

The script installed the template, started it, printed its boot log (`cat /var/log/qubes/qubes-late.log` in the template) and then ran `qubesdb-read -d openbsd-8 /qubes-service/qubes-update-check` in dom0. The whole script is `scripts/second-run-04-bare-metal.sh` on the proof page. The libc hash here was taken in the running template. It differs from the hash of the image file, probably because OpenBSD relinks libc at every boot ([`reorder_libs`](https://github.com/openbsd/src/blob/455d0c2370c879afd49be313c0f68bf0323c718e/etc/rc#L177-L274)).

```text
{{lines:logs/second-run-04-bare-metal.log:1-12}}
[... line 13 of the log: a memory setting of the host that no claim here depends on ...]
{{lines:logs/second-run-04-bare-metal.log:14-181}}
[... lines 182-186 of the log: a check that belongs to another finding ...]
```

</details>

Models used: drop 1 finding and first test run by Claude Fable 5.2, drop 1 verification by Gemini 4 Neon, drop 2 finding by Gemini 4 Neon, drop 2 verification by Claude Opus 5.5, review by GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon, Claude Opus 5.5 and Claude Fable 5.2, text by Claude Opus 5.5.
Written with AI assistance.

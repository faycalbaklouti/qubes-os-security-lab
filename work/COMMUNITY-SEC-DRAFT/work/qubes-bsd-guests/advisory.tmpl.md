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
{{lines:logs/first-run-16-update.log:2-182}}
```

</details>

<details>
<summary>Second run: the libraries change, the three static Qubes binaries keep their hashes</summary>

The script ran this command in the template before and after `qubes.InstallUpdatesGUI`. The whole script is `scripts/second-run-05-full-update.sh` on the proof page.

```text
sha256 /usr/lib/libz.so.7.2 /usr/X11R6/lib/libXpm.so.10.0 /usr/X11R6/lib/libX11.so.19.0 /usr/X11R6/bin/Xorg /usr/local/libexec/qubes/qubes-img-rgba /usr/local/libexec/qubes/qubes-set-monitor-layout /usr/local/libexec/qubes/qgui-xwin
```

```text
{{lines:logs/second-run-05-full-update.log:67-74}}
{{lines:logs/second-run-05-full-update.log:200-207}}
```

</details>

<details>
<summary>Second run: right after boot the updater stops, and the update check stays off</summary>

On the nested system, right after the template had started, the script ran `qvm-run -p -u root openbsd-8 /etc/qubes-rpc/qubes.InstallUpdatesGUI` in dom0:

```text
{{lines:logs/second-run-03-update-right-after-boot.log:51-57}}
```

On bare metal, the boot log of the template (`cat /var/log/qubes/qubes-late.log` in the template), then `qubesdb-read -d openbsd-8 /qubes-service/qubes-update-check` in dom0:

```text
{{lines:logs/second-run-04-bare-metal.log:115-115}}
{{lines:logs/second-run-04-bare-metal.log:179-181}}
```

</details>

<details>
<summary>Analysis host: the libc limit in the image and in OpenBSD's patched libc, and the three static binaries</summary>

OpenBSD's patch changes `e > MAXDNAME` to `e > MAXCDNAME` in `unpack_dname`. The image's libc compares with `0x402` there, and the libc of OpenBSD's signed archive for 015 with `0x100`. The two static binaries that are not stripped carry the same `0x402` compare.

```text
{{lines:logs/second-run-02-file-comparison.log:14-16}}

{{lines:logs/second-run-02-file-comparison.log:40-61}}
```

</details>

Models used: finding and first test run by Claude Fable 5.2, verification by Gemini 4 Neon, review by GPT 6.3 Astra, Gemini 4 Neon, Claude Opus 5.5 and Claude Fable 5.2, text by Claude Opus 5.5.
Written with AI assistance.

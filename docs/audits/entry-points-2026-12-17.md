# Audit notes: entry points into the trusted parts of Qubes OS, 17 December 2026

Six audits listed where qubes, including compromised system qubes, pass data to trusted Qubes OS code: qrexec services, the GUI, audio and input code, Xen, qubesd, the Admin API and the update path into dom0. Of 377 entry points, 231 had a recorded review and 132 others were reviewed this time. The remaining 14 can't be reached from a qube, have no code behind them, or belong to another area.

The one security finding was rated low: a GUI domain set up with limited rights can still assign dom0's PCI devices to the qubes it displays. On Qubes OS 4.4 development builds, every qube can see when other qubes shut down. Upstream made that change on purpose and only lifecycle metadata leaks, so it is recorded as a bug.

## Results

| Finding | Verdict | Tag | Where it went |
|---|---|---|---|
| [A GUI domain with limited rights can assign dom0's PCI devices to the qubes it displays, and to itself](#a-limited-gui-domain-can-assign-dom0s-pci-devices) | confirmed live on two bare-metal Qubes OS 4.3.2 systems | `sec:low` | [advisory 92][adv92]; [QubesOS/qubes-issues#11423][i11423] |
| [On Qubes OS 4.4, any qube can see when other qubes shut down](#on-44-every-qube-sees-other-qubes-shut-down) | confirmed live on a 4.4 development build; intended upstream, and only lifecycle metadata leaks; 4.3 is not affected | `bug:low` | this page, with a [proof page][p-f02] |
| [A standalone qube can stop the new windows of all other qubes from appearing after a clipboard shortcut](#a-qube-can-hold-the-shared-gui-lock) | confirmed: shown live on bare metal, with the qube's side simulated | `bug:low` | this page |
| [The panel's overflow and group menus show a qube's window title as markup](#panel-menus-show-window-titles-as-markup) | confirmed: overflow menu shown live on bare metal, group menu by source; fixed upstream after the 4.18 branch that dom0 uses | `bug:low` | this page |
| [On 4.4, each audio start or stop command from a qube becomes qubesd work](#on-44-audio-commands-from-a-qube-become-qubesd-work) | confirmed by source reading, with one correction | `bug:low` | this page |
| [On 4.3, an HVM with PCI devices makes Xen flush the caches of every CPU on each MTRR write](#on-43-mtrr-writes-flush-every-cpus-caches) | confirmed live on Intel bare metal; 4.4 fixes it only on Intel, by source reading | `bug:low` | this page |
| [Any qube can make dom0 store app menu icons without limit](#any-qube-can-make-dom0-store-icons-without-limit) | confirmed live on bare metal | `bug:low` | this page |
| [With a networked audio qube, its net qube can break microphone attach and detach](#a-net-qube-can-break-microphone-attach-and-detach) | source review only | `bug:low` | this page |
| [The Admin API on `main` accepts a plus sign in feature names](#feature-names-with-a-plus-sign-on-main) | confirmed with a unit check | `bug:low` | this page |
| [A refused USB assignment stays in dom0's memory](#a-refused-usb-assignment-stays-in-memory) | confirmed with a unit test on the shipped code | `bug:low` | this page |
| [The 4.3 `kernel-612` lacks the fix for a rare xenbus hotplug deadlock](#kernel-612-lacks-the-xenbus-hotplug-deadlock-fix) | confirmed by source reading | `bug:low` | this page |
| [Qubes Video Companion keeps an unsupported webcam port name](#duplicates-of-earlier-reports) | duplicate | `bug:low`, as filed | nothing new: [QubesOS/qubes-issues#11380][i11380] and [QubesOS/qubes-video-companion#48][qvc48] |
| [A backup restored in paranoid mode can leave a restore-only tag on a restored qube](#duplicates-of-earlier-reports) | duplicate | `sec:low`, as filed | nothing new: [QubesOS/qubes-issues#11358][i11358] |
| [`xenstored` on 4.4 crashes when a dom0 client sets a permission for `DOMID_ANY`](#duplicates-of-earlier-reports) | duplicate | `bug:low` | nothing new: an RFC on xen-devel, [advisory 60][adv60] |
| [The `xen-netback` teardown race also reaches the 6.12 kernel of 4.3](#claims-that-didnt-hold-up) | refuted for Qubes net qubes, which route traffic; holds only for bridged back ends | none for Qubes | the bridged result went to the Xen security team as an addendum to the earlier report ([proof][netback612]) |
| [A limited GUI domain can read a disposable template's private volume](#claims-that-didnt-hold-up) | intended behaviour, as the maintainers answered for the same mechanism | none | nothing |
| [Xen's task-switch emulation can stall a CPU in a retry loop](#claims-that-didnt-hold-up) | downgraded to a code note: no stall on Intel bare metal | `bug:low` | this page |

Bugs without security impact stay on this page. Since 14 December 2026 this audit sends only security fixes upstream, and the Qubes maintainers [asked][devel] that bugs found by reading code give way to problems that users report.

## What was audited

| Area | Entry points | Reviewed earlier | Reviewed now | Not reviewed |
|---|---:|---:|---:|---|
| qrexec services from a qube into dom0 and the system qubes | 51 | 34 | 8 | 9: one service no qube may call, the Admin API (its own row below), 2 policy rules with no service behind them, and 5 targets that have no qrexec service |
| GUI, audio and input code in dom0, the GUI domain and the audio qube | 62 | 49 | 13 | none |
| Xen: hypercalls, emulation inside Xen, and the dom0 programs that read XenStore | 73 | 34 | 36 | 3: vPCI and the PCI back end can't be reached, and one row of three hypercalls that aren't built (`kexec_op`, `tmem_op`, `argo_op`) |
| qubesd and dom0 tools acting on qube data: feature requests, app menus and icons, QubesDB keys, `qvm-template` and backup restore | 45 | 36 | 9 | none |
| Admin API calls that other qubes may make | 109 | 52 | 55 | 2: dom0's suspend hooks, which no qube reaches |
| The update path into dom0, and the 4.3 kernels | 37 | 26 | 11 | none |
| All | 377 | 231 | 132 | 14 |

Earlier reviews counted only with a recorded line-by-line review, test or trace. Changed code was reviewed again, including 49 Admin API handlers on `main`. The 55 Admin API handlers include 5 that an earlier review covered only in part. Verification found seven entry points outside these counts, including two opt-in GUI domain services and the panel's Window Menu plugin. All are clean by source reading, except the Window Menu plugin, which has the markup bug of the panel menus.

Commits are given for `main` first, then for the 4.3 branch, as read on 17 December 2026:

| Area | Code read | Installed where tested |
|---|---|---|
| qrexec | the default policy and the policy that Salt and Global Config write; the handlers in qubes-core-admin (`fb2b66d8`, `d092db8b`), qubes-core-qrexec, qubes-core-agent-linux, qubes-gui-daemon, qubes-notification-proxy, qubes-video-companion, the Whonix add-on and `sdwdate-gui` | the services and policy installed in a bare-metal 4.3.2 dom0, read only |
| GUI, audio and input | qubes-gui-daemon (`4d8c251`, `0542143`), qubes-gui-common, qubes-gui-agent-linux, the input and notification proxies; xfwm4 4.18.0 with the Qubes patches, xfce4-panel 4.18.6, libwnck 43.3 and xfdesktop 4.18.1 | `qubes-gui-daemon` 4.3.20-1, `xfce4-panel` 4.18.6-2, `xfwm4` 4.18.0-4 |
| Xen | Xen 4.22.0 with qubes-vmm-xen `main` (`9b0525d`) and the Qubes Xen branch `dev-qubes` (`119f9b8f47`); Xen 4.19.6 with qubes-vmm-xen `release4.3` (`60777e8`); upstream `staging` at `bc0508cfb9` | `xen-hypervisor` 4.19.6-7 and 4.19.6-9 on bare metal, 4.22.0-1.18 on a 4.4.1 development build |
| qubesd and dom0 tools | qubes-core-admin, qubes-core-admin-client (`5045a7bb`, `57a4b6c6`), qubes-desktop-linux-common (`992d022c`, `3667bff4`), qubes-linux-utils and qubes-core-admin-linux | `qubes-core-dom0` 4.3.53-1, `qubes-desktop-linux-common` 4.3.1-1, `python3-qubesimgconverter` 4.3.19-1 |
| Admin API | qubes-core-admin, the qrexec policy files (`af105736`, `205db68a`), qubes-mgmt-salt-dom0-virtual-machines (`e0836d54`, `823040c3`), qubes-mgmt-salt and qubes-app-linux-usb-proxy | `qubes-core-dom0` 4.3.53, `qubes-core-qrexec-dom0` 4.3.15, `qubes-mgmt-salt-dom0-virtual-machines` 4.3.19, `qubes-usb-proxy-dom0` 4.3.6 |
| Updates and kernels | qubes-core-admin-linux (`3cddca7`, `261db2e`), qubes-core-agent-linux, qubes-core-admin-client, qubes-qubes-release, qubes-repo-templates and qubes-dist-upgrade; qubes-linux-kernel `main` (7.3.9-1), `stable-6.18` (6.18.68-1) and `stable-6.12` (6.12.122-1), with Linux v6.12.122 compared to v6.18.68 | the signed `kernel-612` packages 6.12.118-1, 6.12.120-2 and 6.12.122-1 |

## How

The lists came from default policies, Salt states, services installed in a 4.3.2 dom0 and code on both branches. Reviewers checked earlier records and read each undocumented entry point line by line. A verification pass then reran the live tests where it could and searched the tracker and GitHub for duplicates.

| Method | Used for |
|---|---|
| Live runs on bare-metal Qubes OS 4.3.2 with the stock dom0 packages and throwaway qubes, KSM off | the GUI lock, the panel menus, the app menu icons, the limited GUI domain, the MTRR flush, the netback race on 6.12, and the 4.3 side of `@releaseDomain` |
| A Qubes OS 4.4.1 development build in a virtual machine, KSM off in its dom0 | `@releaseDomain` and the `DOMID_ANY` crash on 4.4 |
| Harnesses around the real code: `xenstored` built with AddressSanitizer and stub Xen libraries, shipped Python modules with stubs for their framework, unit tests that import the shipped dom0 modules, and disassembly of signed kernel packages | the `DOMID_ANY` crash, the webcam port name, the feature names, the USB assignment and the 6.12 kernel |
| Source reading on `main` and the 4.3 branch | every area |

## Security finding

### A limited GUI domain can assign dom0's PCI devices

An attacker who controls a GUI domain set up with limited rights can assign dom0's PCI devices to the qubes it displays, and to itself, and change their settings. Limited means that the pillar leaves out `admin-global-permissions`, the setup a maintainer described on [QubesOS/qubes-issues#11323][c11323]. The same works when the pillar sets the key to `ro`, though whether `ro` should limit local rights is an open question. Both setups are opt-in, and the shipped `rwx` gives the GUI domain full control by design. In every mode, the Salt macro for `sys-gui` and its variants grants `admin-local-rwx` for the domain itself and every qube it displays. Device changes use that file.

On stock Qubes OS 4.3.2 on bare metal, dom0 accepted and saved a PCI device assignment to a displayed qube. That happened without the key on two systems, and with `ro` on one of them. Calls outside the domain's scope were refused. The qube never started, so no device was passed through. [Advisory 92][adv92] has the check, a tested workaround with its cost and the open design question. The [proof page][p-l1] has the full runs.

## Bugs without security impact

Most of these affect only availability, which the threat model excludes.

### GUI, audio and input

#### A qube can hold the shared GUI lock

A qube without a template, such as a standalone HVM, can make its GUI daemon wait for it while the daemon holds a lock that every other GUI daemon needs. Such a qube can ask dom0 for the features of a Windows qube, and dom0 accepts them through `qubes.FeaturesRequest` or the older `qubes.NotifyTools`. From its next start, its GUI daemon uses the qrexec clipboard. When the user presses Ctrl+Shift+C or Ctrl+Shift+V in that qube, its GUI daemon takes `/run/qubes/appviewer.lock`. It then waits for the qube's clipboard service with no timeout. Meanwhile, the GUI daemon of every other qube blocks on the same lock as soon as it maps a window or handles a clipboard action. So their new windows don't appear until the first qube answers or is killed.

This was shown on bare-metal Qubes OS 4.3.2 with the stock dom0 packages. The misbehaving qube was simulated: a test library in its own qrexec agent held back the reply, as a compromised qube can do. After one Ctrl+Shift+C the lock stayed taken for 29 seconds. A new window of another, template-based qube stayed hidden until the test gave up after 25 seconds, and it appeared 0.33 seconds after the release. Without the hold, the same kind of window appeared in 0.26 seconds. A stock qrexec agent rejects the request at once, so only a misbehaving qube holds the lock.

This is `bug:low`: only availability suffers, and killing the qube ends the stall. A fix wouldn't hold the shared lock while it waits for a qube, or would put a timeout on the call. Whether dom0 should accept the Windows features only from HVMs is a question for the maintainers. Source and log review confirmed the stall. A Windows qube, which uses the qrexec clipboard by design, can hold the same lock. The paste direction, a GUI domain and a real Windows qube were not tested.

The source shows a second way to hold the same lock. In the normal clipboard mode, a paste writes into the target qube's channel under the lock. If that qube stops reading and the buffer passes 10,000,000 bytes, the GUI daemon opens an `xmessage` dialog and waits for a click, still holding the lock.

<details><summary>Decisive lines of the run, with qube and window names replaced by role names</summary>

```text
[2026-12-17T20:28:31.493Z] dom0 features of standalone after the request:
    os                                          Windows
    rpc-clipboard                               1
[2026-12-17T20:28:43.195Z] work rpc-clipboard=''
    Dec 17 20:28:40 dom0 qubesd[737270]: WARNING: vm.work: Ignoring qubes.FeaturesRequest from template-based VM
[2026-12-17T20:29:00.195Z] GUI daemon command lines:
    815774 /usr/bin/qubes-guid -N standalone -c 0xcc0000 -i /usr/share/icons/hicolor/128x128/devices/appvm-red.png -l 1 -q -Q -C /var/run/qubes/guid-conf.317 -d 317
[2026-12-17T20:29:07.227Z] work window window1: 0x4800192 0.26 (seconds after qvm-run: 0.32)
[2026-12-17T20:29:14.029Z] sent Ctrl+Shift+C
[2026-12-17T20:29:17.868Z] guid of standalone: pid=815774 wchan=do_wait children: 816120 qrexec-client -T -d 317 DEFAULT:QUBESRPC qubes.ClipboardCopy;
[2026-12-17T20:29:43.135Z] work window window2 within 25 s: TIMEOUT 25
[2026-12-17T20:29:43.293Z] guid of work: pid=815401 wchan=locks_lock_inode_wait children: 
    9: FLOCK  ADVISORY  WRITE 815774 00:17:4192 0 EOF
    9: -> FLOCK  ADVISORY  WRITE 815401 00:17:4192 0 EOF
[2026-12-17T20:29:43.348Z] release: remove the flag in standalone
[2026-12-17T20:29:43.697Z] work window window2 after release: 0x4800197 0.05 (seconds after release: 0.33; after qvm-run: 25.82)
```

</details>

#### Panel menus show window titles as markup

The dom0 panel lists excess windows in its overflow menu and grouped windows in its group menu. For active windows or those requesting attention, xfce4-panel 4.18 wraps the qube's unescaped title in bold tags and parses it as Pango markup. So a qube can style its own entry there, with colour, size and weight, and show any Unicode character through numeric character references. By default, the GUI daemon lets only printable ASCII into titles. A qube can open enough windows to fill the panel, and it can ask for attention through the standard window state.

This was shown on bare-metal Qubes OS 4.3.2 with the stock `xfce4-panel` 4.18.6-2. A window that asked for attention had the ASCII title `EGA<span foreground="red" size="x-large">RED</span>&#x263A;&#x2588;`. In the overflow menu it showed as a bold "EGA", a larger red "RED", a smiley and a full block. The same title on a window without the flag showed as plain text, and the qube-coloured icon of the entry didn't change. The qube only restyles text that it already shows, so this is `bug:low`.

Xfce fixed it as [xfce4-panel#997][xfce997], with commit `4c39ee9efa9d` in 4.21.4 and later, but not on the 4.18 branch. Fedora 41's package, which dom0 uses, carries no patches. Getting the fix into dom0 would take a newer xfce4-panel or a Qubes build of it, as Qubes already builds xfwm4 and xfdesktop. The group menu, the Window Menu plugin and a GUI domain were untested. The plugin shares the code and fix.

<details><summary>Decisive lines of the run, with the qube name replaced by a role name</summary>

```text
[2026-12-17T21:03:37.804Z] dom0 window 65012115
WM_NAME(UTF8_STRING) = "EGA<span foreground="red" size="x-large">RED</span>&#x263A;&#x2588;"
_NET_WM_STATE(ATOM) = _NET_WM_STATE_DEMANDS_ATTENTION
_QUBES_VMNAME(STRING) = "work"
[2026-12-17T21:03:37.830Z] dom0 window 65012118
WM_NAME(UTF8_STRING) = "EGA<span foreground="red" size="x-large">RED</span>&#x263A;&#x2588;"
_NET_WM_STATE(ATOM) = 
_QUBES_VMNAME(STRING) = "work"
[2026-12-17T21:04:29.329Z] click at 721,15
```

The full-screen capture after the click shows the overflow menu with the first entry styled and the second in plain text.

</details>

#### On 4.4, audio commands from a qube become qubesd work

Since a change of 2 November 2026, qubesd on `main`, the branch for 4.4, watches the QubesDB key `/audio-input-request/` of every qube. The audio daemon writes that key for each start or stop command a qube sends on its audio control channel, even when the value doesn't change. QubesDB fires the watch on every write. So each command from any qube with audio makes qubesd look up the qube and read QubesDB, once for a stop and twice for a start. Only the handler's event is rate-limited.

4.3 doesn't have the handler. Source review only: no 4.4 system was reachable while this area was tested. It affects availability only, so it is `bug:low`. A fix would write the key only when its value changes, or debounce the handler.

Smaller notes, all from source reading:

- When a window is destroyed, the GUI daemon clears a dependent window's reference to it. But it deletes the `WM_TRANSIENT_FOR` property of the destroyed window instead of the dependent one. xfwm4 treats a parent it doesn't know as none, so nothing visible follows.
- With UTF-8 window titles turned on, one branch of the GUI daemon's UTF-8 check never sets the character length. So every character from U+100000 to U+10FFFF becomes `_`. That rejects more than needed and never accepts invalid input.
- The input proxy deliberately forwards dom0's LED changes to the USB qube to keep the keyboard LEDs in sync.
- The Status Tray settings dialog of the panel shows the tray window name of a qube as markup in a tooltip. Upstream `master` still does this, and the user has to open that dialog.
- An earlier tracker patch, [`02-qubes-gui-daemon-pacat-all-fixes.diff`][pacat02], already fixes a mix-up of directions in the audio daemon after an attach or detach race.

### qrexec services

No new bugs: these were known or had no effect.

- dom0's notification server starts one task per message from a qube, with no limit, so a qube can use up memory in the dom0 GUI session. That is DoS only, and the [dom0 resource review][bom] already records it.
- Two DoS items in dom0's window icon receiver are unchanged. A 2048 by 2048 icon is larger than the X server accepts ([GUI daemon review][guiphase1]), and the 4.3 branch lacks the per-qube connection limit of [QubesOS/qubes-issues#11202][i11202].
- The Whonix policy allows `sdwdate.Connect`, `sdwdate.ConnectCheck` and `whonix.NewStatus`, but Whonix 18 installs no service for them. A call fails at the target.
- The list missed two opt-in GUI domain services: `qubes.PowerSupply` and `qubes.SetBrightness`. dom0 allows them only with the dummy power supply and backlight modules. The first reads nothing from the caller, and the second accepts only a number from 0 to 100.
- An HVM standalone qube with `anon-timezone` set, which hides dom0's time zone from it, can still ask for the Windows features. One of them makes its clock follow dom0's local time from the next boot. Default Whonix qubes are template-based, so dom0 refuses the request from them, and other standalone qubes get dom0's time zone anyway.

### Xen

#### On 4.4, every qube sees other qubes shut down

Code in any qube on Qubes OS 4.4 learns when each other qube shuts down, as it happens, and which domid it had. It needs no root. Xen 4.22, which 4.4 uses, makes the XenStore node `@releaseDomain` readable by every domain, so a qube can watch `@releaseDomain/<domid>`. Qubes gives out domids in sequence and never reuses them, so the next ones are easy to guess. Only the domid and the time cross, not names or data. 4.3 keeps the node readable by dom0 only.

Upstream made the change on purpose, in commit `258263a4fb`. Its [cover letter][xs-cover] says that it "doesn't open a security hole, as the only knowledge which can by gathered from that change is that a domain is gone". When XSA-115 restricted these watches in 2020, the Xen security team called the data "non-sensitive domain and device lifecycle events", as [QSB-063][qsb063] quotes. So this page doesn't count it as a security issue. Whether Qubes OS 4.4 should keep the dom0-only permission of 4.3 is a design question for the maintainers.

This was shown live on a Qubes OS 4.4.1 development build with `xen-hypervisor` 4.22.0-1.18. A program in one qube, running as the normal user, watched the domids 1 to 60 without knowing any of them. It got an event for each of the three qubes that stopped, a disposable among them. After dom0 set the node back to dom0 only, the next shutdown gave no event, and qrexec still worked. On bare-metal 4.3.2 the qube's read of the permissions was refused, and no event arrived. The [proof page][p-f02] has the runs and the steps to reproduce them.

It is `bug:low`, a privacy question for a release that isn't out yet. A fix would keep `@releaseDomain` readable only by dom0 in the Qubes build of Xen 4.22, or set that from dom0 at boot. A boot step must not set a `DOMID_ANY` permission, because that crashes `xenstored` 4.22, as the duplicates below say.

#### On 4.3, MTRR writes flush every CPU's caches

On Xen 4.19.6 in Qubes OS 4.3, each MTRR write by a guest that may flush caches makes Xen write back and invalidate the caches of every CPU. HVMs with PCI devices, such as `sys-net` and `sys-usb`, have that permission. Xen flushes even when the IOMMU keeps DMA coherent, where the flush isn't needed. So a compromised `sys-net` can slow down dom0 and every other qube. For the tests, a PVH test guest got an I/O-port range, which grants the same permission, because libxl doesn't allow PCI passthrough to PVH guests.

| Bare-metal 4.3.2 on Intel, Xen 4.19.6-9, VT-d snoop control on, KSM off | MTRR writes in 1.5 s | Time per write | dom0 memory scan, passes per 100 ms outside and during the writes |
|---|---:|---:|---|
| Test guest without I/O resources | 1,523,493 | 984 ns | 794.9 and 793.1 |
| Test guest with an unused I/O-port range | 2,140 | 701,219 ns | 754.3 and 364.4, lowest 151 |

Xen 4.22, in 4.4, has upstream commits that skip the flush, but only on CPUs where Xen sets its self-snoop flag. Only Xen's Intel code sets it, so AMD systems on 4.4 still flush on every write, by source reading. It affects availability only, so it is `bug:low`.

Smaller notes from the Xen review:

- `relocate_portio_handler()` assigns the size where it means to compare it. That changes nothing, because every caller passes the registered size.
- `hvm_next_io_handler()` counts past its limit when a registration fails, which no guest can trigger.
- On 4.3, Xen doesn't mask the reserved RFLAGS bits when a guest sets up a vCPU, so the guest can only crash itself. 4.4 masks them.
- XSA-510, which earlier work recorded as DoS only, is still unpatched on both branches. So are the virtual PIC and timer items of [advisory 45][adv45] and the `qmemman` overflow of [advisory 06][adv06]. The 4.4 branch still lacks the XSA fixes listed on [this proof page][xsagap].

### qubesd and dom0 tools

#### Any qube can make dom0 store icons without limit

Any qube may call `qubes.SyncAppMenus` in dom0 without a prompt. For every menu entry it lists with an `Icon=` line, dom0 fetches the icon from the qube. dom0 saves it as a PNG of up to 2048 by 2048 pixels, about 16.8 MB. The file goes in the app menu directory of the qube, under the home directory of the dom0 user. One call may list 100,000 entries. dom0 saves an icon before it checks the entry, and it never deletes the icons of entries that a later call no longer lists. So a qube can fill dom0's root filesystem a few icons at a time.

This was shown on bare-metal Qubes OS 4.3.2 with the stock packages. One call with three entries stored 50,391,686 bytes in 1.9 seconds, including the icon of an entry with no name. A second call with three new names left all six icons, 100,783,339 bytes, although dom0 removed the menu entries of the first call. A second run confirmed the result. Without `menu-items`, dom0 also keeps a tinted copy of every icon, doubling storage. Neither pass filled the disk.

An earlier tracker note in the [dom0 resource review][bom] recorded the 100,000-line limit and the icon writes, but not that icons survive from call to call. A fix would cap storage per qube, fetch icons only for accepted entries and delete stale icons along with their menu files.

<details><summary>Decisive lines of the first run, with the qube name replaced by a role name</summary>

```text
2026-12-17T19:43:24Z policy: qubes.SyncAppMenus * @anyvm dom0 allow
2026-12-17T19:43:39Z call 1 took 1.901065418 s
50391686	/home/user/.local/share/qubes-appmenus/work/apps.tempicons
/home/user/.local/share/qubes-appmenus/work/apps.tempicons/vmdata1.png: PNG image data, 2048 x 2048, 8-bit/color RGBA, non-interlaced
100783339	/home/user/.local/share/qubes-appmenus/work/apps.tempicons
2026-12-17T19:43:41Z dom0 root after calls: 15784013824 bytes free
```

After the second call, the icon directory held six PNG files of about 16.8 MB each, and the menu directory held only the file of the last entry.

</details>

#### A net qube can break microphone attach and detach

dom0 checks both the audio qube and its net qube for support for the old microphone services. Any qube may set `supported-rpc.*` features on itself. A user may give a separate audio qube a net qube, which the shipped Salt states don't do. Then a compromised net qube can claim the old service, and dom0 calls it. 4.3 no longer ships that service, so microphone attach and detach fail with an error.

The net qube gets no access to the microphone. Source review found the same code on both branches and in the shipped 4.3.20 file. It is `bug:low`.

Another note: a template or standalone qube can request a boot mode's default user without the `default_user` character check. dom0 uses it only as one argument, for the template's own qubes. Two calls pass it to `qrexec-client` without an end-of-options marker. So a value that starts with a dash is read as an option. On the shipped binary, that ended in a usage message, with nothing run. The value is also checked for uniqueness together with the display names of the boot modes, which is a small functional bug.

### Admin API

#### Feature names with a plus sign on main

On `main`, the Admin API accepts `+` in feature names, although the function's documentation and the 4.3 branch don't. Policy matches feature names exactly, so no policy rule widens. But such a feature can't be read through `admin.vm.feature.CheckWithTemplate`, which splits its argument at the plus sign. That parsing is already tracked as [QubesOS/qubes-issues#11374][i11374] with [QubesOS/qubes-core-admin#1017][ca1017].

#### A refused USB assignment stays in memory

dom0 adds the assignment to the qube's list before firing the event that lets the USB proxy refuse assignments with options. A unit test on the shipped `qubes-core-dom0` 4.3.53 and `qubes-usb-proxy-dom0` 4.3.6 showed the refused assignment still listed. A clean assignment of the same device then failed with `DeviceAlreadyAssigned`. Attaching the device still refuses the options, so no boundary is crossed. For assignment changes, the same code fires the event first.

### Updates and kernels

#### kernel-612 lacks the xenbus hotplug deadlock fix

The 4.3 `kernel-612` carries an older Qubes patch for back-end crashes in xenbus. It compares the back end's domid before the device has read it. So a XenStore watch that fires early can unregister a device while it is being probed, and deadlock. The 6.18 kernel has the upstream version of the patch and a later fix for that deadlock. Only the toolstack and the frontend itself write the nodes involved, so no boundary is crossed. A fix would replace the `stable-6.12` patch with the two patches from `stable-6.18`.

`qubes-check-reboot-required` omits `kernel-612` from its list of packages requiring a reboot. And the comparison script of the first pass left out `sound/xen` and a few other Xen front ends, none of which Qubes uses.

## Duplicates of earlier reports

- Qubes Video Companion's webcam service logs an unsupported port name but keeps using it for its pidfile and a QubesDB key. qrexec allows only safe characters in the argument, and dom0 checks the names before it lists a device. So at worst a fake webcam entry appears, after the user approved the call. [QubesOS/qubes-issues#11380][i11380] and [QubesOS/qubes-video-companion#48][qvc48] cover it, and so does item 7 of [advisory 61][adv61].
- A backup restored in paranoid mode can leave the `backup-restore-mgmt` tag on a restored qube, which then keeps the rights of the restore policy. That is [QubesOS/qubes-issues#11358][i11358], with [QubesOS/qubes-core-admin-client#543][cac543] and [QubesOS/qubes-core-admin#1032][ca1032].
- On 4.4 and upstream Xen, `xenstored` dereferences a null pointer when a client on the dom0 socket sets a permission for `DOMID_ANY`. Only root in dom0 can reach that socket. On the shipped 4.4 build, it also crashed the daemon live, when dom0 set the stock permission of `@releaseDomain` again with `xenstore-chmod`. The fix went to xen-devel as an RFC on 11 December 2026 ([message][lore-domidany]), and [advisory 60][adv60] lists it.

## Claims that didn't hold up

| Claim | What the logs show |
|---|---|
| The `xen-netback` teardown race that this audit reported for Linux 6.18 and 7.3 also reaches the 6.12 net qubes of 4.3 (first pass: the same code and build options). | It doesn't reach Qubes net qubes, which route traffic. |
| Xen 4.22 fixes the MTRR flush (first pass). | Only on Intel, see [above](#on-43-mtrr-writes-flush-every-cpus-caches). |
| The app menu icons are `bug:mid` (first pass). | `bug:low`, like earlier availability bugs that a qube can trigger. |
| The `DOMID_ANY` crash in `xenstored` is new (first pass). | This audit sent its fix to xen-devel on 11 December 2026. |
| A limited GUI domain can read a disposable template's private volume by setting its own `default_dispvm` (first pass, which closed it itself). | It is the mechanism of an earlier report that the maintainers called intended, in [QubesOS/qubes-issues#11414][i11414] and [QubesOS/qubes-core-admin#1033][ca1033]. |
| On 4.4, each audio command from a qube makes qubesd read QubesDB twice (first pass). | A stop command makes it read once and a start twice, as the handler returns after the first read for a stop. |
| Xen's task-switch emulation can stall a CPU, because its retry loop on the descriptor's accessed bit has no preemption check (first pass, a lead). | On Intel bare metal, three CPUs rewriting the descriptor gave no task switch over 1 ms in two runs, and the worst case under the race stayed below the control's. The loop converges, so it stays a code note. |
| Every dom0 user of a qube's `supported-rpc.*` features affects only that qube (first pass). | The microphone code also checks the audio qube's net qube, see [above](#a-net-qube-can-break-microphone-attach-and-detach). |
| The `@releaseDomain` leak on 4.4 is a security issue (the first pass, the first verification pass and the priority judgement rated it `sec:low`). | Upstream made the change on purpose, and only lifecycle metadata leaks, so it is `bug:low`, see [above](#on-44-every-qube-sees-other-qubes-shut-down). |
| The `@releaseDomain` leak needs a watch with a depth option (first pass). | Verification used a plain watch on the exact path, which a Linux qube can send. |
| The results of the first verification pass in the Xen area. | Its Intel run of the MTRR test overlapped another test session on the same host, and its `@releaseDomain` watcher ran as root, not as the normal user its report named. A second verification pass reran both, and this page uses only its results. |

Linux 6.12 copies zerocopy data out in softirq context before IP routing, so the race needs a path that Qubes doesn't use. With the signed 6.12.122 VM kernel on bare-metal 4.3.2, all 5,000 traced completions of routed traffic ran in softirq context, also with the documented forwarding rule between qubes. A test-only delay caused no crash there. Behind a Linux bridge, which Qubes doesn't use, the same delay crashed the 6.12 back end, and the proposed fix prevented it. Linux commit `d2527ad3a9e1`, first released in 6.17, opened the routed path. The [earlier report][netback] covers 6.18 and 7.3. The 6.12 runs went to the Xen security team on 17 December 2026 as an addendum to that report, with [their own proof page][netback612].

## Checked and found clean

qrexec services:

- `sdwdate-gui` on the Whonix gateway, which every workstation reaches. The client name comes from the qrexec header, and a second connection with the same name replaces the first, so one workstation can't take all 64 slots. Every text is shown as plain text.
- The notification proxy that 4.3.2 ships, version 1.1.2. Images are off, the text is escaped, dom0 sets the icon and the app name, and replies and clicks stay within each connection.
- The numpy conversion that dom0's window icon receiver gained on both branches. It works on a buffer already sized from the checked dimensions, and the verification pass compared its output with a reference conversion up to 2048 by 2047 pixels.
- Neither Video Companion's screen share nor `sdwdate-gui.ConnectCheck` takes input from the caller.
- The three handlers of feature requests for supported features, supported qrexec services and Windows tools. Each changes only the calling qube.

GUI, audio and input:

- Unmapping a window, on both versions of the code, including the change from [QubesOS/qubes-gui-daemon#193][gd193], which now withdraws the window.
- `WM_TRANSIENT_FOR` between a qube's own windows, chains and cycles included: every walk over them is bounded.
- Size hints with an increment of 0 or a minimum above the maximum, which the GUI daemon clamps.
- Window titles in the frames and window switcher of xfwm4, in the pager of libwnck and in xfdesktop, which all show them as plain text.
- The notification server on `main`, version 1.2.0, which now forwards images. It checks their size, stride and channels, and rebuilds the image before it reaches dom0's notification daemon.
- Found by the verification pass, which read them: the Qubes app menu on the panel, the window action menu and window selector of libwnck, the screensaver packages and the audio plugin of the panel.

Xen, by source reading:

- Hypercalls: `multicall`, `XENMEM_remove_from_physmap`, the reservation queries, `XENMEM_access_op`, the `vcpu_op` calls for setup, up and down, NMIs and the physical ID, `sched_op`, `set_timer_op`, `xen_version`, `vm_assist`, `physdev_op` from HVM and PVH guests, and `XEN_DOMCTL_ioport_mapping`.
- Emulated devices inside Xen: the virtual PIC, the platform timers, HPET, the PIT, stdvga and Viridian.
- Other emulation inside Xen: PAT, CPUID, MSRs, XSETBV, the control-register intercepts and the debug port. Also HVM I/O dispatch, the glue of the instruction emulator, nested page faults, and vCPU reset, HLT and triple fault.
- dom0 programs that read what a qube writes to XenStore. These are the memory statistics for qubesd, the control features, the suspend event channel, the device state nodes and the device-model nodes, and the changes in the 4.4 console daemon.

qubesd and dom0 tools:

- The misc API on `main`, which moved its checks into a decorator.
- dom0 users of the `supported-service.*` and `supported-feature.*` features that a template claims.
- The Whonix handlers that earlier work left open. Whonix 18 removes the old services, and the `sdwdate-gui` client calls only its configured gateway.
- The qubesd app menu extension and the GUI-domain services it calls, and `template-postinstall`.
- The new `qvm-copy-from-vm`. `qfile-dom0-unpacker` is setuid root, so its `chroot()` holds for a dom0 user without root.

Admin API:

- The rewrite on `main` of the argument and destination checks into a decorator. For all 96 methods that both branches have, the new flags equal or tighten the old checks. The only real tightening, of empty payloads for the firewall and notes calls, is [QubesOS/qubes-core-admin#1019][ca1019].
- Qube creation from the restore disposable, which `main` now also allows in a chosen pool, limited to existing pools.
- Firewall rule parsing. The options are typed or from a safe character set, and no comment or expiry text reaches the net qube.
- Volume import with the dom0 import script, the misc API and the feature-request handlers.
- The filters on the event stream, the qube list and the statistics stream. The new statistics filter on `main` works.
- Every volume, tag, feature, property, lifecycle, firewall, notes, backup and device handler that a qube other than dom0 reaches.

Updates and kernels:

- `createrepo_c` runs only after every received file passed `rpmcanon` and the signature check.
- Every dom0 and template repository has `gpgcheck = 1` and a local key.
- The errors file, the agent version check, the daily update check, the reboot check, `qubes-dist-upgrade` and the new `qubes-export-repo-keys`. Each uses only checked names, exit codes or dom0's own files.
- `qvm-template` search output. A filter turns every byte outside printable ASCII into `_`, apart from a few such as tab and newline, so no escape sequence gets through.
- `kernel-612` against 6.18. All 21 Xen fixes tagged with an XSA or a CVE are in 6.12.122, and the verification pass found no missing security fix in the full diff of the 41 core Xen files.
- The `stable-6.6` and `stable-6.1` kernel branches, which ship for no supported release, so no backport check applies.

## Not covered

- The paste direction of the GUI lock, the lock with a GUI domain, and a real Windows qube.
- The panel's group menu and the Window Menu plugin.
- Audio commands on a running 4.4 system.
- Starting a qube with an assigned dom0 device, attaching one to a running qube, the GPU and VNC variants of the GUI domain, and a full GUI session in it.
- The MTRR flush on AMD systems.
- Filling dom0's disk with app menu icons.
- Fuzzing of `createrepo_c`, libsolv and dnf5, which see only packages with a valid signature.
- The new code of `qfile-unpacker.c` on `main`, which serves file copies into ordinary qubes and has no review record yet.

[i11423]: https://github.com/QubesOS/qubes-issues/issues/11423
[p-f02]: ../../proofs/QubesOS__qubes-vmm-xen__rdevel-4.22.0-releasedomain-watch/README.md
[xs-cover]: https://www.mail-archive.com/xen-devel@lists.xenproject.org/msg209434.html
[adv92]: ../../advisories/02-outside-threat-model-worth-fixing/92-LOW-OPTIN-limited-gui-domain-can-assign-dom0-pci-devices.md
[p-l1]: ../../proofs/QubesOS__qubes-mgmt-salt-dom0-virtual-machines__limited-gui-admin-local-rwx/README.md
[c11323]: https://github.com/QubesOS/qubes-issues/issues/11323#issuecomment-7331052918
[qsb063]: https://github.com/QubesOS/qubes-secpack/blob/main/QSBs/qsb-063-2020.txt
[devel]: https://www.mail-archive.com/qubes-devel@googlegroups.com/msg06016.html
[xfce997]: https://gitlab.xfce.org/xfce/xfce4-panel/-/issues/997
[pacat02]: ../../patches/verified/baremetal-and-community-20261211/02-qubes-gui-daemon-pacat-all-fixes.diff
[bom]: ../../audit/tcb/dom0-bom-remaining-tcb.md
[guiphase1]: ../../audit/phase1/gui-daemon.md
[i11202]: https://github.com/QubesOS/qubes-issues/issues/11202
[adv45]: ../../advisories/02-outside-threat-model-worth-fixing/45-MEDIUM-xen-r43-hvm-vioapic-mmio-straddle-crash-and-hypervisor-hardening.md
[adv06]: ../../advisories/02-outside-threat-model-worth-fixing/06-LOW-DOS-qmemman-freeze-and-qubesdb-dom0-memory-exhaustion.md
[xsagap]: ../../proofs/QubesOS__qubes-vmm-xen__rdevel-4.22.0-xsa-gap/README.md
[i11374]: https://github.com/QubesOS/qubes-issues/issues/11374
[ca1017]: https://github.com/QubesOS/qubes-core-admin/pull/1017
[i11380]: https://github.com/QubesOS/qubes-issues/issues/11380
[qvc48]: https://github.com/QubesOS/qubes-video-companion/pull/48
[adv61]: ../../advisories/02-outside-threat-model-worth-fixing/61-MEDIUM-core-qubes-getdate-gntalloc-backup-usb-proxy-qvc-and-aem.md
[i11358]: https://github.com/QubesOS/qubes-issues/issues/11358
[cac543]: https://github.com/QubesOS/qubes-core-admin-client/pull/543
[ca1032]: https://github.com/QubesOS/qubes-core-admin/pull/1032
[lore-domidany]: https://lore.kernel.org/all/179702203767.2146074.10639093054612052308@proton.me/
[adv60]: ../../advisories/02-outside-threat-model-worth-fixing/60-MEDIUM-xenstored-send-event-stall-xsa514-pad-and-xenconsoled-log-cap.md
[netback]: ../../proofs/torvalds__linux__xen-netback-zerocopy-teardown/README.md
[netback612]: ../../proofs/torvalds__linux__xen-netback-zerocopy-teardown-6.12/README.md
[i11414]: https://github.com/QubesOS/qubes-issues/issues/11414
[ca1033]: https://github.com/QubesOS/qubes-core-admin/pull/1033
[gd193]: https://github.com/QubesOS/qubes-gui-daemon/pull/193
[ca1019]: https://github.com/QubesOS/qubes-core-admin/pull/1019

<details><summary>Models used for each step</summary>

| Step | Model |
|---|---|
| First pass in all six areas: the lists, source reviews, live runs and test harnesses | Claude Opus 5.5 |
| First pass in the Xen area, after Claude Opus 5.5 declined: the second half of the source review, the `xenstored` tests behind the `@releaseDomain` and `DOMID_ANY` results, and that area's report | Gemini 4 Neon |
| Verification pass in the qrexec, GUI, audio and input, qubesd, Admin API and updates areas | Gemini 4 Neon. In the GUI, audio and input area, a fresh pass replaced one that stopped before it wrote its results. |
| Verification pass in the Xen area and its live reruns | Claude Opus 5.5. It replaced an earlier pass on Gemini 4 Neon and Gemini 4 Carbon, whose live runs didn't hold up. |
| Proof page of the `@releaseDomain` result | Claude Opus 5.5, reviewed by GPT 6.3 Astra |
| Proof page and issue text for the limited GUI domain | Claude Opus 5.5, reviewed by GPT 6.3 Astra |
| This page and advisory 92 | Claude Opus 5.5, reviewed by GPT 6.3 Astra |

</details>

Written with AI assistance: AI models did every step, from listing the entry points to writing this page, with no step checked by hand.

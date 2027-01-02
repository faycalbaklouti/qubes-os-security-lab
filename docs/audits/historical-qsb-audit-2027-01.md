# Historical QSB audit (QSB-001 through QSB-134), January 2027

We audited all 134 historical Qubes Security Bulletins (QSB-001 through QSB-134) against the current main and release4.3 source of 43 repositories, which produced 63 new candidate leads. A second model then verified each lead independently and tried to refute it, downgrade it or match it to an existing report. The verified totals are 8 QSB-scope gaps rated `[sec:mid]`, 40 non-QSB findings that only this tracker publishes, 14 duplicates of existing issues, pull requests or tracker items, and 1 refuted lead.

A QSB-scope gap is a flaw that a realistic attacker could use against a default or common Qubes OS setup to cross an isolation boundary. A non-QSB finding is real but stays in this tracker, because it sits outside the Qubes OS threat model, is minor hardening, or needs a non-default setup. The main branch is the unreleased Qubes OS 4.4 development line, and release4.3 is the released Qubes OS 4.3 line. The source snapshot is from 2 January 2027. The hostile verification was a read-only review of source and git history, and this page claims no live test beyond the ones it names.

## 1. Verified QSB-scope gaps (8, all rated [sec:mid])

Each gap affects both branches. The last column says what evidence exists for each gap.

| Finding | Related QSB | Repository | Summary | Branches (main / release4.3) | Verification status |
|---|---|---|---|---|---|
| T2-05: Unbounded policy file growth and policy tool input | QSB-099 | qubes-core-qrexec | A compromised `sys-usb` that may register U2F arguments can grow the registered-arguments policy file and its log without limit, which fills dom0 disk. Any qube with read-only policy access can also exhaust dom0 memory, because the policy tool reads its input without a size limit. | Yes / Yes | Live-proven on Qubes OS 4.3.2: before the fix, after the fix, regression check and fix reversal. Filed upstream as [QubesOS/qubes-issues#11537][i11537] with a signed pull request, [QubesOS/qubes-core-qrexec#277][q277]. Tracker proof commit `a99f2457f8bf`. |
| T2-04: Colon injection through the policy `user=` field | QSB-038 | qubes-core-qrexec | A qube that may write one policy include file through `policy.include.Replace` can put a colon in a rule's `user=` value, such as `user=root:sh;#`, and get a root shell in any non-dom0 qube. It needs that non-default delegation. | Yes / Yes | Live-proven on Qubes OS 4.3.2: before the fix, after the daemon fix alone, after the daemon and policy parser fixes together, regression check and fix reversal. A reviewer model from another family passed the fix. The upstream submission is being drafted. |
| T3-05: Template features survive `qvm-template reinstall` | QSB-050 | qubes-core-admin-client, qubes-core-admin | A compromised template can set boot-mode kernel options such as `mitigations=off`, a root default user, or the `os=Windows` feature. `qvm-template reinstall` wipes the disk volumes but keeps the features, so they outlive the recovery step and reach every qube based on the template. | Yes / Yes | Live-proven before the fix on Qubes OS 4.3.2. Fix under review. |
| T2-02: Unchecked qrexec exit status hides failures | QSB-087 | qubes-core-qrexec, qubes-core-agent-linux | A malicious target qube can return exit status 256, which the client turns into exit code 0 over a real local failure. Then `qvm-move` reports success and deletes source files that were never copied. The same masking hides failed local unpackers in dom0. | Yes / Yes | Live-proven on Qubes OS 4.3.2: before the fix, after the fix, regression check and fix reversal. Filed upstream as [QubesOS/qubes-issues#11538][i11538] with a signed pull request, [QubesOS/qubes-core-qrexec#278][q278]. Tracker proof commit `f316fd52b806`. |
| T2-19: Guest can stall the dom0 vchan peer-death watch | QSB-089 | qubes-core-vchan-xen, qubes-core-qrexec | A malicious guest can hold its side of a vchan in the waiting state against any dom0 vchan server, so dom0 never arms the peer-death watch and waits forever. The destroyed guest then stays pinned as a Xen zombie domain. release4.3 has no death watch at all. | Yes / Yes | Source-verified against main and release4.3. Live and fix verification in progress. |
| T6-NEW-01: Missing VERW scrub for PV stubdomains (XSA-404 follow-up) | QSB-081 | qubes-vmm-xen | Xen skips the VERW fill-buffer clearing on return to the PV stubdomains of the network and USB qubes, although they get direct PCI device memory access. That leaves the QSB-081 mitigation incomplete on affected Intel CPUs. It needs a stubdomain QEMU compromise first. | Yes / Yes | Source-verified against main and release4.3. Live and fix verification in progress. |
| T2-07: Windows file receiver opens files at their final path | QSB-014 | qubes-core-agent-windows | The Windows file receiver opens incoming files at their final path with shared read access, so a malicious sender can append bytes after the user opens the file. The QSB-014 device-map protection was removed, and right-to-left override characters can spoof extensions. The QSB-014 `..` and symlink escapes are blocked. | Yes / Yes | Source-verified against main and release4.3. Live and fix verification in progress. |
| T2-11: QSB-087 never ported to the Windows qrexec wrapper | QSB-087 | qubes-core-agent-windows | A malicious qube that calls a service on a Windows qube can make the wrapper write raw stderr bytes, including control characters, to the Windows logs. The wrapper also ignores header lengths on some messages and can write to a NULL pipe. | Yes / Yes | Source-verified against main and release4.3. Live and fix verification in progress. |

The audit tracks first rated T2-02, T2-04, T2-07, T3-05 and T6-NEW-01 as high, and the verifiers rated all eight mid. For T3-05 and T6-NEW-01 the reason is that each needs a prior compromise. T6-NEW-01 depends on Xen flag values that a boot log from real Qubes OS 4.3.2 hardware shows.

Key code for each gap, from main:

| Finding | Code |
|---|---|
| T2-05 | `qubes-rpc-dom0/policy.RegisterArgument` lines 131-154 <br> `qrexec/tools/qubes_policy_admin.py` lines 56-67 |
| T2-04 | `qrexec/policy/parser.py` lines 1437-1468 <br> `daemon/qrexec-daemon.c` lines 1256-1260 <br> `libqrexec/exec.c` lines 546-567 |
| T3-05 | `qubesadmin/tools/qvm_template_postprocess.py` lines 270-316 <br> `qubes/ext/core_features.py` lines 166-207 |
| T2-02 | `libqrexec/remote.c` lines 123-138 <br> `libqrexec/process_io.c` lines 404-406 <br> `qubes-rpc/qvm-copy` lines 100-116 |
| T2-19 | `vchan/io.c` lines 154-156, 342-365 <br> `libqrexec/vchan_timeout.c` lines 53-56 |
| T6-NEW-01 | `config` line 105 <br> `xen/arch/x86/spec_ctrl.c` lines 1879-1901 (Xen 4.22.1) <br> `xen/arch/x86/spec_ctrl.c` lines 1978-1996 (Qubes Xen 4.19.6) |
| T2-07 | `src/qubes-rpc-services/file-receiver/unpack.c` lines 95-104, 299-325 |
| T2-11 | `src/qrexec-wrapper/qrexec-wrapper.c` lines 437-452, 465-480, 516-581 |

## 2. Non-QSB findings that stay in this tracker (40)

The verifiers confirmed each item from source and git history. Each item affects both branches except T2-01 and T3-13, which affect main only. Line numbers are from main unless a branch is named. The tag under each lead is the kind and priority the verifiers assigned. This page claims no live Qubes OS run for any of these findings.

### GUI, window manager and screen locker (5)

| Lead, tag and QSB | Repository and location | Why it stays tracker-only |
|---|---|---|
| T1-NEW-03 <br> `[bug:low]` <br> QSB-013 <br> QSB-134 | qubes-gui-daemon <br> `gui-daemon/xside.c` lines 2533-2555, 2585 | Sending modifier state to unfocused windows is intended QSB-134 behavior, and copy and paste already check X11 event times. Only a keyboard-only grab in dom0 still shows live modifier state to an unfocused qube, so masking it is minor hardening. |
| T1-NEW-04 <br> `[bug:low]` <br> QSB-104 | qubes-gui-agent-linux <br> `appvm-scripts/etc/X11/Xsession.d/60xfce-desktop` lines 14, 29 | The QSB-104 key-repeat switch is dead code, because the session script overwrites the desktop name 15 lines earlier. The Xorg input driver filter from the same QSB still blocks repeats, so only non-default setups are exposed. |
| T1-NEW-05 <br> `[sec:low]` <br> QSB-001 <br> QSB-034 <br> QSB-128 | qubes-gui-daemon <br> `gui-daemon/trayicon.c` lines 34-40, 90-123 | In the opt-in tray icon mode bg, the tray icon background is white and the colored border is removed. The default tint mode is unaffected, and applet menus and dialogs still get colored borders. |
| T1-NEW-06 <br> `[bug:low]` <br> QSB-105 | qubes-core-admin-client <br> `qubesadmin/tools/qvm_start_daemon.py` lines 626-654, 1146-1151 | `qvm-start-gui` run by hand under KDE without `--kde` drops the KDE decoration arguments, and the palette path ignores a custom XDG data directory. The KDE session watcher passes `--kde`, and an untrusted qube cannot run the tool. |
| T1-NEW-08 <br> `[bug:low]` <br> QSB-072 <br> QSB-132 | qubes-gui-daemon <br> `gui-daemon/xside.c` lines 2895-2896, 3998-4017 | One sub-claim is intended XEmbed behavior. The other two are small state-machine gaps, and later checks still enforce the colored border, so no borderless-window spoofing was shown. |

### qrexec core, policy and build flags (5)

| Lead, tag and QSB | Repository and location | Why it stays tracker-only |
|---|---|---|
| T2-01 <br> `[bug:low]` <br> QSB-089 | qubes-core-qrexec <br> `daemon/qrexec-daemon-common.c` line 579 | A NULL pointer dereference introduced on main only. One path needs a non-default wildcard policy to dom0 and only crashes a forked child, and the other needs dom0's own command to fail to start. |
| T2-03 <br> `[bug:mid]` <br> QSB-099 | qubes-core-qrexec <br> `qrexec/policy/admin.py` lines 89, 242-251 | Temporary policy files with a leading `!` make the policy daemon deny requests during a save, or for good if a save is interrupted. Only a qube that may call `policy.Replace` can trigger it, and the default admin-policy include is empty. |
| T2-06 <br> `[sec:low]` <br> QSB-038 | qubes-core-admin <br> `qubes-rpc/qubes.ConnectTCP` lines 1-10 | The dom0 script checks the port with Bash arithmetic, so `+22` and `00022` pass a port denylist (reproduced with Bash and socat). The service is denied by default, and abuse needs a discouraged wildcard policy that targets dom0. |
| T2-12 <br> `[bug:low]` <br> QSB-087 | qubes-core-qrexec <br> `libqrexec/remote.c` lines 47, 109-127 | The QSB-087 follow-up keeps its warn-once flag in a stack variable, so dom0 logs about 95 bytes per 8-byte client header. It is a log-flood bug with about 12 times amplification, not an isolation break. |
| T2-17 <br> `[bug:mid]` <br> QSB-119 | qubes-core-qrexec, qubes-linux-utils, qubes-core-admin-linux <br> `agent/Makefile` lines 66-67 <br> `file-copy-vm/Makefile` lines 1-4 | Custom build rules drop Debian's `_FORTIFY_SOURCE` flag, and the dom0 file-copy Makefiles overwrite the RPM hardening flags. The missing flags are worth fixing, but no exploitable bug came with them. |

### File copy, unpacking and open-in-vm (5)

| Lead, tag and QSB | Repository and location | Why it stays tracker-only |
|---|---|---|
| T2-08 <br> `[sec:low]` <br> QSB-014 | qubes-core-admin-linux <br> `dom0-updates/qfile-dom0-unpacker.c` lines 63-66, 89-102, 144 | The setuid dom0 unpacker lacks the QSB-014 bind-mount and `O_TMPFILE` protections. On release4.3 its only caller is unprivileged in a private 0700 directory, and `qvm-copy-from-vm` exists only on unreleased main behind a warning. |
| T2-09 <br> `[sec:low]` <br> QSB-014 | qubes-linux-utils <br> `qrexec-lib/unpack.c` lines 130-159, 383-386 | The unpacker links a file at mode 0700 before fixing its permissions, aborts on a bad nanosecond value after linking, and keeps setuid bits. The sender already controls the mode, so only non-default root-owned unpacking, such as `sudo qvm-copy-from-vm` on main, is affected. |
| T2-10 <br> `[bug:low]` <br> QSB-014 | qubes-core-agent-linux <br> `qubes-rpc/qfile-unpacker.c` lines 247, 271 | One bind mount call silently drops nodev, noexec and nosuid, because the kernel needs a separate remount. The mount exists only during the copy, so this is temporary defense in depth. |
| T2-16 <br> `[sec:low]` <br> QSB-118 | qubes-core-admin-linux <br> `file-copy-vm/qfile-dom0-agent.c` lines 54-58, 97-103 | Remote file names can inject Qt rich text into `kdialog` messages, and release4.3 overwrites errno before printing an error. Default dom0 uses `zenity`, and the effect is UI spoofing, not command execution. |
| T2-18 <br> `[bug:low]` <br> QSB-119 | qubes-core-agent-linux <br> `qubes-rpc/qvm-open-in-vm` lines 107-113 | `qvm-open-in-vm` sends an existing local file to `qubes.OpenURL` when its path looks like a URL and then ignores `--view-only`. `qvm-actions.sh` lacks `--` and `--no-markup`. These are narrow local edge cases. |

### Windows agent (3)

| Lead, tag and QSB | Repository and location | Why it stays tracker-only |
|---|---|---|
| T2-13 <br> `[bug:low]` <br> QSB-009 <br> QSB-118 | qubes-core-agent-windows <br> `src/qubes-rpc-services/file-sender/file-sender.c` lines 91-125 | The Windows file sender logs unsanitized remote file names, and Windows open-in-VM tools lack `--view-only`. The claimed dom0 log injection and view-only bypass were refuted, since the output stays in the Windows qube and Linux enforces view-only. |
| T2-14 <br> `[bug:mid]` <br> QSB-089 | qubes-core-agent-windows <br> `src/qrexec-agent/qrexec-agent.c` lines 1051-1101 | The Windows qrexec agent passes more than 64 handles to `WaitForMultipleObjects` and stops at 63 concurrent calls. The cross-qube race claim was refuted, and the stop needs a non-default allow policy and only takes down that qube's agent. |
| T2-15 <br> `[sec:low]` <br> QSB-009 <br> QSB-089 | qubes-core-agent-windows <br> `src/qubes-rpc-services/get-image-rgba/get-image-rgba.c` lines 180-197, 221-227 | The Windows icon helper reads past its heap buffer for icons under 32 bits per pixel. Its main caller is trusted dom0, other qubes get an ask prompt by default, and the fresh helper process holds no secrets. |

### vchan and QubesDB (4)

| Lead, tag and QSB | Repository and location | Why it stays tracker-only |
|---|---|---|
| T2-20 <br> `[sec:low]` <br> QSB-089 | qubes-core-vchan-xen <br> `vchan/io.c` lines 110-111, 158-167 <br> `windows/src/io.c` lines 30-42 | Two death-watch races on main can leave vchan I/O waiting forever if the peer dies during setup, and the Windows liveness check is a stub. The races sit in a narrow window on unreleased main, and release4.3 has no death watch. |
| T2-21 <br> `[bug:low]` <br> QSB-089 | qubes-core-qubesdb <br> `daemon/db-cmds.c` lines 481-499 <br> `daemon/db-core.c` lines 244-275 | Removing a QubesDB directory path ending in `/` fires a watch event only for the directory prefix, so watches on exact keys or deeper paths miss it. A qube doing this only changes its own QubesDB. |
| T2-22 <br> `[bug:low]` <br> QSB-089 | qubes-core-qubesdb <br> `daemon/db-cmds.c` lines 38-72, 429-435 | QubesDB accepts some invalid paths, then its write handler returns a fatal error and drops the vchan of the sending qube. This only disconnects the misbehaving qube itself. |
| T2-23 <br> `[bug:low]` <br> QSB-089 | qubes-core-qubesdb <br> `daemon/db-daemon.c` lines 255-266, 346-355 | The Windows QubesDB daemon reconnects without its lock and can dereference NULL after a failed reconnect, and the Linux read-only socket has no cap on watches. It needs a dom0 daemon disconnect or a local user in the same qube. |

### Admin, backup, updates and storage (5)

| Lead, tag and QSB | Repository and location | Why it stays tracker-only |
|---|---|---|
| T3-01 <br> `[sec:low]` <br> QSB-020 | qubes-core-admin-linux <br> `system-config/zvol_is_qubes_volume` lines 9, 12, 20, 23 | The ZFS zvol udev helper fails open when `zvol_id` fails, and the dom0 initramfs omits the rule. OpenZFS in dom0 is a non-default third-party setup, and `volmode=dev` already suppresses kernel partition scanning. |
| T3-12 <br> `[bug:low]` <br> QSB-067 | qubes-core-admin-linux <br> `vmupdate/agent/source/plugins/manage_rpm_macro.py` lines 34-48 | A misaligned `else:` branch makes Fedora 33 and later skip the stale RPM macro cleanup. All supported Fedora and EL templates already ship an rpm and dnf with the CVE-2021-20271 fix. |
| T3-13 <br> `[bug:low]` <br> QSB-098 | qubes-core-admin-linux <br> `dom0-updates/qubes-check-reboot-required` lines 11-20 | The dom0 reboot-required check on main omits `amd-ucode-firmware`, and release4.3 lacks the file. The Intel half of the claim was refuted, and dracut still packs updated microcode, so only the reboot hint is missed. |
| T3-14 <br> `[sec:low]` <br> QSB-122 | qubes-desktop-linux-manager, qubes-core-admin-linux <br> `qui/updater/progress_page.py` lines 118-122 (release4.3) <br> `vmupdate/vmupdate.py` lines 104-116 (main) | The updater still updates Debian and Whonix templates after a failed dom0 update, against QSB-122. A dom0 fix only arrives via a successful dom0 update, so this is forward-looking hardening. |
| T3-15 <br> `[sec:low]` <br> QSB-122 | qubes-core-admin-linux, qubes-mgmt-salt-dom0-update <br> `vmupdate/agent/source/plugins/dsa_6607.py` lines 98-108 (release4.3) <br> `update/dsa-6607-update` lines 85-95 | The QSB-122 partial-download fix is on main but missing on release4.3 and in the Salt script. Default templates use HTTPS, so abuse needs a bad mirror or a plain-HTTP repository. |

### Network and Anti Evil Maid (4)

| Lead, tag and QSB | Repository and location | Why it stays tracker-only |
|---|---|---|
| T4-CAND-001 <br> `[sec:low]` <br> QSB-056 | qubes-core-admin <br> `qubes/vm/mix/net.py` lines 544-562, 637, 643, 751, 770 | The anti-spoofing IP list is not refreshed on qube creation, deletion or IP change. The next pre-spawn of any sibling qube repairs it, and abuse needs non-default inter-qube networking toward a halted qube that never booted. Two of its five sub-claims already exist in the tracker. |
| T4-CAND-002 <br> `[sec:low]` <br> QSB-019 <br> QSB-021 | qubes-antievilmaid <br> `90anti-evil-maid/anti-evil-maid-unseal` lines 104-114 <br> `90anti-evil-maid/anti-evil-maid-check-mount-devs` lines 16-22 | The single-disk attack claim is refuted. A narrower gap remains where a later second disk with the same LUKS UUID could replace the measured device during the unlock prompt, and a null cipher passes the mount check. It needs optional Anti Evil Maid, physical access and a timing race, and is not reproduced live. |
| T4-CAND-003 <br> `[bug:low]` <br> QSB-019 | qubes-antievilmaid <br> `90anti-evil-maid/anti-evil-maid-unseal` lines 104-114 | A later change removed the cleanup of the LUKS header dump inside the loop, so unsealing fails on the second LUKS volume. It fails closed, so this is a reliability regression, not a security bypass. |
| T4-CAND-004 <br> `[bug:low]` <br> QSB-056 | qubes-core-agent-linux <br> `qubesagent/firewall.py` lines 374-386 (main) <br> `qubesagent/firewall.py` lines 350-362 (release4.3) | `qubes-firewall` reports ready to systemd before it loads the anti-spoofing sets for halted qubes, so forwarding can start with those sets empty. Running qubes are covered by the antispoof rules, so the window is narrow. |

### Xen, libvchan, libvirt and stubdomains (9)

| Lead, tag and QSB | Repository and location | Why it stays tracker-only |
|---|---|---|
| T5-01 <br> `[sec:low]` <br> QSB-017 <br> QSB-052 <br> QSB-054 | qubes-vmm-xen <br> `1017-Fix-IGD-passthrough-with-linux-stubdomain.patch` lines 90-141 | The Intel GPU passthrough patch trusts a guest-changeable OpRegion address and grants three pages unchecked. The direct HVM write claim was refuted, so it needs opt-in GPU passthrough, permissive mode and a stubdomain compromise, and it is untested on hardware. |
| T5-02 <br> `[bug:low]` <br> QSB-043 <br> QSB-049 <br> QSB-053 | qubes-vmm-xen <br> `xen.spec.in` lines 752-795 (main) <br> `xen.spec.in` lines 762-799 (release4.3) | The `smt=off` upgrade script can skip the option, because its grep matches comments and it ignores a non-default EFI directory. The installer already sets `smt=off` on default GRUB installs, and the installer claim was refuted. |
| T5-03 <br> `[bug:low]` <br> QSB-023 | qubes-vmm-xen (upstream Xen libvchan) <br> `tools/libs/vchan/io.c` lines 265-266 | Blocking `libxenvchan_write` adds the -1 error return of `do_send` to an unsigned position. A remote qube cannot make the notify call fail, and an out-of-bounds read needs a contrived local race. |
| T6-NEW-04 <br> `[bug:low]` <br> QSB-078 | qubes-core-admin-linux <br> `system-config/11-qubes-ignore-zvol-devices.rules` line 5 <br> `system-config/12-qubes-ignore-lvm-devices.rules` line 4 | Some dom0 udev ignore rules omit `DM_UDEV_DISABLE_OTHER_RULES_FLAG`, so optional udisks2 and bcache probing could still run. Default dom0 already skips the blkid probing that matters, and two sub-claims were refuted. |
| T6-NEW-05 <br> `[bug:low]` <br> QSB-076 <br> QSB-090 <br> QSB-093 <br> QSB-097 | qubes-vmm-xen <br> `xen.spec.in` lines 752-805 (main) <br> `xen.spec.in` lines 762-809 (release4.3) | The Xen package script resolves the EFI directory but writes to a hardcoded path, matches commented `smt=off` lines and rebuilds the EFI `grub.cfg` only on first install. Fresh Qubes OS 4.3 and 4.4 installs already set `smt=off` and `ucode=scan`. |
| T6-NEW-06 <br> `[bug:low]` <br> QSB-070 <br> QSB-079 | qubes-core-libvirt <br> `0007-libxl-plug-workaround-for-missing-pcidev-group-assig.patch` lines 27-46 | Patch 0007 ties no-strict-reset to the relaxed reserved-memory policy. It is an intentional workaround so `sys-usb` can start where more than one USB controller shares a BIOS reserved region, so splitting it is a hardening idea. |
| T6-NEW-08 <br> `[bug:low]` <br> QSB-075 | qubes-vmm-xen <br> `1017-Fix-IGD-passthrough-with-linux-stubdomain.patch` lines 27, 32, 53, 61, 90, 111 | The IGD patch has no guard against a stubdomain id of 0, but that needs a non-default HVM without a stubdomain. On the default PV dom0 the calls do nothing, so only an experimental PVH dom0 would see a change. |
| T6-NEW-09 <br> `[bug:low]` <br> QSB-077 <br> QSB-083 <br> QSB-088 | qubes-vmm-xen-stubdom-linux <br> `linux/config/05-base` lines 14, 95 <br> `qemu/patches/0011-Additional-seccomp-filters.patch` lines 20-55 | The stubdomain kernel is less hardened than it could be: `CONFIG_MULTIUSER` is off and `xen_privcmd.unrestricted` is set on main, slab merging is on, and the seccomp filter is a catchable denylist. Xen still enforces the boundary to other domains. |
| T7-04 <br> `[bug:low]` <br> QSB-123 | qubes-vmm-xen (upstream Xen) <br> `xen/drivers/passthrough/amd/iommu_map.c` lines 566-577 (Xen 4.19.6) <br> `xen/drivers/passthrough/amd/iommu_map.c` lines 552-563 (Xen 4.22.1) | The AMD IOMMU debug printer lacks a device id bounds check, fixed upstream after Xen 4.22.1. It only runs with verbose IOMMU logging, off by default, and the XSA-524 patch narrows the window. |

T5-02 and T6-NEW-05 both cover the `smt=off` handling in the Xen package script.

## 3. Duplicates (14) and refuted (1)

Each duplicate points at the existing issue, pull request, patch or tracker page, so no defect appears twice. T4-CAND-006 repeats T2-15, and T6-NEW-03 repeats the initramfs half of T3-01, both from Section 2. Each lead counts once, under its own verdict.

### Duplicates (14)

| Lead, QSB, repository and problem | Existing match |
|---|---|
| T1-NEW-01 (QSB-011, QSB-013, QSB-127) <br> qubes-gui-daemon <br> A qube can hold the shared GUI lock during a clipboard copy or paste, which stalls the GUI until that qube is stopped. | Tracker page `docs/audits/entry-points-2026-12-17.md`, lines 81-88. It was live-tested on bare-metal Qubes OS 4.3.2. |
| T1-NEW-02 (QSB-026, QSB-072, QSB-073) <br> qubes-gui-daemon <br> Override-redirect windows can hide part of their colored border in multi-monitor dead zones, or cover one monitor while staying under the 90 percent check. | Tracker proof `proofs/qubes-gui-daemon-multimonitor-or-20261229`, patch "xside: keep override-redirect windows on one monitor". It narrows [QubesOS/qubes-issues#4705][i4705]. |
| T1-NEW-07 (QSB-011, QSB-127) <br> qubes-gui-daemon <br> On main, the qrexec clipboard copy does not truncate the stale `.image` file. release4.3 is not affected. | Tracker proof `proofs/QubesOS__qubes-gui-daemon__qrexec-clipboard-timestamp-20261227`, patch "xside: check timestamp before qrexec clipboard copy", which also truncates the stale image file. |
| T2-24 (QSB-099) <br> qubes-core-qrexec, qubes-core-admin <br> Ask rules with `target=@dispvm` raise a `KeyError` in `Ask.evaluate()`. | Tracker proof `proofs/qubes-defensive-qrexec-policy-toml-builderv2-signing-20261231`, patch "policy: check the dispvm template of allow and ask rules". See the note below. |
| T3-06 (QSB-051) <br> qubes-core-admin-client, qubes-core-admin-addon-whonix <br> Paranoid-mode backup restore can still set privileged Whonix tags, autostart and similar properties. | [QubesOS/qubes-issues#11317][i11317] (paranoid restore patches), [QubesOS/qubes-issues#11497][i11497] with duplicate [QubesOS/qubes-issues#11502][i11502], and [QubesOS/qubes-core-admin-addon-whonix#34][w34] for Whonix tags. Policy wildcards: `advisories/WORKAROUNDS.md`, section 3. |
| T4-CAND-005 (QSB-120) <br> qubes-app-u2f <br> `ctap.ClientPin` allows `setPIN` and `changePIN` without a physical touch. | [QubesOS/qubes-issues#11131][i11131], [QubesOS/qubes-app-u2f#44][u44] and tracker advisory `25-LOW-qvm-template-u2f-and-defense-in-depth.md` in `advisories/02-outside-threat-model-worth-fixing`. Maintainers removed the security label. |
| T4-CAND-006 (QSB-091) <br> qubes-core-agent-windows <br> The Windows `get-image-rgba` helper reads past its heap buffer on icons under 32 bits per pixel, and on short input it reads uninitialized bytes inside a fixed static buffer. | Tracker page `qubes-wave48-linux-utils-kernel-wayland-windows-salt-2027-01-01.md` in `docs/audits`, lines 67 and 94. Same defect as T2-15. |
| T5-04 (QSB-023) <br> qubes-vmm-xen <br> After a failed libvchan init, the client cleanup calls the server-side unshare path. | [QubesOS/qubes-issues#11327][i11327] and tracker patch `11327b-xen-419-libxenvchan-init-cleanup.patch` in `patches/verified/userspace-c`. |
| T6-NEW-02 (QSB-059, QSB-075) <br> qubes-linux-kernel <br> `xen-pciback` does not clear the permissive flag when a PCI device is released. | Our unmerged RFC patch "xen/pciback: reset permissive mode when a device is released" (commit 5007d85b01a4, patch 1 of 10), live-proven on Qubes OS 4.3.2 on 1 January 2027 with before, after and reversal runs. Rollback of failed attaches: [QubesOS/qubes-issues#11513][i11513]. |
| T6-NEW-03 (QSB-078) <br> qubes-core-admin-linux <br> The dom0 initramfs module does not include the ZFS zvol udev rule. | Tracker pages `docs/audits/exp-u49-2026-12-14.md`, lines 70-74, and the README in `proofs/QubesOS__qubes-core-admin-linux__zvol-helper-fail-open`, line 73. It repeats the initramfs half of T3-01 in Section 2. |
| T6-NEW-07 (QSB-059, QSB-075) <br> qubes-vmm-xen-stubdom-linux <br> Patch 0007 (Conditionally disable MSI-X cap) sits inside a `CONFIG_STUBDOM` guard that is never defined, so it is dead code. | Tracker pages `docs/audits/exp-u47-2026-12-14.md`, lines 27 and 81, and `docs/audits/exp-u55-2026-12-15.md`, line 61. |
| T7-01 (QSB-103) <br> qubes-vmm-xen (upstream Xen) <br> An explicit pirq in a multi-MSI map request can crash Xen from a compromised stubdomain. | [QubesOS/qubes-issues#11439][i11439], closed as not planned, and tracker proof `proofs/xenproject__xen__multi-msi-explicit-pirq-crash`. |
| T7-02 (QSB-103) <br> qubes-vmm-xen (upstream Xen) <br> The multi-MSI rollback in `map_domain_pirq()` skips `clear_domain_irq_pirq()` and leaks an IRQ. | Tracker files `work/XF44-0145/FINDINGS.md`, lines 84-178, and `work/XV-015S/VERIFY.md`, lines 34 and 231-246. |
| T7-05 (QSB-131, QSB-133) <br> qubes-vmm-xen <br> main (Xen 4.22.1-1) lacks the XSA-552 and XSA-553 fixes that release4.3 has. | Tracker pages `docs/audits/upstream-delta-2026-12-27.md`, line 47, `docs/audits/qubes-wave18-tcb-2026-12-29.md`, line 43, and `README.md`, line 90. See the note below. |

T2-24 also carries two minor non-QSB residuals that the patch does not cover. `Ask.evaluate()` leaves `target=uuid:` values unnormalized, and the system info cache omits the domain-paused, domain-unpaused and domain-start-failed events.

T7-05 stays a tracker note. Main gets XSA fixes when maintainers update to the next upstream Xen point release, and Qubes OS 4.4 is unreleased. See [QubesOS/qubes-vmm-xen#229][v229] and [QubesOS/qubes-issues#10478][i10478].

### Refuted (1)

| Lead, QSB, repository and claim | Why it was refuted |
|---|---|
| T7-03 (QSB-129) <br> qubes-vmm-xen-stubdom-linux <br> The stubdomain Linux kernel lacks the XSA-544 fixes. | All PV frontends in the stubdomain pass a NULL device, and both stubdomain kernels are built without `CONFIG_XEN_BACKEND`, so the changed code path never runs on a stubdomain. The regular Qubes kernel packages already carry the upstream fixes. |

The tracker already held an earlier check of the same claim: the README in `proofs/QubesOS__qubes-vmm-xen-stubdom-linux__r43-kernel-6.6.44-xsa-audit`, line 62.

## 4. Coverage of QSB-001 through QSB-134

The audit covered every bulletin on both branches. Some repositories have no release4.3 branch. For them, the release4.3 column describes the branch that builds Qubes OS 4.3, such as main for Split GPG and the stable kernel branches for the Linux kernel. The table lists the result for each bulletin, with the linked leads.

<details><summary>Complete QSB-001 through QSB-134 coverage table</summary>

Status words come from the audit ledgers.

- Intact: the original fix is present.
- Adjacent issue: the fix is present, and the audit found a separate problem next to it.
- Incomplete: the audit found a gap that the original fix left open.
- Regressed: a later change removed the fix.
- Missing, tracked: main lacks a fix that release4.3 has, and the gap was already tracked.
- Upstream only: Qubes ships no patch of its own.
- Not affected, Replaced, Obsolete: the bulletin no longer applies to current code.

Adjacent issue and Incomplete are not QSB-scope ratings, because the verdict on each lead is in Sections 1 to 3. The Leads column groups lead IDs by outcome: gap, tracker (a non-QSB finding), duplicate or refuted.

| QSB, year and component | main | release4.3 | Leads |
|---|---|---|---|
| QSB-001 (2011): qubes-gui-daemon (tray icon heap overflow, plus Xen VT-d) | Intact | Intact | Tracker: T1-NEW-05. |
| QSB-002 (2012): qubes-vmm-xen (XSA-7) | Intact | Intact | none |
| QSB-003 (2012): qubes-vmm-xen (XSA-12 to XSA-14) | Intact | Intact | none |
| QSB-004 (2012): qubes-core-agent-linux, qubes-core-admin-linux (IPv6 firewall rules) | Intact | Regressed | none. The open item was already tracked. |
| QSB-005 (2012): qubes-vmm-xen (XSA-20 to XSA-32) | Intact | Intact | none |
| QSB-006 (2013): qubes-vmm-xen (XSA-44 to XSA-51) | Intact | Intact | none |
| QSB-007 (2013): qubes-vmm-xen, qubes-core-admin (XSA-52 to XSA-54, XSA-57) | Adjacent issue | Adjacent issue | none. The open item was already tracked. |
| QSB-008 (2013): qubes-vmm-xen (XSA-45, XSA-58) | Intact | Intact | none |
| QSB-009 (2014): qubes-core-agent-linux, qubes-core-agent-windows (open-in-vm filename zero-padding) | Adjacent issue | Adjacent issue | Tracker: T2-13, T2-15. |
| QSB-010 (2014): qubes-gui-daemon, qubes-core-vchan-xen (XSA-86, XSA-87) | Intact | Intact | none |
| QSB-011 (2014): qubes-gui-daemon (clipboard file truncation) | Adjacent issue | Adjacent issue | Duplicate: T1-NEW-01, T1-NEW-07. |
| QSB-012 (2014): qubes-vmm-xen (XSA-108) | Intact | Intact | none |
| QSB-013 (2015): qubes-gui-daemon, qubes-core-admin (clipboard timing attacks) | Incomplete | Incomplete | Tracker: T1-NEW-03. <br> Duplicate: T1-NEW-01. |
| QSB-014 (2015): qubes-core-agent-linux, qubes-linux-utils, qubes-core-admin-linux, qubes-core-agent-windows (file copy unpacking) | Regressed (Windows agent) | Regressed (Windows agent) | Gap: T2-07. <br> Tracker: T2-08, T2-09, T2-10. |
| QSB-015 (2015): qubes-vmm-xen (XSA-109) | Intact | Intact | none |
| QSB-016 (2015): qubes-vmm-xen (XSA-121, XSA-122) | Intact | Intact | none |
| QSB-017 (2015): qubes-linux-kernel, qubes-vmm-xen (XSA-120, XSA-124) | Adjacent issue | Adjacent issue | Tracker: T5-01. |
| QSB-018 (2015): qubes-vmm-xen (XSA-123) | Intact | Intact | none |
| QSB-019 (2015): qubes-antievilmaid (Anti Evil Maid LUKS header measurement) | Incomplete | Incomplete | Tracker: T4-CAND-002, T4-CAND-003. |
| QSB-020 (2015): qubes-core-admin-linux (os-prober removal and dom0 udev exclusions) | Adjacent issue | Adjacent issue | Tracker: T3-01. |
| QSB-021 (2015): qubes-antievilmaid (Anti Evil Maid encrypted root check) | Incomplete | Incomplete | Tracker: T4-CAND-002. |
| QSB-022 (2015): qubes-vmm-xen (XSA-148) | Intact | Intact | none |
| QSB-023 (2015): qubes-vmm-xen, qubes-core-vchan-xen, qubes-linux-kernel, qubes-core-libvirt (XSA-155, XSA-165, XSA-166) | Adjacent issue | Adjacent issue | Tracker: T5-03. <br> Duplicate: T5-04. |
| QSB-024 (2016): qubes-vmm-xen, qubes-core-admin (XSA-182) | Intact | Intact | none |
| QSB-025 (2016): qubes-vmm-xen (XSA-188) | Intact | Intact | none |
| QSB-026 (2016): qubes-gui-daemon (override-redirect flag desync) | Intact | Intact | Duplicate: T1-NEW-02. |
| QSB-027 (2016): qubes-vmm-xen (XSA-195) | Intact | Intact | none |
| QSB-028 (2016): Upstream Debian APT, Debian and Whonix templates (DSA-3733-1) | Upstream only | Upstream only | none |
| QSB-029 (2017): qubes-vmm-xen (XSA-29, XSA-212) | Intact | Intact | none |
| QSB-030 (2017): qubes-vmm-xen (XSA-213 to XSA-215) | Intact | Intact | none |
| QSB-031 (2017): qubes-vmm-xen, qubes-linux-kernel (XSA-216 to XSA-224) | Intact | Intact | none |
| QSB-032 (2017): qubes-vmm-xen, qubes-linux-kernel (XSA-226 to XSA-230) | Intact | Intact | none |
| QSB-033 (2017): qubes-vmm-xen (XSA-231 to XSA-234) | Intact | Intact | none |
| QSB-034 (2017): qubes-gui-daemon (XSA-237 to XSA-244) | Adjacent issue | Adjacent issue | Tracker: T1-NEW-05. |
| QSB-035 (2017): qubes-vmm-xen (XSA-236) | Intact | Intact | none |
| QSB-036 (2017): qubes-vmm-xen (XSA-246, XSA-247) | Adjacent issue | Adjacent issue | none. The open item was already tracked. |
| QSB-037 (2018): qubes-vmm-xen, qubes-core-admin (XSA-254) | Intact | Intact | none |
| QSB-038 (2018): qubes-core-qrexec, qubes-core-admin, qubes-core-admin-linux, qubes-core-agent-linux, qubes-linux-utils, qubes-core-agent-windows (qube name handling in qrexec) | Adjacent issue | Adjacent issue | Gap: T2-04. <br> Tracker: T2-06. |
| QSB-039 (2018): qubes-vmm-xen, qubes-gui-daemon (XSA-260) | Intact | Intact | none |
| QSB-040 (2018): qubes-vmm-xen (XSA-263) | Intact | Intact | none |
| QSB-041 (2018): qubes-vmm-xen (XSA-267) | Intact | Intact | none |
| QSB-042 (2018): qubes-linux-kernel (XSA-270) | Intact | Intact | none |
| QSB-043 (2018): qubes-vmm-xen, microcode_ctl, qubes-linux-kernel (XSA-273) | Incomplete | Incomplete | Tracker: T5-02. |
| QSB-044 (2018): qubes-vmm-xen (XSA-240, XSA-275, XSA-280) | Intact | Intact | none |
| QSB-045 (2018): qubes-core-admin, qubes-mgmt-salt (Salt management disposable) | Adjacent issue | Adjacent issue | none. The open item was already tracked. |
| QSB-046 (2019): Upstream Debian APT, qubes-mgmt-salt-dom0-update, qubes-desktop-linux-manager, qubes-manager (DSA-4371-1) | Upstream only | Upstream only | none |
| QSB-047 (2019): qubes-core-admin, qubes-manager (default disposable NetVM settings) | Intact | Intact | none |
| QSB-048 (2019): qubes-vmm-xen (XSA-285, XSA-287, XSA-288, XSA-292) | Intact | Intact | none |
| QSB-049 (2019): qubes-vmm-xen, microcode_ctl (XSA-297) | Intact | Intact | Tracker: T5-02. |
| QSB-050 (2019): qubes-core-admin-client, qubes-core-admin (template reinstall) | Incomplete | Incomplete | Gap: T3-05. |
| QSB-051 (2019): qubes-core-admin-client, qubes-core-admin (backup compression filter and paranoid restore) | Adjacent issue | Adjacent issue | Duplicate: T3-06. |
| QSB-052 (2019): qubes-vmm-xen (XSA-299, XSA-302) | Adjacent issue | Adjacent issue | Tracker: T5-01. |
| QSB-053 (2019): qubes-vmm-xen, microcode_ctl (XSA-305) | Intact | Intact | Tracker: T5-02. |
| QSB-054 (2019): qubes-vmm-xen (XSA-306) | Intact | Intact | Tracker: T5-01. |
| QSB-055 (2019): qubes-vmm-xen (XSA-310, XSA-311) | Intact | Intact | none |
| QSB-056 (2019): qubes-core-agent-linux, qubes-core-admin (anti-spoofing IP lists) | Incomplete | Incomplete | Tracker: T4-CAND-001, T4-CAND-004. |
| QSB-057 (2020): microcode_ctl, qubes-core-admin, qubes-vmm-xen (XSA-320) | Intact | Intact | none |
| QSB-058 (2020): qubes-vmm-xen (XSA-321) | Intact | Intact | none |
| QSB-059 (2020): qubes-vmm-xen (XSA-337, XSA-340, XSA-343) | Intact | Intact | Duplicate: T6-NEW-02, T6-NEW-07. |
| QSB-060 (2020): qubes-vmm-xen (XSA-345 to XSA-347) | Intact | Intact | none |
| QSB-061 (2020): qubes-vmm-xen (XSA-351) | Intact | Intact | none |
| QSB-062 (2020): qubes-vmm-xen (XSA-346, XSA-355) | Intact | Intact | none |
| QSB-063 (2020): qubes-vmm-xen, qubes-linux-kernel (XSA-115, XSA-325, XSA-350) | Intact | Intact | none |
| QSB-064 (2021): qubes-linux-kernel (XSA-365) | Intact | Intact | none |
| QSB-065 (2021): qubes-vmm-xen (XSA-321, XSA-366) | Not affected | Not affected | none |
| QSB-066 (2021): qubes-core-admin (libvirt XML templates and net.fake features) | Incomplete | Incomplete | none. The open item was already tracked. |
| QSB-067 (2021): qubes-core-admin-linux, qubes-mgmt-salt-dom0-update, qubes-core-admin-client (RPM package verification) | Adjacent issue | Incomplete | Tracker: T3-12. |
| QSB-068 (2021): xscreensaver (update_screen_layout out-of-bounds read) | Replaced | Replaced | none |
| QSB-069 (2021): qubes-vmm-xen, qubes-linux-kernel, microcode_ctl (XSA-373 to XSA-375, XSA-377) | Intact | Intact | none |
| QSB-070 (2021): qubes-vmm-xen, qubes-core-libvirt (XSA-378, XSA-379, XSA-382) | Adjacent issue | Adjacent issue | Tracker: T6-NEW-06. |
| QSB-071 (2021): qubes-app-linux-split-gpg (Split GPG option parsing) | Intact | Intact | none |
| QSB-072 (2021): qubes-gui-daemon (override-redirect flag, docking, subwindows) | Incomplete | Incomplete | Tracker: T1-NEW-08. <br> Duplicate: T1-NEW-02. |
| QSB-073 (2021): qubes-gui-daemon (override-redirect window moved off-screen) | Incomplete | Incomplete | Duplicate: T1-NEW-02. |
| QSB-074 (2021): qubes-vmm-xen (XSA-388, XSA-389) | Intact | Intact | none |
| QSB-075 (2022): qubes-vmm-xen, qubes-linux-kernel, qubes-vmm-xen-stubdom-linux (XSA-395) | Adjacent issue | Adjacent issue | Tracker: T6-NEW-08. <br> Duplicate: T6-NEW-02, T6-NEW-07. |
| QSB-076 (2022): microcode_ctl (INTEL-SA-00561, INTEL-SA-00589) | Upstream only | Upstream only | Tracker: T6-NEW-05. |
| QSB-077 (2022): qubes-vmm-xen, qubes-linux-kernel (XSA-398) | Intact | Intact | Tracker: T6-NEW-09. |
| QSB-078 (2022): qubes-linux-kernel, qubes-lvm2, qubes-core-admin-linux (XSA-396) | Adjacent issue | Adjacent issue | Tracker: T6-NEW-04. <br> Duplicate: T6-NEW-03. |
| QSB-079 (2022): qubes-vmm-xen, qubes-core-libvirt (XSA-399, XSA-400) | Adjacent issue | Adjacent issue | Tracker: T6-NEW-06. |
| QSB-080 (2022): qubes-vmm-xen (XSA-401, XSA-402) | Intact | Intact | none |
| QSB-081 (2022): qubes-vmm-xen, qubes-core-admin-linux (XSA-404) | Incomplete | Incomplete | Gap: T6-NEW-01. |
| QSB-082 (2022): qubes-linux-kernel, qubes-vmm-xen, qubes-core-libvirt (XSA-403, XSA-405) | Intact | Intact | none |
| QSB-083 (2022): qubes-vmm-xen, qubes-linux-kernel (XSA-407) | Intact | Intact | Tracker: T6-NEW-09. |
| QSB-084 (2022): qubes-app-linux-split-gpg (Split GPG file-descriptor options) | Intact | Intact | none |
| QSB-085 (2022): qubes-vmm-xen (XSA-115, XSA-414) | Intact | Intact | none |
| QSB-086 (2022): qubes-vmm-xen, qubes-linux-kernel (XSA-422) | Intact | Intact | none |
| QSB-087 (2022): qubes-core-qrexec, qubes-core-agent-windows (qrexec stderr and exit-code messages) | Incomplete | Incomplete | Gap: T2-02, T2-11. <br> Tracker: T2-12. |
| QSB-088 (2023): qubes-vmm-xen, qubes-vmm-xen-stubdom-linux (XSA-428, XSA-429) | Adjacent issue | Adjacent issue | Tracker: T6-NEW-09. |
| QSB-089 (2023): qubes-core-qrexec, qubes-core-agent-windows, qubes-core-vchan-xen, qubes-core-qubesdb (qrexec service trigger messages) | Adjacent issue | Adjacent issue | Gap: T2-19. <br> Tracker: T2-01, T2-14, T2-15, T2-20, T2-21, T2-22, T2-23. |
| QSB-090 (2023): qubes-vmm-xen, linux-firmware (XSA-433) | Adjacent issue | Adjacent issue | Tracker: T6-NEW-05. |
| QSB-091 (2023): qubes-windows-tools-cross (prebuilt Windows PV driver binaries) | Obsolete | Obsolete | Duplicate: T4-CAND-006. |
| QSB-092 (2023): qubes-linux-kernel (XSA-432) | Intact | Intact | none |
| QSB-093 (2023): qubes-vmm-xen, qubes-linux-kernel, microcode_ctl (XSA-434, XSA-435) | Adjacent issue | Adjacent issue | Tracker: T6-NEW-05. |
| QSB-094 (2023): qubes-vmm-xen (XSA-439) | Intact | Intact | none |
| QSB-095 (2023): qubes-vmm-xen (XSA-442) | Intact | Intact | none |
| QSB-096 (2023): qubes-vmm-xen (XSA-446) | Intact | Intact | none |
| QSB-097 (2023): microcode_ctl (INTEL-SA-00950, Reptar) | Upstream only | Upstream only | Tracker: T6-NEW-05. |
| QSB-098 (2023): dracut, qubes-linux-kernel, qubes-core-admin-linux (CPU microcode kernel options) | Upstream only | Upstream only | Tracker: T3-13. |
| QSB-099 (2024): qubes-core-qrexec (qrexec policy registration and admin) | Adjacent issue | Adjacent issue | Gap: T2-05. <br> Tracker: T2-03. <br> Duplicate: T2-24. |
| QSB-100 (2024): qubes-vmm-xen (XSA-449) | Intact | Intact | none |
| QSB-101 (2024): qubes-vmm-xen, microcode_ctl (XSA-452) | Intact | Intact | none |
| QSB-102 (2024): qubes-vmm-xen (XSA-455, XSA-456) | Intact | Intact | none |
| QSB-103 (2024): qubes-vmm-xen (XSA-458) | Incomplete | Incomplete | Duplicate: T7-01, T7-02. |
| QSB-104 (2024): qubes-gui-agent-linux, libwnck3 (key auto-repeat and HiDPI icons) | Incomplete | Incomplete | Tracker: T1-NEW-04. |
| QSB-105 (2024): qubes-core-admin-client (KDE decorations for stubdomains) | Adjacent issue | Adjacent issue | Tracker: T1-NEW-06. |
| QSB-106 (2024): qubes-vmm-xen (XSA-464) | Intact | Intact | none |
| QSB-107 (2025): qubes-vmm-xen, microcode_ctl (XSA-469) | Intact | Intact | none |
| QSB-108 (2025): qubes-vmm-xen, amd-ucode-firmware (XSA-471) | Intact | Intact | none |
| QSB-109 (2025): microcode_ctl (six INTEL-SA advisories) | Upstream only | Upstream only | none |
| QSB-110 (2026): qubes-vmm-xen (XSA-480) | Intact | Intact | none |
| QSB-111 (2026): qubes-xfce4-screensaver (screen locker bypass on display change) | Incomplete | Incomplete | none. The open item was already tracked. |
| QSB-112 (2026): qubes-vmm-xen (XSA-488) | Intact | Intact | none |
| QSB-113 (2026): qubes-vmm-xen (XSA-490) | Intact | Intact | none |
| QSB-114 (2026): microcode_ctl (INTEL-SA-01420) | Upstream only | Upstream only | none |
| QSB-115 (2026): qubes-vmm-xen (XSA-491) | Intact | Intact | none |
| QSB-116 (2026): qubes-vmm-xen (XSA-500, XSA-505 to XSA-507) | Incomplete | Incomplete | none. The open item was already tracked. |
| QSB-117 (2026): microcode_ctl (five INTEL-SA advisories) | Upstream only | Upstream only | none |
| QSB-118 (2026): qubes-core-admin-linux, qubes-linux-utils, qubes-core-agent-windows (file names in copy error messages) | Adjacent issue | Adjacent issue | Tracker: T2-13, T2-16. |
| QSB-119 (2026): qubes-core-agent-linux, qubes-core-qrexec, qubes-linux-utils, qubes-core-admin-linux (qvm-open-in-vm format string) | Incomplete | Incomplete | Tracker: T2-17, T2-18. |
| QSB-120 (2026): qubes-app-u2f (CTAP proxy) | Adjacent issue | Adjacent issue | Duplicate: T4-CAND-005. |
| QSB-121 (2026): qubes-vmm-xen (XSA-523) | Intact | Intact | none |
| QSB-122 (2026): qubes-core-admin-linux, qubes-mgmt-salt-dom0-update, qubes-desktop-linux-manager (Debian APT update mitigation, DSA 6607-1) | Incomplete | Incomplete | Tracker: T3-14, T3-15. |
| QSB-123 (2026): qubes-vmm-xen (XSA-524, XSA-525) | Adjacent issue | Adjacent issue | Tracker: T7-04. |
| QSB-124 (2026): qubes-app-linux-split-gpg2 (split-gpg2 command filtering) | Intact | Intact | none |
| QSB-125 (2026): qubes-vmm-xen (XSA-535) | Intact | Intact | none |
| QSB-126 (2026): qubes-vmm-xen (XSA-543) | Missing, tracked | Intact | none. The open item was already tracked. |
| QSB-127 (2026): qubes-gui-daemon (clipboard injection and timestamps) | Incomplete | Incomplete | Duplicate: T1-NEW-01, T1-NEW-07. |
| QSB-128 (2026): qubes-gui-daemon (colored frame bypass for mismatched image size) | Adjacent issue | Adjacent issue | Tracker: T1-NEW-05. |
| QSB-129 (2026): qubes-linux-kernel, qubes-vmm-xen-stubdom-linux (XSA-544, XSA-546) | Intact | Intact | Refuted: T7-03. |
| QSB-130 (2026): qubes-vmm-xen (XSA-537, XSA-538) | Missing, tracked | Intact | none. The open item was already tracked. |
| QSB-131 (2026): qubes-vmm-xen (XSA-552) | Missing, tracked | Intact | Duplicate: T7-05. |
| QSB-132 (2026): qubes-gui-daemon (override-redirect state for minimized windows) | Adjacent issue | Adjacent issue | Tracker: T1-NEW-08. |
| QSB-133 (2026): qubes-vmm-xen (XSA-553) | Missing, tracked | Intact | Duplicate: T7-05. |
| QSB-134 (2026): qubes-gui-daemon (keystroke leak to unfocused qubes) | Incomplete | Incomplete | Tracker: T1-NEW-03. |

</details>

## 5. Models used and disclosure

<details><summary>Models used</summary>

| Step | Models |
|---|---|
| Audit tracks, which found the 63 leads | Gemini 4 Neon, Gemini 4 Carbon, GPT 6.3 Astra |
| Hostile verification of the 63 leads | Gemini 4 Neon, Gemini 4 Carbon |
| Prose of this page | Claude Sonnet 5.5 (Claude Sonnet 5.6 ran only the initial setup turn before HTTP 503 fallback) |
| Review of this page against the sources | Gemini 4 Neon |

</details>

[i10478]: https://github.com/QubesOS/qubes-issues/issues/10478
[i11131]: https://github.com/QubesOS/qubes-issues/issues/11131
[i11317]: https://github.com/QubesOS/qubes-issues/issues/11317
[i11327]: https://github.com/QubesOS/qubes-issues/issues/11327
[i11439]: https://github.com/QubesOS/qubes-issues/issues/11439
[i11497]: https://github.com/QubesOS/qubes-issues/issues/11497
[i11502]: https://github.com/QubesOS/qubes-issues/issues/11502
[i11513]: https://github.com/QubesOS/qubes-issues/issues/11513
[i11537]: https://github.com/QubesOS/qubes-issues/issues/11537
[i11538]: https://github.com/QubesOS/qubes-issues/issues/11538
[i4705]: https://github.com/QubesOS/qubes-issues/issues/4705
[q277]: https://github.com/QubesOS/qubes-core-qrexec/pull/277
[q278]: https://github.com/QubesOS/qubes-core-qrexec/pull/278
[u44]: https://github.com/QubesOS/qubes-app-u2f/pull/44
[v229]: https://github.com/QubesOS/qubes-vmm-xen/pull/229
[w34]: https://github.com/QubesOS/qubes-core-admin-addon-whonix/pull/34

Written with AI assistance: models ran the audit and verification, Claude Sonnet 5.5 drafted this page, Gemini 4 Neon reviewed it against the sources, and a script checked every count, ID, tag, year and status.

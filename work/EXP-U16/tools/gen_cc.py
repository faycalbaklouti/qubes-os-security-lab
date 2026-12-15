#!/usr/bin/env python3
import hashlib
import os
import re
import subprocess
import sys

SRC = sys.argv[1]
OUT = sys.argv[2]

REPOS = [
    ("QubesOS/qubes-vmm-xen", "release4.3", "qubes-vmm-xen-release4.3", "xen"),
    ("QubesOS/qubes-vmm-xen", "main", "qubes-vmm-xen-main", "xen"),
    ("QubesOS/qubes-vmm-xen-stubdom-linux", "release4.3", "qubes-vmm-xen-stubdom-linux-release4.3", "stubdom"),
    ("QubesOS/qubes-vmm-xen-stubdom-linux", "main", "qubes-vmm-xen-stubdom-linux-main", "stubdom"),
    ("QubesOS/qubes-linux-kernel", "stable-6.18", "qubes-linux-kernel-stable-6.18", "kernel"),
    ("QubesOS/qubes-linux-kernel", "main", "qubes-linux-kernel-main", "kernel"),
]

XSA_SAME = "same +/- lines as the upstream advisory patch (evidence/xsa-backport-fidelity.txt)"

XEN_BY_NAME_WITHOUT_NUMBER = {
    "EFI-early-Add-noexit-to-inhibit-calling-ExitBootServ.patch": ("clean", "boot-time EFI option, only the admin's EFI command line reaches it"),
    "efi-Ensure-incorrectly-typed-runtime-services-get-ma.patch": ("clean", "boot-time EFI memory-map handling; input is firmware"),
    "Add-xen.cfg-options-for-mapbs-and-noexitboot.patch": ("clean", "two boolean options from the admin's xen.cfg"),
    "xen.efi.build.patch": ("clean", "linker flags only"),
    "xen-list-add-LIST_HEAD_RO_AFTER_INIT.patch": ("clean", "one macro"),
    "x86-mm-add-API-for-marking-only-part-of-a-MMIO-page-.patch": ("finding-02 + tracker C-01", "sub-page r/o MMIO backport: HVM writes are never emulated on AMD (svm.c passes gla=~0, finding-02); missing `+ offset` on Intel (C-01). Opt-in `dbgp=xhci,share=yes`"),
    "drivers-char-Use-sub-page-ro-API-to-make-just-xhci-d.patch": ("see 0301", "only caller of the 0301 API; falls back to whole-device r/o when registration fails"),
    "x86-time-do-not-kill-calibration-timer-on-suspend.patch": ("clean", "upstream backport, `kill_timer` -> `stop_timer`"),
    "x86-time-use-native-TSC-scaling-factors-when-TSC-is-.patch": ("clean", "upstream backport; per-CPU scale only when the guest TSC is native"),
    "drivers-char-add-timeout-for-XHCI-console-cable.patch": ("clean", "bounds a boot-time busy wait to about 1 s"),
    "drivers-char-Add-several-newer-PCI-IDs-for-Intel-LPS.patch": ("clean", "PCI ID table entries only"),
    "xsa515.patch": ("clean", XSA_SAME + " (only the trailing signature line differs)"),
    "xsa523-1.patch": ("clean", XSA_SAME),
    "xsa523-2.patch": ("clean", XSA_SAME),
    "gnttab-complete-checking-in-gnttab_copy_buf_valid.patch": ("clean", "XSA-523 part 1, " + XSA_SAME),
    "gnttab-move-only-local-domain-may-copy-by-frame-chec.patch": ("clean", "XSA-523 part 2, " + XSA_SAME),
    "AMD-IOMMU-allocate-at-least-one-spare-device-table-e.patch": ("clean", "XSA-524, same +/- lines as the current xsa524.patch"),
    "x86-spec-ctrl-Rename-tsa_calculations.patch": ("clean", "XSA-525, same +/- lines as xsa525-4.19-1"),
    "x86-spec-ctrl-Extend-TSA-SQ-L1-mitigations-to-Zen5-C.patch": ("clean", "XSA-525, same +/- lines as xsa525-4.19-2"),
    "x86-spec-ctrl-Mitigate-the-new-TSA-Fill-variant.patch": ("clean", "XSA-525, same +/- lines as xsa525-4.19-3"),
    "xsa535-1.patch": ("clean", XSA_SAME),
    "xsa535-2.patch": ("clean", XSA_SAME),
    "xsa535-3.patch": ("clean", XSA_SAME),
    "xsa543.patch": ("clean", XSA_SAME),
    "libxl-create-writable-error-xenstore-dir.patch": ("clean", "creates `error/` in the guest's own home with the same `rwperm` as `data/`; xenstored quota applies"),
    "libxl-do-not-wait-for-backend-on-PCI-remove-when-bac.patch": ("clean", "reads pciback `state`, written only by dom0's backend"),
    "libvchan-use-xengntshr_unshare-instead-of-munmap-dir.patch": ("clean", "on Linux `xengntshr_unshare()` is the same `munmap()` of the same length and does not dereference the handle"),
    "x86-time-Don-t-use-EFI-s-GetTime-call-by-default.patch": ("clean", "compiles out the EFI GetTime call"),
    "libxl-automatically-enable-gfx_passthru-if-IGD-is-as.patch": ("clean", "auto-enables gfx_passthru for an assigned IGD, so every IGD passthrough qube reaches the 1017 code (tracker 08-LOW item 6)"),
    "autoconf-fix-handling-absolute-PYTHON-path.patch": ("clean", "build only"),
    "libxl-do-not-require-filling-backend_domid-to-remove.patch": ("clean", "backend path read from the dom0-only `/libxl/` tree"),
    "libxl-add-pcidevs-to-stubdomain-earlier.patch": ("clean", "seize/assignable checks and reset still run once, on the stubdom attach, for the same device list"),
    "vchan-socket-proxy-add-reconnect-marker-support.patch": ("clean", "marker scan of stubdom output only lets a stubdom drop its own QMP connection; memmove sizes stay within BUFSIZE; QMP JSON never contains a raw 0x01"),
    "tools-libxl-enable-in-band-reconnect-marker-for-stub.patch": ("clean", "argv sized 7 for 6 arguments plus NULL"),
    "libxl-Add-a-utility-function-for-domain-resume.patch": ("clean", "refactor"),
    "libxl-Properly-suspend-stubdomains.patch": ("clean", "stubdom id from guest-read-only `image/device-model-domid`; a stubdom that never suspends hits the 60 s timeout of its own qube"),
    "libxl-Fix-race-condition-in-domain-suspension.patch": ("clean", "rechecks the guest before declaring a timeout; both paths stop `pvcontrol`"),
    "libxl-Add-additional-domain-suspend-resume-logs.patch": ("clean", "log lines only"),
    "libxl-workaround-for-Windows-PV-drivers-removing-con.patch": ("clean", "recreates `control/shutdown` owned by the same guest; dom0 bypasses node permissions"),
    "libxl-check-control-feature-before-issuing-pvcontrol.patch": ("clean", "guest-written `control/feature-*` can only make libxl refuse a request to that same guest"),
    "tools-kdd-mute-spurious-gcc-warning.patch": ("clean", "pragma only"),
    "libxl-do-not-start-qemu-in-dom0-just-for-extra-conso.patch": ("clean", "removes a forced dom0 QEMU (less dom0 attack surface)"),
    "libxl-Allow-stubdomain-to-control-interupts-of-PCI-d.patch": ("clean", "pciback `allow_interrupt_control` for the stubdom that already proxies the device's config space"),
    "Validate-EFI-memory-descriptors.patch": ("clean", "boot-time firmware input; rejects misaligned and overflowing descriptors"),
    "x86-mm-make-code-robust-to-future-PAT-changes.patch": ("clean", "compile-time assertions only"),
    "Drop-ELF-notes-from-non-EFI-binary-too.patch": ("clean", "linker script"),
    "xenpm-Factor-out-a-non-fatal-cpuid_parse-variant.patch": ("clean", "dom0 tool argument parsing"),
    "x86-idle-Get-PC-8.10-counters-for-Tiger-and-Alder-La.patch": ("clean", "CPU model list"),
    "x86-ACPI-Ignore-entries-marked-as-unusable-when-pars.patch": ("clean", "boot-time MADT parsing"),
    "x86-msr-Allow-hardware-domain-to-read-package-C-stat.patch": ("clean", "reads only for the hardware domain on single-socket Intel (`is_hardware_domain(currd)`, `nr_sockets > 1` check)"),
    "x86-mwait-idle-Use-ACPI-for-CPUs-without-hardcoded-C.patch": ("clean (opt-in, notes)", "off unless `mwait-idle-acpi`; data from dom0 `set_cx_pminfo`. Notes: a failed probe leaks the new state table on each call; on a CPU without ARAT the runtime path would call `__init hpet_broadcast_init()` (CPUs that reach it have ARAT)"),
    "libxl_pci-Pass-power_mgmt-via-QMP.patch": ("clean", "adds a bool QMP property"),
    "python-avoid-conflicting-_FORTIFY_SOURCE-values.patch": ("clean", "build only"),
    "libxl-extend-IGD-check.patch": ("clean", "class 0x0380 treated as display"),
    "libxl-Skip-missing-legacy-IRQ.patch": ("clean", "range check on a sysfs value"),
    "libxl-do-not-consider-IGD-VF-a-VGA-passthru.patch": ("clean", "skips VFs"),
    "Do-not-access-network-during-the-build.patch": ("clean", "build only"),
    "hotplug-store-block-params-for-cleanup.patch": ("clean (nit)", "params come from dom0-written backend nodes; `/run/xen-hotplug/*` files are never removed but are keyed by backend path, and domids are not reused (1011)"),
    "libxl-do-not-start-dom0-qemu-when-not-needed.patch": ("clean", "backend type mapping"),
    "libxl-do-not-start-qemu-in-dom0-if-possible.patch": ("clean", "console count for stubdoms"),
    "systemd-enable-xenconsoled-logging-by-default.patch": ("tracker 60-MEDIUM", "guest console logging with timestamps; dom0 disk growth already filed. Re-measured live here: 3.44 MB/s from one qube (evidence/live-perf2bm)"),
    "hotplug-trigger-udev-event-on-block-attach-detach.patch": ("clean", "`udevadm trigger` on dom0-configured device paths"),
    "libxl-use-EHCI-for-providing-tablet-USB-device.patch": ("clean", "device name from dom0 config"),
    "libxl-allow-kernel-cmdline-without-kernel-if-stubdom.patch": ("clean", "validation relaxed only with a stubdom"),
    "libxl-Force-emulating-readonly-disks-as-SCSI.patch": ("clean", "device model choice"),
    "tools-xenconsole-replace-ESC-char-on-xenconsole-outp.patch": ("tracker C-04 + 08-LOW", "`-e` fall-through and UTF-8 C1 pass-through already filed; re-confirmed live on bare metal here (evidence/live-perf2bm). Related user report qubes-issues#9823 (different symptom)"),
    "libxl-disable-vkb-by-default.patch": ("clean", "hardening"),
    "Always-allocate-domid-sequentially-and-do-not-reuse-.patch": ("release4.3: tracker (#226); main: clean", "release4.3 returns inside `do_domctl()` with the domctl lock held (already filed); main rewrites 4.22 `domid_alloc()` and returns before `spin_lock(&domid_lock)`"),
    "libxl-add-qubes-gui-graphics.patch": ("clean", "`-display qubes-gui,domid=%u,log-level=%i`, numbers only"),
    "Additional-support-in-ACPI-builder-to-support-SLIC-a.patch": ("clean", "runs in the guest's own hvmloader on admin-supplied tables; fixed-size copies"),
    "libxl-conditionally-allow-PCI-passthrough-on-PV-with.patch": ("clean (opt-in)", "only with `qubes.enable_insecure_pv_passthrough` on dom0's cmdline; the `/proc/cmdline` parse fails closed"),
    "gnttab-disable-grant-tables-v2-by-default.patch": ("clean", "hardening"),
    "cpufreq-enable-HWP-by-default.patch": ("clean", "default change"),
    "Fix-IGD-passthrough-with-linux-stubdomain.patch": ("tracker 08-LOW item 6", "unchecked `fread()` of the IGD ASLS register already filed; otherwise grants legacy VGA ranges, only for IGD passthrough"),
    "x86-Use-Linux-s-PAT.patch": ("clean (design)", "PAT layout change guarded by 0621's build assertions"),
    "xen-tools-qubes-vm.patch": ("clean", "build subset for VM packages"),
    "Do-not-build-stuff-irrelevant-for-VM.patch": ("clean", "build subset for VM packages"),
    "Define-build-dates-time-based-on-SOURCE_DATE_EPOCH.patch": ("clean", "reproducible build"),
    "docs-rename-DATE-to-PANDOC_REL_DATE-and-allow-to-spe.patch": ("clean", "reproducible build"),
    "docs-xen-headers-use-alphabetical-sorting-for-incont.patch": ("clean", "reproducible build"),
    "Strip-build-path-directories-in-tools-xen-and-xen-ar.patch": ("clean", "reproducible build"),
    "hypercall-XENMEM_get_mfn_from_pfn.patch": ("tracker C-02 / 08-LOW", "hardware-domain-only lock leaks already filed; dead code on main now that the stubdom dropped xengt"),
    "patch-gvt-hvmloader.patch.patch": ("clean", "the guest's own firmware"),
    "libxl-Add-partially-Intel-GVT-g-support-xengt-device.patch": ("clean", "writes only to a root-owned sysfs path that exists only with a GVT-g kernel"),
}
XEN_OTHER = {
    "config": ("clean", "PV32, PV_LINEAR_PT, SHADOW_PAGING, MEM_SHARING, MEM_PAGING, ARGO, HVM_FEP, KEXEC, LIVEPATCH off; XENOPROF on (tracker P1-03)"),
    "xen.spec.in": ("release4.3: clean; main: finding-01", "every Patch line is applied in order; main lacks XSA-524/525/535/543"),
    "xen.logrotate": ("tracker 60-MEDIUM", "no `size`/`maxsize`, weekly rotation"),
}

STUB = {
    "Makefile": ("clean", "build"),
    "Makefile.builder": ("clean", "build"),
    "Makefile.stubdom": ("clean", "build; QEMU runs with `-sandbox on,...,spawn=deny` (rootfs/init), so 0011's rules are live"),
    "Makefile.vars": ("clean (note)", "release4.3: QEMU 9.0.2, Linux 6.6.44; main: QEMU 11.1.3, Linux 6.18.62. XSA-544 does not reach the stubdom kernel (frontends only, evidence/stubdom-xsa544.txt)"),
    "busybox/patches/busybox-1.31.1-stime-fix.patch": ("clean", "build"),
    "helpers/Makefile": ("clean", "build"),
    "helpers/add-fd.c": ("clean", "arguments come from /init; SCM_RIGHTS send; read buffer bounded and NUL-terminated"),
    "helpers/qusb.sh": ("clean", "numeric MAJOR/MINOR from the kernel's mdev environment"),
    "helpers/vchan-socket-proxy.c": ("clean", "Xen 4.19.6 + 0609 with a stricter `strtol`/`errno` marker parse"),
    "linux/config/05-base": ("clean", "stubdom kernel config"),
    "linux/config/10-xen": ("clean", "PV frontends only (netfront, blkfront, pcifront, hvc); no backends"),
    "linux/config/20-qemu": ("clean", "stubdom kernel config"),
    "linux/config/30-boot-img": ("clean", "stubdom kernel config"),
    "linux/config/40-mem": ("clean", "stubdom kernel config"),
    "linux/config/50-full": ("clean", "stubdom kernel config"),
    "linux/patches/0001-tty-hvc-setup-hvc-consoles-in-RAW-mode-by-default.patch": ("clean", "termios defaults"),
    "linux/patches/0001-x86-CPU-AMD-fix-booting-on-Xen-PV-domU.patch": ("clean", "skips an MMIO read in a PV domU"),
    "linux/patches/pci_op-cleanup.patch": ("clean", "pcifront/pciback error-code mapping"),
    "pulseaudio/patches/pulseaudio-minimal-vchan-sink.patch": ("clean", "build"),
    "qemu/patches/0001-hw-xen-detect-when-running-inside-stubdomain.patch": ("clean", "reads `image/device-model-domid`"),
    "qemu/patches/0002-xen-fix-stubdom-PCI-addr.patch": ("clean", "reads the stubdom's own frontend node and pciback's dev-N/vdev-N; a bad value only hurts that stubdom"),
    "qemu/patches/0003-xen-mapcache-Keep-released-DMA-mappings-cached.patch": ("clean", "upstream QEMU patch; kept entries are unlocked, so IOREQ_TYPE_INVALIDATE still unmaps them on balloon"),
    "qemu/patches/0004-QubesGUI-display-options.patch": ("tracker LXV-05 / 38-MEDIUM", "surface grant leak (release4.3 gui-agent 397b35c) and `xen_refs` leak (main 766724f) already filed; guest can only exhaust its own stubdom"),
    "qemu/patches/0005-hw-xen-xen_pt-Save-back-data-only-for-declared-regis.patch": ("excluded (#11403)", "already filed"),
    "qemu/patches/0006-Do-not-access-dev-mem-in-MSI-X-PCI-passthrough-on-Xe.patch": ("clean", "affects only what the guest sees of its own device"),
    "qemu/patches/0007-Conditionally-disable-MSI-X-cap.patch": ("clean", "hides MSI-X without XENFEAT_dm_msix_all_writes"),
    "qemu/patches/0008-xen-round-pci-region-sizes.patch": ("clean", "BAR sizes rounded up to whole pages"),
    "qemu/patches/0009-Disable-NIC-option-ROM.patch": ("clean", "drops option ROMs"),
    "qemu/patches/0011-Additional-seccomp-filters.patch": ("clean", "more denylist entries; active because /init passes `-sandbox on`"),
    "qemu/patches/0012-Register-ich6-ich9-soundhw.patch": ("clean", "audio model table sized for the extra entries"),
    "qemu/patches/0013-pc_piix-suppress-vmdesc.patch": ("clean", "migration stream detail"),
    "qemu/patches/0014-pc_piix-init-fw_cfg.patch": ("clean", "fw_cfg for the guest, inside its own stubdom"),
    "qemu/patches/0016-IGD-fix-undefined-behaviour.patch": ("tracker (audit/phase2/stubdom-virt.md)", "`memory_region_unref()` on a failed ROM read already filed"),
    "qemu/patches/0017-IGD-improve-legacy-vbios-handling.patch": ("tracker QSTUB-08 (30-MEDIUM)", "`MAP_ANONYMOUS` fallback copies zeros, already filed; qubes-issues#9613's log shows the fallback firing"),
    "qemu/patches/0018-IGD-move-enabling-opregion-access-to-libxl.patch": ("clean", "permission grant moved to libxl (1017)"),
    "qemu/patches/0019-pc-bios-ignore-prebuilt-binaries.patch": ("clean", "drops prebuilt ROMs; rootfs/gen installs built ones"),
    "qemu/patches/0020-Add-stubdom-xengt-support.patch": ("clean", "reserves devfn 0x10 for vGT"),
    "qemu/patches/0021-hw-xen-consider-PCI_CLASS_DISPLAY_OTHER-for-IGD-too.patch": ("clean", "class check"),
    "qemu/patches/power_mgmt.patch": ("clean", "opt-in per device; PM control bits passed through only with power_mgmt"),
    "qemu/patches/seabios-python3.patch": ("clean", "build"),
    "qemu/patches/seabios-svgamodes-Add-all-HD-and-QXGA-resolutions.patch": ("clean", "static mode table"),
    "rootfs/gen": ("clean", "build; qubes.VMShell stays commented out"),
    "rootfs/init": ("clean", "dm-argv from dom0-written `/vm/<uuid>/image`; QEMU under `-sandbox`; debug shell only on the dom0-owned console"),
    "rootfs/qemu-ifdown": ("clean", "only unbinds the stubdom's own vif"),
    "rootfs/qemu-ifup": ("clean", "bridge setup"),
    "rootfs/qubes.SetAudioVM": ("clean", "numeric test under `set -e`; argument quoted"),
    "rootfs/qubes.VMShell": ("clean", "not installed (rootfs/gen)"),
    "rpm_spec/xen-hvm-stubdom-linux.spec.in": ("clean", "packaging"),
}

KERNEL = {
    "0001-PCI-add-a-reset-quirk-for-Intel-I219LM-ethernet-adap.patch": ("clean", "FLR quirk; dom0 device setup"),
    "0001-Revert-e1000e-change-k1-configuration-on-MTP-and-lat.patch": ("clean", "driver behaviour revert"),
    "0001-amdgpu-timeout.patch": ("clean", "timeout value"),
    "0001-asus-wmi-without-pci-hotplug.patch": ("clean", "build without HOTPLUG_PCI"),
    "0001-rust-fixup.patch": ("clean", "build"),
    "0001-sound-Disable-SG-buffer.patch": ("clean", "Kconfig default"),
    "0001-xen-xenbus-check-otherend_id-only-after-it-has-been-.patch": ("clean", "compares backend-id only once otherend is set"),
    "0001-xen-xenbus-log-more-information-when-device-state-go.patch": ("clean", "log line"),
    "0001-xenbus-add-xenbus_device-parameter-to-xenbus_read_dr.patch": ("clean", "upstream API change backport"),
    "0002-mce-hide-EBUSY-initialization-error-on-Xen.patch": ("clean", "log suppression"),
    "0002-xen-xenbus-better-handle-backend-crash.patch": ("clean", "reads the frontend's own `state` and `backend-id`, which the backend cannot write"),
    "0003-Log-error-code-of-EVTCHNOP_bind_pirq-failure.patch": ("clean", "log line"),
    "0004-pvops-respect-removable-xenstore-flag-for-block-devi.patch": ("clean", "UI hint from the backend of a disk the user chose to attach"),
    "0006-block-add-no_part_scan-module-parameter.patch": ("clean", "root-only hardening knob"),
    "0013-xen-pcifront-pciback-Update-pciif.h-with-err-and-res.patch": ("clean", "error-code mapping"),
    "xen-events-Add-wakeup-support-to-xen-pirq.patch": ("clean", "irq_chip flags"),
    "xen-pciback-pm-suspend.patch": ("clean", "root-only sysfs knobs, opt-in per device; list walk under `pcistub_devices_lock`, output bounded by PAGE_SIZE"),
    "xen-pm-use-suspend.patch": ("clean", "opt-in boot parameter"),
    "xsa544-linux-1.patch": ("clean", XSA_SAME),
    "xsa544-linux-2.patch": ("clean", XSA_SAME),
    "xsa546-linux.patch": ("clean", XSA_SAME),
    "Makefile": ("clean", "build"),
    "Makefile.builder": ("clean", "build"),
    "config-base": ("clean (note)", "Xen backends as modules; hardening options reviewed. KEXEC_FILE=y stays although config-qubes unsets KEXEC (root inside a VM only)"),
    "config-qubes": ("clean", "INIT_ON_ALLOC/FREE, no KEXEC/HIBERNATION/PROC_KCORE, LEGACY_VSYSCALL_NONE, IO_STRICT_DEVMEM, no HOTPLUG_PCI"),
    "config-qubes-minimal": ("clean", "kernel config"),
    "config-rust": ("clean", "kernel config"),
    "kernel.spec.in": ("clean (note)", "all patches applied by %autopatch; XSA-545/547 not applied, matching Qubes' 'No' verdicts (tracker WORKAROUNDS.md)"),
    "mod-sign.sh": ("clean", "build"),
}


def sha256(path):
    with open(path, "rb") as f:
        return hashlib.sha256(f.read()).hexdigest()


def audited_files(root, kind):
    files = []
    for dirpath, dirnames, filenames in os.walk(root):
        dirnames[:] = [d for d in dirnames if d != ".git" and not (kind == "stubdom" and d in ("qrexec", "usbproxy", "gui-agent"))]
        for fn in filenames:
            rel = os.path.relpath(os.path.join(dirpath, fn), root)
            if kind == "xen" and (fn.endswith(".patch") or fn in XEN_OTHER):
                files.append(rel)
            elif kind == "stubdom" and rel in STUB:
                files.append(rel)
            elif kind == "kernel" and (fn.endswith(".patch") or fn in KERNEL) and "/" not in rel:
                files.append(rel)
    return sorted(files)


def verdict(kind, rel):
    if kind == "xen":
        if rel in XEN_OTHER:
            return XEN_OTHER[rel]
        return XEN_BY_NAME_WITHOUT_NUMBER.get(re.sub(r"^\d{4}-", "", rel))
    if kind == "stubdom":
        return STUB.get(rel)
    return KERNEL.get(rel)


def main():
    out = []
    out.append("# EXP-U16 covered-clean: every audited downstream file, with its sha256 at the audited head\n")
    out.append("Each row is one file as it exists at the head named in the section title (checked against `git ls-remote` on 12 Dec 2026, 23:17 UTC). `clean` means read line by line against the Qubes threat model with no defect found; the reason names the guard or the fact that settles it. Rows marked `tracker ...` or `excluded` are defects that were already filed before this lane and are not repeated here. Submodules (`qrexec`, `usbproxy`, `gui-agent`) are separate repositories; only their pinned commits are listed.\n")
    missing = []
    for repo, branch, d, kind in REPOS:
        root = os.path.join(SRC, d)
        head = subprocess.run(["git", "-C", root, "rev-parse", "HEAD"], capture_output=True, text=True).stdout.strip()
        files = audited_files(root, kind)
        out.append(f"\n## {repo} `{branch}` at `{head}` ({len(files)} files)\n")
        out.append("| File | sha256 | Verdict | Why |")
        out.append("|---|---|---|---|")
        for rel in files:
            v = verdict(kind, rel)
            if v is None:
                missing.append(f"{d}/{rel}")
                continue
            out.append(f"| `{rel}` | `{sha256(os.path.join(root, rel))}` | {v[0]} | {v[1]} |")
        if kind == "stubdom":
            subs = subprocess.run(["git", "-C", root, "ls-tree", "-r", "HEAD"], capture_output=True, text=True).stdout
            for line in subs.splitlines():
                if " commit " in line:
                    _, _, rest = line.partition(" commit ")
                    sha, _, path = rest.partition("\t")
                    note = {"qemu/gui-agent": "tracker LXV-05 / 38-MEDIUM (surface data and `xen_refs` leaks)",
                            "pulseaudio/gui-agent": "vchan sink source; separate repo, not audited here",
                            "qrexec": "separate repo (qubes-core-qrexec), not audited here",
                            "usbproxy": "separate repo (qubes-app-linux-usb-proxy), not audited here"}.get(path, "")
                    out.append(f"| `{path}` (submodule) | commit `{sha}` | pinned | {note} |")
    if missing:
        print("UNMAPPED FILES:\n" + "\n".join(missing), file=sys.stderr)
        sys.exit(1)
    with open(OUT, "w") as f:
        f.write("\n".join(out) + "\n")
    print(f"wrote {OUT}")


main()

"""Classification rules for the Xen per-file wave (first match wins).

Classes: G (an HVM or PVH qube, a PV stub domain or a driver domain with
passthrough reaches it under Qubes defaults), D0 (only dom0, the toolstack or
hardware events reach it), BOOT (boot, firmware tables, early init).
A file is G when a path a guest triggers (a hypercall, an MSR or control
register access, an emulated access) runs its code on data or state the
guest controls. A check that a guest reaches but that refuses the call
before reading any guest data (an XSM_PRIV check), or returns at once
because Qubes never sets the feature up, leaves the code behind it in its
own class. Headers that no rule names take the highest class of the compile
units that use their inline functions.
"""
import re

HYP_RULES = [
    # build inputs that are not C functions of the image
    (r"xen/include/hypercall-defs\.c", "G", "hypercall",
     "hypercall table source; scripts/gen_hypercall.awk turns it into the per-guest-type dispatch tables "
     "(which hypercalls HVM, PVH and PV64 callers may make, with how many arguments)"),
    (r"xen/arch/x86/(xen\.lds|boot/build32\.lds)\.S", "BOOT", "boot", "linker script: image layout, no code"),
    (r"xen/arch/x86/asm-macros\.S", "BOOT", "boot", "preprocessed into asm-macros.h (assembler macros used by entry code)"),
    (r"xen/arch/x86/efi/relocs-(dummy|empty)\.S", "BOOT", "boot", "EFI relocation placeholder for the intermediate links"),

    # exceptions inside guest-facing directories
    (r"xen/arch/x86/(hvm|pv)/dom0_build\.c", "BOOT", "boot", "builds dom0 at boot (Qubes dom0 is PV)"),
    (r"xen/arch/x86/hvm/quirks\.c", "BOOT", "boot", "DMI-based HVM quirks set at boot"),
    (r"xen/arch/x86/hvm/save\.c", "D0", "d0",
     "HVM context save/restore records: XEN_DOMCTL_gethvmcontext/sethvmcontext from the toolstack (XSM_PRIV)"),
    (r"xen/arch/x86/(hvm/)?(monitor|vm_event)\.c|xen/common/(monitor|vm_event)\.c|"
     r"xen/arch/x86/include/asm/(monitor|vm_event)\.h|xen/include/xen/(monitor|vm_event)\.h", "D0", "d0",
     "vm_event and monitor rings: set up by a dom0 introspection agent through domctl (XSM_PRIV); "
     "no ring and no monitor is set up in Qubes, so the checks HVM exits reach (monitored_msr(), "
     "vm_event_is_enabled()) return at once"),
    (r"xen/arch/x86/pv/(dom0_build)\.c", "BOOT", "boot", "builds the PV dom0 at boot"),
    (r"xen/arch/x86/ioport_emulate\.c", "D0", "d0", "I/O port emulation quirks for a PV domain with port access (dom0)"),

    # XSM
    (r"xen/xsm/.*|xen/include/xsm/.*", "G", "xsm",
     "XSM hooks; with XSM off the dummy policy in dummy.h decides which domain may make each call"),

    # grant tables
    (r"xen/common/(compat/)?grant_table\.c|xen/arch/x86/(hvm|pv)/grant_table\.c|"
     r"xen/arch/x86/include/asm/grant_table\.h|xen/include/xen/grant_table\.h", "G", "gnttab",
     "grant table hypercalls, mapping and copy paths, used by every qube and by its backends"),

    # event channels
    (r"xen/common/event_(channel|2l|fifo)\.c|xen/common/event_channel\.h|xen/include/xen/event\.h|"
     r"xen/arch/x86/include/asm/event\.h", "G", "evtchn",
     "event channel hypercalls and the 2-level and FIFO ABIs, used by every qube"),

    # ioreq servers and dm_op
    (r"xen/common/(ioreq|dm)\.c|xen/arch/x86/hvm/(ioreq|dm)\.c|xen/include/xen/ioreq\.h|"
     r"xen/arch/x86/include/asm/hvm/ioreq\.h", "G", "ioreq",
     "ioreq servers and dm_op: the stub domain of an HVM qube drives them for its target (XSM_DM_PRIV); "
     "emulation requests carry guest-controlled data"),

    # passthrough, IOMMU, interrupts of assigned devices
    (r"xen/drivers/vpci/.*|xen/include/xen/vpci\.h", "D0", "d0",
     "vPCI: only a PVH dom0 uses it; Qubes dom0 is PV and HVM qubes run without XEN_X86_EMU_VPCI"),
    (r"xen/drivers/pci/physdev\.c", "D0", "d0", "PHYSDEVOP_pci_device_add/remove and reset: dom0 only"),
    (r"xen/drivers/passthrough/.*|xen/drivers/pci/pci\.c|xen/arch/x86/(msi|irq)\.c|xen/common/irq\.c|"
     r"xen/arch/x86/hvm/vmsi\.c|xen/include/xen/(irq|iommu|pci|msi)\.h|"
     r"xen/arch/x86/include/asm/(irq|msi|iommu|pci|hvm/irq)\.h", "G", "iommu",
     "PCI passthrough to sys-net/sys-usb: IOMMU mappings and fault handling for device DMA, pirq and MSI "
     "binding from the stub domain, EOI and MSI-X table writes from the qube, interrupts from the device"),
    (r"xen/arch/x86/nmi\.c", "G", "iommu", "NMI handler; PCI SERR and IOCHK NMIs can come from a passthrough device"),

    # memory ops
    (r"xen/common/(compat/)?memory\.c|xen/common/(page_alloc|mem_access)\.c|xen/arch/x86/mm\.c|"
     r"xen/arch/x86/mm/.*|xen/arch/x86/x86_64/(compat/)?mm\.c|xen/arch/x86/domain_page\.c|"
     r"xen/arch/x86/include/asm/(p2m|mm|page|paging|shadow|mem_sharing|altp2m|mem_access|x86_64/page)\.h|"
     r"xen/include/xen/(mm|mm-frame|mem_access|domain_page)\.h", "G", "mm",
     "memory ops: XENMEM_* and MMU hypercalls, p2m, page references and HAP for every qube; "
     "XENMEM_access_op only from the stub domain on its target; altp2m, PoD and nested p2m are off unless configured"),

    # hypercall entry, dispatch and handlers
    (r"xen/common/(compat/)?xenoprof\.c|xen/arch/x86/oprofile/.*|xen/arch/x86/include/asm/xenoprof\.h|"
     r"xen/include/xen/xenoprof\.h", "G", "hypercall",
     "xenoprof_op (CONFIG_XENOPROF=y, r43 only): the dummy XSM allows the call (XSM_HOOK); "
     "xenoprof's own active and passive domain lists then gate each op"),
    (r"xen/arch/x86/(hypercall|compat|domain|domctl|physdev|usercopy)\.c|xen/arch/x86/(hvm|pv)/hypercall\.c|"
     r"xen/arch/x86/x86_64/(domain|physdev)\.c|xen/arch/x86/x86_64/entry(-fred)?\.S|"
     r"xen/common/(compat/)?(multicall|domain)\.c|xen/common/(domctl|kernel|version|guestcopy)\.c|"
     r"xen/common/compat/xlat\.c|xen/common/sched/(core|compat)\.c|xen/arch/x86/lib/copy-guest\.c|"
     r"xen/arch/x86/include/asm/(hypercall|uaccess|guest_access)\.h|"
     r"xen/include/xen/(hypercall|guest_access|multicall|compat)\.h", "G", "hypercall",
     "hypercall entry and dispatch, vcpu_op, sched_op, physdev_op, xen_version, multicall, the domctl subset "
     "a stub domain may use on its target (XSM_DM_PRIV), and the guest-memory copy helpers"),

    # HVM emulation
    (r"xen/arch/x86/hvm/.*|xen/arch/x86/x86_emulate(\.c|/.*)|"
     r"xen/arch/x86/(cpuid|msr|emul-i8254|i387|xstate)\.c|xen/arch/x86/cpu/vpmu[^/]*\.c|"
     r"xen/arch/x86/cpu/mcheck/vmce\.c|xen/arch/x86/include/asm/hvm/.*|"
     r"xen/arch/x86/include/asm/(xstate|vpmu|guest_pt|msr|x86_emulate|emulate|i387)\.h|"
     r"xen/include/xen/lib/x86/cpu-policy\.h|xen/include/public/arch-x86/hvm/save\.h", "G", "hvm",
     "HVM/PVH emulation and VM exit handling (VMX and SVM), guest CPUID/MSR/FPU state and the instruction "
     "emulator, reached by every HVM or PVH qube; nested virtualisation and vPMU are off by default"),

    # PV emulation
    (r"xen/arch/x86/pv/.*|xen/arch/x86/(x86_64/)?traps\.c|xen/arch/x86/include/asm/pv/.*", "G", "pv",
     "PV exception, privileged-op, descriptor and callback handling; the stub domains of HVM qubes are PV64"),

    # dom0-only hypercalls whose entry reads guest memory before the XSM check
    (r"xen/common/sysctl\.c", "G", "hypercall",
     "do_sysctl() copies struct xen_sysctl from any caller and checks its interface_version before "
     "xsm_sysctl(XSM_PRIV) refuses all but dom0 (sysctl is in the HVM, PVH and PV64 hypercall tables); "
     "the code after that check is dom0 only"),
    (r"xen/arch/x86/(x86_64/)?platform_hypercall\.c", "G", "hypercall",
     "do_platform_op() and compat_platform_op() (built from the same source by x86_64/platform_hypercall.c) "
     "copy struct xen_platform_op from any caller and check its interface_version before "
     "xsm_platform_op(XSM_PRIV) refuses all but dom0; the code after that check is dom0 only"),

    # guest MSR emulation helpers in the CPU, machine-check and MTRR directories
    (r"xen/arch/x86/cpu/mcheck/mce\.h", "G", "hvm",
     "inline vMCE helpers: guest_rdmsr() calls vmce_has_lmce(), and vmce_rdmsr()/vmce_wrmsr() call "
     "mce_bank_msr() with the MSR index the qube uses"),
    (r"xen/arch/x86/cpu/mcheck/mce_(intel|amd)\.c", "G", "hvm",
     "vmce_intel_rdmsr()/vmce_intel_wrmsr() and vmce_amd_rdmsr()/vmce_amd_wrmsr() handle a qube's machine-check "
     "bank MSRs with its MSR index and value (called from vmce.c); the rest handles host machine checks"),
    (r"xen/arch/x86/cpu/mcheck/mce\.c", "D0", "d0",
     "host machine-check handling and dom0's XEN_MC_* requests; do_mca() (PV64 table only) calls "
     "xsm_do_mca(XSM_PRIV) before it copies its argument"),
    (r"xen/arch/x86/cpu/mtrr/generic\.c", "G", "hvm",
     "is_var_mtrr_overlapped() runs on the qube's virtual MTRR state when it writes a variable-range MTRR MSR "
     "(hvm/mtrr.c mtrr_var_range_msr_set()); the rest sets up the host MTRRs"),
    (r"xen/arch/x86/cpu/amd\.c", "G", "hvm",
     "guest_wrmsr() calls amd_set_legacy_ssbd() (and with it core_set_legacy_ssbd()) with the SSBD bit a qube "
     "writes to MSR_VIRT_SPEC_CTRL, and svm_ctxt_switch_from()/svm_ctxt_switch_to() call it on context switches; "
     "the rest is AMD CPU setup at boot"),
    (r"xen/arch/x86/cpu/common\.c", "G", "hvm",
     "ctxt_switch_levelling() and set_cpuid_faulting() run when a qube toggles CPUID faulting (guest_wrmsr() on "
     "MSR_INTEL_MISC_FEATURES_ENABLES, a PV CR4 write in pv/emul-priv-op.c) and on context switches; the rest "
     "is CPU identification at boot"),
    (r"xen/arch/x86/cpu/intel\.c", "BOOT", "boot",
     "Intel CPU setup at boot; intel_ctxt_switch_masking() runs from ctxt_switch_levelling() only on hosts "
     "without CPUID faulting and loads masks Xen or the toolstack chose"),

    # dom0, toolstack and hardware-only code
    (r"xen/arch/x86/sysctl\.c|xen/common/hypfs\.c|xen/include/xen/hypfs\.h", "D0", "d0",
     "arch_do_sysctl() runs only after xsm_sysctl(XSM_PRIV) allowed dom0; do_hypfs_op() calls "
     "xsm_hypfs_op(XSM_PRIV) before it reads any argument"),
    (r"xen/common/(core_parking|cpu|stop_machine|symbols|keyhandler|shutdown|domid)\.c|"
     r"xen/common/sched/(cpupool|null|rt)\.c|xen/arch/x86/(psr|debug|gdbsx|pci|shutdown|cpu-policy|io_apic)\.c|"
     r"xen/arch/x86/x86_64/(mmconfig_64|pci|cpu_idle|cpufreq)\.c|xen/arch/x86/lib/cpu-policy/.*|"
     r"xen/lib/x86/.*|xen/lib/sha2-256\.c", "D0", "d0",
     "reached through domctl, sysctl or platform_op from dom0 or the toolstack, or by debug keys"),
    (r"xen/arch/x86/cpu/(microcode|mtrr|mcheck)/.*|xen/arch/x86/acpi/(cpu_idle|cpuidle_menu|power)\.c|"
     r"xen/arch/x86/acpi/cpufreq/.*|xen/drivers/cpufreq/.*|xen/include/acpi/cpufreq/.*|"
     r"xen/drivers/acpi/(pm-op|pmstat|reboot|hwregs)\.c|xen/common/efi/(runtime|compat)\.c|"
     r"xen/arch/x86/efi/runtime\.h|xen/arch/x86/(apic|hpet|i8259)\.c", "D0", "d0",
     "microcode, MTRR, machine-check, power management and EFI runtime calls driven by dom0 platform_op, "
     "or runtime handlers of hardware events with no guest input"),
    (r"xen/drivers/char/(ns16550|ehci-dbgp|xhci-dbc|serial)\.c", "D0", "d0",
     "serial and USB debug console drivers; Qubes boots with console=none by default"),

    # boot and firmware
    (r"xen/arch/x86/(setup|smpboot|mpparse|srat|numa|dmi_scan|e820|tboot|bzimage|dom0_build|alternative|desc|"
     r"traps-setup|tsx|spec_ctrl|percpu)\.c|xen/arch/x86/boot/.*|xen/arch/x86/efi/.*|xen/common/efi/.*|"
     r"xen/arch/x86/acpi/(boot|lib)\.c|xen/arch/x86/acpi/wakeup_prot\.S|xen/arch/x86/genapic/.*|"
     r"xen/arch/x86/cpu/[^/]*\.c|xen/arch/x86/x86_64/(acpi_mmcfg|mmconf-fam10h|mmconfig-shared)\.c|"
     r"xen/arch/x86/x86_64/mmconfig\.h|xen/drivers/acpi/.*|xen/drivers/video/.*|"
     r"xen/common/(bunzip2|unlzma|unlzo|unxz|unzstd|unlz4|lzo|decompress|earlycpio|warning|pdx|percpu|numa)\.c|"
     r"xen/common/(gzip|libelf|lz4|xz|zstd)/.*|xen/lib/(earlycpio|parse-size|ctors)\.c|xen/crypto/.*|"
     r"xen/include/xen/(libelf|lz4|acpi|cper|efi)\.h|xen/common/efi/efi\.h|xen/include/acpi/.*|"
     r"xen/arch/x86/include/asm/(acpi|bootinfo|e820|setup|mpspec|apic|io_apic|fixmap)\.h|"
     r"xen/arch/x86/include/asm/mach-.*|xen/arch/x86/include/asm/guest/.*|"
     r"xen/drivers/acpi/apei/apei-internal\.h", "BOOT", "boot",
     "boot, CPU and platform init, firmware tables (ACPI, EFI, DMI, MP), dom0 kernel loading and decompression"),

    # other guest-reachable core code
    (r"xen/common/(spinlock|rwlock|rcupdate|softirq|tasklet|timer|bitmap|rangeset|radix-tree|xmalloc_tlsf|vmap|"
     r"notifier|preempt|random|smp|bug|virtual_region|vsprintf|wait|time)\.c|xen/common/sched/(credit2?|private)"
     r"\.(c|h)|xen/arch/x86/(smp|time|flushtlb|extable|delay|string|bitops)\.c|"
     r"xen/arch/x86/(bhb-thunk|indirect-thunk|clear_page|copy_page)\.S|xen/arch/x86/lib/.*|xen/lib/.*|"
     r"xen/drivers/char/console\.c", "G", "core",
     "core services every hypercall and exit path uses (locks, RCU, timers, scheduling, allocation, string "
     "and page helpers, speculation thunks); guest debug output reaches the console code"),
]

TOOLS_RULES = [
    (r"tools/xenstored/(control|lu|lu_daemon)\.c", "D0", "tools",
     "XS_CONTROL and live update: only a privileged (dom0) connection may send them"),
    (r"tools/xenstored/.*", "G", "tools",
     "C xenstored (what Qubes runs, OCaml tools are off): parses every qube's xenbus ring messages and keeps "
     "the per-domain nodes, watches, transactions and quotas"),
    (r"tools/console/daemon/io\.c", "G", "tools",
     "xenconsoled: reads each qube's and stub domain's console ring (shared page, guest-controlled indexes)"),
    (r"tools/console/daemon/(main|utils)\.c", "D0", "tools", "xenconsoled option parsing and daemon setup"),
    (r"tools/console/client/main\.c", "G", "tools",
     "xenconsole client (xl console): reads console/tty from the qube's own xenstore directory"),
    (r"tools/vchan/vchan-socket-proxy\.c|tools/libs/vchan/.*", "G", "tools",
     "libxenvchan and vchan-socket-proxy: libxl relays the stub domain's QMP socket through them; ring indexes "
     "and data live in memory the stub domain shares"),
    (r"tools/libs/light/libxl_(qmp|json)\.c", "G", "tools",
     "QMP client and JSON parser for replies from QEMU in the stub domain"),
    (r"tools/libs/light/.*", "G", "tools",
     "libxl reads xenstore nodes a guest (its own /local/domain/<id>/ tree), a stub domain "
     "(device-model/<id>/) or a driver-domain backend (sys-net, sys-usb) can write, or QMP replies"),
    (r"tools/include/.*|tools/libs/(toolcore|toollog|store|ctrl|gnttab|evtchn|foreignmemory|call|devicemodel)/.*",
     "G", "tools", "inline helpers used by the tools above"),
]


def classify(path, rules):
    for pattern, cls, category, note in rules:
        if re.fullmatch(pattern, path):
            return cls, category, note
    return None

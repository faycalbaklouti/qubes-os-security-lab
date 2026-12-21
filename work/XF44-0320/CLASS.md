# Class Check — X44-0320

No class changes (0 functions moved). All 98 functions in chunk `X44-0320` remain `BOOT`.

## Per-file class verification

| File | Span | Functions | Setup class | Verified class | Reachability path under Qubes OS defaults |
|---|---|---:|---|---|---|
| `xen/arch/x86/boot/video.S` | 1-1006 | 90 | BOOT | BOOT | Called once on BSP in 16-bit legacy BIOS real mode from `trampoline_boot_cpu_entry` (`xen/arch/x86/boot/trampoline.S:220`). Outputs (`boot_vid_info`, `boot_edid_info`, `boot_edid_caps`) are read only at boot (`setup.c:755,1285`) and by dom0 via `do_platform_op(XENPF_firmware_info / XEN_FW_VBEDDC_INFO)` (`platform_hypercall.c:448`), gated by `xsm_platform_op(XSM_PRIV, op->cmd)` (`platform_hypercall.c:248`; dummy policy `xen/include/xsm/dummy.h:606-610`). No guest, stubdom, or driver domain can execute this code or supply inputs to it. |
| `xen/arch/x86/boot/wakeup.S` | 1-175 | 8 | BOOT | BOOT | Entered only by firmware at the ACPI FACS S3 waking vector set by `acpi_sleep_prepare()` (`xen/arch/x86/acpi/power.c:159`) or `tboot_sleep()` (`power.c:431`), triggered solely by dom0 via `do_platform_op(XENPF_enter_acpi_sleep)` (`platform_hypercall.c:493`) under `xsm_platform_op(XSM_PRIV, op->cmd)`. `video_flags` is set only from Xen's boot command line (`acpi_sleep=`), `video_mode` only at BIOS boot (`video.S`), and `remove_xen_ranges()` (`setup.c:2274`) excludes the trampoline from dom0/guest memory. No untrusted domain reaches it or controls its data. |
| `xen/arch/x86/boot/x86_64.S` | 1-229 | 0 (`__high_start` is listed under `head.S` in `X44-0318`) | BOOT | BOOT | `__high_start` is entered only from `trampoline.S:start64` on BSP boot or AP startup via `entry_SIPI16` <- `do_boot_cpu()` (`smpboot.c:570`), whose callers are BSP boot (`setup.c:2150`), S3 resume (`power.c:308`), and dom0-only `XSM_PRIV` CPU hotplug/core-parking hypercalls (`platform_hypercall.c:752,806`, `x86/sysctl.c:126`). `CONFIG_PV_SHIM` is disabled in Qubes `xen/.config`. Static page tables (lines 105-229) are boot/idle Xen structures. |

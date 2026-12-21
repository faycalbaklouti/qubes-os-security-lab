# Findings — Chunk X44-0042 (`r44`)

## LEAD X44-0042-01 | xen/arch/x86/hvm/rtc.c:659 | Missing array_index_nospec() on guest-controlled CMOS index in rtc_ioport_read() and rtc_ioport_write()

### Entry point and call chain
1. HVM guest executes `OUT` to I/O port `0x70` (setting `s->hw.cmos_index = data & 0x7f`), followed by `IN` or `OUT` on I/O port `0x71`.
2. VM exit handler dispatches port I/O: `vmx_vmexit_handler()` (`xen/arch/x86/hvm/vmx/vmx.c:4743`) or `svm_vmexit_handler()` (`xen/arch/x86/hvm/svm/svm.c:2874`) -> `handle_pio()` (`xen/arch/x86/hvm/io.c:94,108`).
3. `hvmemul_do_pio_buffer()` (`xen/arch/x86/hvm/emulate.c:595,602`) -> `hvmemul_do_io_buffer()` (`emulate.c:472,480`) -> `hvmemul_do_io()` (`emulate.c:211,299`) -> `hvm_io_intercept()` (`xen/arch/x86/hvm/intercept.c:239,248`).
4. `hvm_process_io_intercept()` (`intercept.c:109,125,191`) -> `hvm_portio_read()` (`intercept.c:77,86`) or `hvm_portio_write()` (`intercept.c:92,100`) -> `handle_rtc_io()` (`xen/arch/x86/hvm/rtc.c:709,723,731`).
5. `rtc_ioport_read()` (`xen/arch/x86/hvm/rtc.c:650,659,680,683,689,698`) and `rtc_ioport_write()` (`xen/arch/x86/hvm/rtc.c:472,488,494,500,512,518`).

### Attacker-controlled input, missing check, and consequences
An HVM guest controls `s->hw.cmos_index` in the full range `0..127` via port `0x70` (`rtc.c:482-483: data &= 0x7f; s->hw.cmos_index = data;`). The backing array `s->hw.cmos_data` has size `RTC_CMOS_SIZE` (`14`, `xen/include/public/arch-x86/hvm/save.h:482-485`).

In `rtc_ioport_read()` (`xen/arch/x86/hvm/rtc.c:657-704`):
```c
    spin_lock(&s->lock);

    if ( s->hw.cmos_index >= RTC_CMOS_SIZE )
    {
        spin_unlock(&s->lock);
        return false;
    }

    switch ( s->hw.cmos_index )
    {
    ...
    default:
        ret = s->hw.cmos_data[s->hw.cmos_index];
        break;
    }

    spin_unlock(&s->lock);

    *val = ret;
```

In `rtc_ioport_write()` (`xen/arch/x86/hvm/rtc.c:478-522`):
```c
    spin_lock(&s->lock);

    if ( (addr & 1) == 0 )
    {
        data &= 0x7f;
        s->hw.cmos_index = data;
        spin_unlock(&s->lock);
        return (data < RTC_CMOS_SIZE);
    }

    if ( s->hw.cmos_index >= RTC_CMOS_SIZE )
    {
        spin_unlock(&s->lock);
        return 0;
    }

    orig = s->hw.cmos_data[s->hw.cmos_index];
```

Consequences:
- **shown**: Both functions rely solely on a conditional branch (`s->hw.cmos_index >= RTC_CMOS_SIZE`) without clamping the index via `array_index_nospec()` (or `array_access_nospec()`), even though Xen is built with `CONFIG_SPECULATIVE_HARDEN_ARRAY=y` (`xen/.config:70`) and applies `array_index_nospec()` to equivalent guest-controlled index/data registers in `vioapic.c:126,229`, `hpet.c:121,126,132,454,496`, `vlapic.c:684,1066`, and `vmsi.c:366,431,441`. In `rtc_ioport_read()`, any out-of-bounds value `14..127` that speculates past `rtc.c:659` does not match any explicit `case` label (`0,2,4,6..10,12`) and falls directly into `default:` at `rtc.c:697-698`, executing a speculative out-of-bounds load `s->hw.cmos_data[14..127]` across adjacent fields of `struct RTCState` (`xen/arch/x86/include/asm/hvm/vpt.h:92-111`): `hw.cmos_index`/`pad0`/`rtc_offset` (offsets 14..23), `current_tm` (offsets 24..59), `update_timer` (offsets 64..111, containing Xen `.text` function pointer `update_timer.function` at offsets 88..95 and Xen heap pointer `update_timer.data` at offsets 96..103), and the start of `update_timer2` (offsets 112..127). Similarly, in `rtc_ioport_write()`, speculation past `rtc.c:488` executes a speculative out-of-bounds load at `rtc.c:494`.
- **inferred**: Neither `rtc_ioport_read()` nor `rtc_ioport_write()` contains an explicit second secret-dependent cache-line load inside `rtc.c`; whether the speculatively loaded byte in `ret` (passed back through `*val` into `handle_rtc_io` / `hvm_process_io_intercept` / `handle_pio`, as `spin_unlock()` does not serialize speculation on x86) or `orig` reaches a measurable microarchitectural disclosure gadget depends on compiler code generation and CPU microarchitecture, which was not verified by binary inspection or live lab testing.

### Preconditions under Qubes defaults and unknowns
- Domain type: HVM qube (including default PCI driver domains `sys-net` and `sys-usb` and HVM standalones/AppVMs), executing port I/O (`IN`/`OUT` on `0x70`/`0x71`) from guest kernel mode. PVH AppVMs and PV stub domains cannot reach `handle_rtc_io()` because they lack `X86_EMU_RTC`.
- Config: default Qubes Xen build (`xen/.config:70` has `CONFIG_SPECULATIVE_HARDEN_ARRAY=y`; `CONFIG_SPECULATIVE_HARDEN_LOCK=y` is compiled in at `xen/.config:73` but off at runtime by default, and `spin_lock()` runs *before* the bounds check at `rtc.c:659`/`488` so `lock-harden` does not protect the subsequent index check).
- XSM: off by default (dummy policy); no special privileges needed inside the HVM guest kernel.
- Unknowns: whether GCC 14.3.1's compiled code for `rtc_ioport_read()` / `handle_rtc_io()` emits an exploitable downstream speculative disclosure gadget using `*val` on Intel/AMD CPUs under Qubes hardware defaults.

### Decisive observation for a lab test
Inspect the compiled `xen-syms` disassembly of `rtc_ioport_read()` and `rtc_ioport_write()` (or inlined inside `handle_rtc_io()`) to confirm the absence of a branchless index-masking sequence (`cmp`/`sbb`/`and` from `array_index_nospec`) between the `cmp $0xd` bounds check on `s->hw.cmos_index` and the indexed byte load from `s->hw.cmos_data[idx]`; compare before and after adding `array_index_nospec(idx, RTC_CMOS_SIZE)`. On a Spectre-v1-susceptible CPU, check whether mispredicting the bounds branch at `rtc.c:659` with `cmos_index` in `88..103` leaves an observable microarchitectural signal derived from `update_timer.function` or `update_timer.data`.

### Duplicate search
- Newest upstream tree (`ssh aws /srv/qubes-lab/repos/xen`, HEAD `119f9b8f47`, Xen 4.23-unstable): `grep -n array_index_nospec xen/arch/x86/hvm/rtc.c` returns no matches. `git log -L 488,495:xen/arch/x86/hvm/rtc.c` and `git log -L 659,705:xen/arch/x86/hvm/rtc.c` show recent commits `52350da926` (XSA-503, moving the architectural check under `s->lock`), `f2ff80877f` (adding `RTC_CENTURY` `0x32`), and `44a6486a4f` (fixing an architectural array overrun for `RTC_CENTURY` in `rtc_ioport_write()`). None added `array_index_nospec()`.
- `xsa-history.tsv`: `XSA-121` (`c9e57594e1ba`, uninitialized `*val` on bad access size) and `XSA-503` (`52350da92619`, lock race on `cmos_index` check). Neither addressed speculative out-of-bounds indexing.
- Tracker (`/srv/qubes-lab/tracker`): `grep` for `rtc_ioport_read|rtc_ioport_write|cmos_index` shows only earlier clean notes (`work/EXP-U4/covered-clean.md:42`, `work/EXP-U19/covered-clean.md:49`, `work/ENTRY-XEN-20261217/logs/track01-entries.txt:73`) and XSA-503 archive files. Note that `EXP-U19/covered-clean.md:49` erroneously claimed `cmos_index` is masked to `RTC_CMOS_SIZE - 1` (it is masked with `0x7f`, `0..127`). No existing lead or advisory covers this defect.

### Comparison with `r43`
`diff -u trees/r43/xen/arch/x86/hvm/rtc.c trees/r44/xen/arch/x86/hvm/rtc.c` is empty: `r43` (Xen 4.19.6-9 for Qubes 4.3) has the exact same code at `rtc.c:488-518` and `rtc.c:659-699`.

### Variants checked
- `xenidx.py similar r44:xen/arch/x86/hvm/rtc.c:rtc_ioport_read -k 15` and `similar r44:xen/arch/x86/hvm/rtc.c:rtc_ioport_write -k 15`:
  - `xen/arch/x86/time.c:rtc_guest_read` (`1445-1490`) and `rtc_guest_write` (`1492-1541`): no array indexing; forwards masked index to physical `outb`/`inb` only when `ioports_access_permitted` holds (dom0).
  - `xen/arch/x86/hvm/rtc.c:hw_rtc_io`, `handle_rtc_io`, `rtc_set_time`, `rtc_copy_date`, `rtc_init`, `rtc_load`: use compile-time constant indices or pass through to `rtc_ioport_{read,write}`.
- `xenidx.py query --tree r44 "guest-controlled register index bounds check accessing array without array_index_nospec" -k 15`:
  - `xen/arch/x86/hvm/hpet.c`: uses `array_index_nospec` / `array_access_nospec` (`hpet.c:121,126,132,454,496`).
  - `xen/arch/x86/hvm/svm/svm.c:svm_get_reg` (`2333-2355`): switches over MSR constants with no array indexing.
  - `xen/drivers/vpci/header.c:guest_mem_bar_read` (`656-675`): pointer decrement `bar--` guarded by `bar->type == VPCI_BAR_MEM64_HI` (internal type set by Xen, not guest index).
  - `xen/arch/x86/hvm/vmx/vvmx.c:reg_read`/`reg_write` (`362-373`): nested VMX (off by default under Qubes).
- Manual comparison of sibling HVM legacy device emulators: `vioapic.c:126,229` and `vlapic.c:684,1066` both use `array_index_nospec()`; `vpic.c` masks indices via `!!(port & 0x80)` / `port & 1` / `!!(irq & 8)` (always 0 or 1, matching `vpic[2]`); `xen/arch/x86/emul-i8254.c:290,312,342` (outside chunk X44-0042) indexes `pit->hw.channels[3]` with `channel`/`addr` in `0..3` gated by `if (channel == 3)` / `if (addr == 3)` without `array_index_nospec()` (potential sibling variant in the `emul-i8254.c` chunk).

### Optional features, modes, and parameters
- **HVM virtualization mode (`virt_mode="hvm"`):** Qubes default for any qube with assigned PCI devices (including `sys-net` and `sys-usb`, enforced by `qubes-core-admin/qubes/vm/qubesvm.py:261-263` and `_setter_virt_mode` at `qubesvm.py:187-193`) and HVM templates/standalones; regular AppVMs default to `virt_mode="pvh"` (`qubesvm.py:268`). Guest cannot change `virt_mode`.
- **vRTC emulation flag (`XEN_X86_EMU_RTC`):** Set automatically for all HVM domains in `tools/libs/light/libxl_x86.c:10-11` (`config->arch.emulation_flags = (XEN_X86_EMU_ALL & ~XEN_X86_EMU_VPCI)`), triggered by `<type arch="x86_64" machine="xenfv">hvm</type>` in `qubes-core-admin/templates/libvirt/xen.xml:38-39`. Unset for PVH (`libxl_x86.c:16`, `XEN_X86_EMU_LAPIC`). Guest cannot change `emulation_flags`.
- **`CONFIG_SPECULATIVE_HARDEN_ARRAY`:** Enabled (`=y`) in Qubes `xen/.config:70` (both `r43` and `r44`). Compile-time setting; guest cannot change it.
- **`spec-ctrl=lock-harden` (`CONFIG_SPECULATIVE_HARDEN_LOCK`):** Compiled in (`xen/.config:73`), disabled at runtime by default (`xen/common/Kconfig:292-293`), and does not mitigate this bug because `spin_lock(&s->lock)` occurs before the `cmos_index >= RTC_CMOS_SIZE` check. Guest cannot change it.

### Ratings
- `defect: medium` — Missing `array_index_nospec()` on a bounds-checked guest-controlled register index (`0..127` into a 14-byte array immediately followed by Xen code/heap pointers in `struct RTCState`) directly contradicts Xen's `CONFIG_SPECULATIVE_HARDEN_ARRAY` hardening applied to sibling HVM devices (`vioapic`, `hpet`, `vlapic`, `vmsi`). Rated medium rather than high because the architectural bounds check is properly locked since XSA-503, and no explicit second secret-dependent cache-line load exists inside `rtc.c` itself.
- `trigger under Qubes defaults: high` — Every HVM qube (including default `sys-net` and `sys-usb` driver domains) has `X86_EMU_RTC` enabled by default and can reach `rtc_ioport_read()` and `rtc_ioport_write()` with arbitrary `cmos_index` values `0..127` directly via guest port `0x70`/`0x71` I/O instructions with no extra configuration or privileges.

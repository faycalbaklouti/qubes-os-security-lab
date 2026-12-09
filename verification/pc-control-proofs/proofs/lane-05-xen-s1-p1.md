# Lane 05 (`lane-05-xen-s1-p1`) — Program Counter (`PC` / `RIP`) Invariance & Patch Verification Proof

## Plain-English Summary

Across all **38 verified Xen 4.19.6 & bootloader patches** in **Advisory `37-MEDIUM`** (`patches/verified/saturation/s1-xen-boot/`, 20 patches) and **Advisory `45-MEDIUM`** (`patches/verified/post-saturation/p1-xen-419/`, 18 patches), **no untrusted guest or device-model stubdomain was demonstrated to hijack Xen's Program Counter (`PC` / `RIP`) before the fixes, and every patched path verifies zero out-of-bounds memory access, zero use-after-free, and zero `PC` control after the fixes.**

Static ELF Control-Flow Graph (`CFG`) analysis (`common/elf_cfg_check.py` + `objdump -d -r`) across **9 compiled Xen `4.19.6` `xen-syms` binaries** (`26/26` matched hypervisor symbols per binary) and standalone GCC + Clang object builds confirms **`0` dynamic indirect calls and `0` dynamic indirect jumps** on every audited fault and memory-corruption path. Dynamic verification via `tests/test_pc_xen_s1_p1.c` and `tests/run_test.py` (`14/14` subtests across GCC and Clang, raw hardware `pc_guard` mode + `-fsanitize=address,undefined -fno-sanitize-recover=all`) passes 100% with **`canary_hits == 0` and `PC_CONTROLLED == 0`**.

---

## Ranked Classification Overview (Most Important Issues First)

| Finding / Patch | Advisory | Pre-Fix `PC` Class | How Pre-Fix Behaviour Was Proven | Post-Fix Proof (`-DFIX_APPLIED` & `xen-syms`) |
|---|---|---|---|---|
| **`p1/0012` — HVM `hvm_mmio_accept` straddle -> `vioapic_write` / `vioapic_read` `NULL + 0x18` fault** | `45-MEDIUM` | **`Class A2`** (Deterministic Ring -1 pure data fault on unmapped page 0, `cr2 = 0x18`, `0` indirect calls) | Live nested Xen `4.19.6` (`CONFIG_DEBUG=n`) Trace 40 (`RIP = vioapic_write+0x90`, `<89> 59 18`, `cr2 = 0x18`, `L4[0] = 0`) + `xen-syms` `objdump -d` + `pc_guard` (`sig=11`, `addr=0x18`, `pc_in_rx_text=1`, `PC_CONTROLLED=0`) | `hvm_mmio_accept` returns `false` after `domain_crash()`; `vioapic_{read,write}` return `X86EMUL_UNHANDLEABLE` on `NULL` (`exit=0`, `PC_CONTROLLED=0`) |
| **`s1/S1B-01` (`0012`) — `XEN_DOMCTL_{bind,unbind}_pt_irq` `struct hvm_irq` OOB bit-set/bit-clear** | `37-MEDIUM` | **`Class C`** (Untested live on bare-metal IOMMU; OOB bit-flip across bytes `0..159` overlapping `hvm_irq->dpci` & adjacent `xmalloc` block in source model without demonstrated `PC` control; `0` indirect calls on `dpci`) | `xen-syms` CFG (`0` dynamic indirect calls across all 13 `pt_irq_*`/`dpci`/`vioapic_update_EOI`/`__hvm_pci_intx_*` functions; `0` fn ptrs in `struct hvm_irq_dpci`) + ASan `heap-buffer-overflow` with `pc_poison_with_canary_fn` (`canary_hits=0`, `PC_CONTROLLED=0`) | `pt_irq_{create,destroy}_bind` enforce `device <= 0x1f && intx <= 3` (`cmpb $0x1f`, `cmpb $0x3` in `hv-post-rel/xen-syms`), returning `-EINVAL` (`exit=0`, `0` ASan errors, `PC_CONTROLLED=0`) |
| **`p1/0013` — MSI-X `pdev->msi_list` non-RCU `list_del` + `xfree` UAF & stale `desc->msi_desc` race** | `45-MEDIUM` | **`Class C`** (Untested live on MSI-X passthrough hardware; heap UAF / `LIST_POISON1` `#GP(0)` data load and stale IRQ vector mask in source model without demonstrated `PC` control; `0` indirect calls) | `xen-syms` CFG (`0` dynamic indirect calls in `msixtbl_addr_to_desc` & `msixtbl_write`) + ASan `heap-use-after-free` & raw `LIST_POISON1` `pc_guard` (`ind_br_fault=0`, `canary_hits=0`, `PC_CONTROLLED=0`) | `list_del_rcu` + `call_rcu(..., free_msi_entry)` + `read_atomic(&msi_desc->irq)` + runtime `desc->msi_desc != msi_desc` check (`exit=0`, `0` ASan errors, `PC_CONTROLLED=0`) |
| **`p1/0001` — HVM vPIC unlocked `poll` bitfield RMW race -> `BUG_ON(irq < 0)`** | `45-MEDIUM` | **`Class A2`** (Deterministic `0f 0b` `ud2` trap inside `vpic_intack` in static `.text`, `0` indirect calls) | `xen-syms` `objdump -d` (`vpic_intack+0xc0`: `0f 0b ud2`) + `pc_guard` (`sig=4 SIGILL`, `pc_in_rx_text=1`, `ind_br_fault=0`, `PC_CONTROLLED=0`) | `vpic_ioport_read` acquires `vpic_lock` around `poll` test-and-clear and register reads (`exit=0`, `PC_CONTROLLED=0`) |
| **`s1/S1-01` — Qubes R4.3 Patch `1011` `domctl_lock` leak on `XEN_DOMCTL_createdomain` failure** | `37-MEDIUM` | **`Class A1`** (Pure spinlock/mutex hold causing endless hypercall-continuation hang; `0` memory corruption, `0` `PC` control) | Live nested Xen hang proof + `xen-prefix/xen-syms` `do_domctl` disassembly (early jump to `__x86_return_thunk` skipping `domctl_lock_release`) + `pc_guard` (`PC_CONTROLLED=0`) | Error paths `break` through `domctl_lock_release` (`0xffff82d040243cc0` in `xen-postfix/xen-syms`); subsequent `destroydomain` succeeds (`exit=0`, `PC_CONTROLLED=0`) |
| **`p1/0004` — HVM `vpt` `pt_irq_vector()` GSI >= 16 OOB index into `vpic[2]`** | `45-MEDIUM` | **`Class C`** (1-byte read-only OOB load of byte 3 of `d->arch.hvm.vioapic` for 8-bit vector equality test; `0` writes, `0` `PC` control) | `p1-xen/build/prefix/xen-syms` (`movzbl 0x2e3(%rdi,%rsi,8),%edx`) + UBSan `index 2 out of bounds for hvm_hw_vpic[2]` with `pc_poison_with_canary_fn` (`canary_hits=0`, `PC_CONTROLLED=0`) | Gates PIC vector calculation on `pt->source == PTSRC_isa`, returning `-1` for `PTSRC_ioapic` (`exit=0`, `0` UBSan errors, `PC_CONTROLLED=0`) |
| **`p1/0005`–`0009`, `0011` (`unlzma`, `bunzip2`, `unlz4`/`lz4`) & `s1` `pvgrub2`/`grub2`/`libelf`/`libxenguest`** | `37-MEDIUM` & `45-MEDIUM` | **`Class B`** (Unreachable across any untrusted guest boundary on Qubes R4.3: fed only dom0's own kernel/initramfs or builder/firmware inputs) | `libFuzzer` + ASan/UBSan (`bunzip2` EOF over-read `0007`, `bunzip2` RLE signed overflow write `0008`, `unlz4` short-chunk over-read & multi-chunk write overflow `0011`) with `pc_poison_with_canary_fn` (`canary_hits=0`, `PC_CONTROLLED=0`) | All malformed streams rejected cleanly; valid streams round-trip byte-for-byte with `exit=0`, `0` ASan/UBSan errors (`-fno-sanitize-recover=all`), `PC_CONTROLLED=0` |

---

## Task 1: Static ELF CFG & `xen-syms` Disassembly Proofs

### 1.1 `45-MEDIUM` Patch `0012` (`vioapic_write` / `vioapic_read` / `hvm_mmio_accept`) — Verbatim Match to Trace 40 (`Class A2`)

In `/srv/qubes-lab/runs/post-sat-20261204/p1b-xen-rest/build/baseline-p11/xen-syms` (Qubes R4.3 `CONFIG_DEBUG=n` release configuration):
- `elf_cfg_check.py` confirms **`vioapic_write` (`205` insns, `dyn_indirect_calls=0`, `dyn_indirect_jmps=0`)** and **`vioapic_read` (`74` insns, `dyn_indirect_calls=0`, `dyn_indirect_jmps=0`)** contain **zero dynamic indirect calls or jumps**.
- Pre-fix `hvm_mmio_accept.cold` (`0xffff82d04020fc0a`) calls `__domain_crash` and jumps to `hvm_mmio_accept+0x86` returning `%eax = 1` (`true`), allowing `hvmemul_rep_stos` / `hvmemul_do_io` to continue dispatching out-of-window addresses (`0xfec00100`) to `vioapic_write` / `vioapic_read`.
- Inside `vioapic_write` (`0xffff82d0402c3b30`), when `addr_vioapic(v->domain, addr)` (`domain_vioapic(d, i)`) finds no matching IO-APIC (either on straddling `addr = 0xfec00100` or when `nr_vioapics == 0` / `NULL` during shutdown), `%rcx` (`vioapic`) is zeroed at `0xffff82d0402c3b81` (`31 c9: xor %ecx, %ecx`):
  - For **`VIOAPIC_REG_WINDOW` (`(addr & 0xff) == 0x10`)**, `0xffff82d0402c3b91` executes a **pure 32-bit data load** at `NULL + 0x18`:
    ```text
    ffff82d0402c3b81:  31 c9                 xor    %ecx,%ecx
    ffff82d0402c3b83:  81 e6 ff 00 00 00     and    $0xff,%esi
    ffff82d0402c3b89:  74 35                 je     ffff82d0402c3bc0 <vioapic_write+0x90>
    ffff82d0402c3b8b:  48 83 fe 10           cmp    $0x10,%rsi
    ffff82d0402c3b8f:  75 16                 jne    ffff82d0402c3ba7 <vioapic_write+0x77>
    ffff82d0402c3b91:  44 8b 69 18           mov    0x18(%rcx),%r13d   # pure data load at NULL+0x18 (cr2=0x18)
    ```
  - For **`VIOAPIC_REG_SELECT` (`(addr & 0xff) == 0x00`, e.g. `0xfec00100` in Trace 40)**, `0xffff82d0402c3bc0` (`vioapic_write+0x90/0x2f0`) executes a **pure 32-bit data store** to `NULL + 0x18`:
    ```text
    ffff82d0402c3bbc:  0f 1f 40 00           nopl   0x0(%rax)
    ffff82d0402c3bc0:  89 59 18              mov    %ebx,0x18(%rcx)    # pure data store at NULL+0x18 (cr2=0x18)
    ffff82d0402c3bc3:  eb e2                 jmp    ffff82d0402c3ba7 <vioapic_write+0x77>
    ```
    This matches **Trace 40** (`traces/40-nested-xen-419-hvm-mmio-straddle-vioapic-pre-and-post.txt`) byte-for-byte:
    ```text
    (XEN) RIP:    e008:[<ffff82d0402c3bc0>] vioapic.c#vioapic_write+0x90/0x2f0
    (XEN) rcx: 0000000000000000 ... cr2: 0000000000000018
    (XEN) Xen code around <ffff82d0402c3bc0> (vioapic.c#vioapic_write+0x90/0x2f0):
    (XEN)  64 f4 f3 ff 0f 1f 40 00 <89> 59 18 eb e2 41 8d 45 f0 8b 51 08 d1 e8 39 d0
    (XEN) Pagetable walk from 0000000000000018:
    (XEN)  L4[0x000] = 0000000000000000 ffffffffffffffff
    ```
  - Likewise in **`vioapic_read` (`0xffff82d0402c39e0`)**, `xor %ecx, %ecx` at `+0x41` leads directly to **pure 32-bit data loads** `8b 51 18` (`mov 0x18(%rcx), %edx` at `0xffff82d0402c3a33`) and `8b 41 18` (`mov 0x18(%rcx), %eax` at `0xffff82d0402c3a80`). Because Xen's x86_64 HVM monitor page tables keep `L4[0] = 0` unmapped, `NULL + 0x18` always faults deterministically in static hypervisor `.text` with zero `PC` control.
- **Post-fix (`patched/xen-syms`):** `hvm_mmio_accept.cold` (`0xffff82d04020fc2f`) executes `31 c0` (`xor %eax, %eax`) after `__domain_crash`, and both `vioapic_read` (`0xffff82d0402c3ab1`) and `vioapic_write` (`0xffff82d0402c3c2d`) return `X86EMUL_UNHANDLEABLE` (`$0x1`) immediately when `addr_vioapic()` finds no entry.

### 1.2 `45-MEDIUM` Patch `0001` (`vpic_ioport_read` / `vpic_intack`) — Deterministic `ud2` `BUG_ON` Trap (`Class A2`)

- In `p1-xen/build/prefix/xen-syms`, `vpic_intercept_pic_io` (`0xffff82d0402c86f0`, `356` insns, `dyn_indirect_calls=0`, `dyn_indirect_jmps=0`) loads byte `0x25(%r13,%r14,8)` (the bitfield byte containing `poll` and `special_mask_mode`) at `+0x63` (`0xffff82d0402c8753`) **without holding `irq_lock`**, creating an unlocked read-modify-write window that can overwrite a concurrent `OCW3` `special_mask_mode = 1` update while leaving `int_output = 1`.
- `vpic_intack` (`0xffff82d0402c8740`, `65` insns, `dyn_indirect_calls=0`, `dyn_indirect_jmps=0`, `traps=2`) then acquires `_spin_lock`, calls `vpic_get_highest_priority_irq`, gets `-1`, and jumps on sign (`js`) to a deterministic `0f 0b` (`ud2`) trap (`0xffff82d0402c8800`) inside `.text`.
- **Post-fix (`p1-xen/build/final/xen-syms`):** `vpic_intercept_pic_io+0x148` (`0xffff82d0402c8976`) calls `_spin_lock` **before** loading byte `0x25(%rbp,%r15,8)` (`0xffff82d0402c897e`), closing the race completely.

### 1.3 `37-MEDIUM` Patch `S1-01` (`do_domctl` `domctl_lock` Leak) — Pure Lock-Hold Hang (`Class A1`)

- In `/srv/qubes-lab/runs/saturation-20261204/lane-s1/build/xen-prefix/xen/xen-syms`, `do_domctl` (`0xffff82d040243490`, `1324` insns, `dyn_indirect_calls=0`, `dyn_indirect_jmps=0`) calls `domctl_lock_acquire` at `0xffff82d0402436ea`.
- On all three Qubes patch `1011` `XEN_DOMCTL_createdomain` failure branches (`op->domain` explicit -> `-EINVAL`, `rover >= 0x7ff0` -> `-ENOMEM` at `do_domctl.cold+0x6c`, `!is_free_domid` -> `-EEXIST` at `0xffff82d0402437c2`), pre-fix jumps directly to `0xffff82d0402438e4` (`add $0xe0, %rsp; ... jmp __x86_return_thunk`), **bypassing `domctl_lock_release` at `0xffff82d040243cc0`**.
- Every subsequent locking domctl (`destroydomain`, `pausedomain`, `unpausedomain`) takes the `test %al, %al; je 0xffff82d040243d48` branch into `call hypercall_create_continuation` (`0xffff82d040243d8b`), spinning forever with **zero memory writes outside lock state and zero `PC` control (`Class A1`)**.
- **Post-fix (`lane-s1/build/xen-postfix/xen/xen-syms`):** All three error paths jump to `0xffff82d040243cc0` (`_spin_unlock(&domctl_lock)` + `_spin_unlock(&d->hypercall_deadlock_mutex)`).

### 1.4 Honest `Class C` Analysis: `37-MEDIUM` `S1B-01` (`bind_pt_irq`), `45-MEDIUM` `0013` (MSI-X `msi_list` UAF), and `45-MEDIUM` `0004` (`vpt` `vpic` OOB)

1. **`37-MEDIUM` `S1B-01` (`s1-xen-boot/0012`, `pt_irq_create_bind` / `pt_irq_destroy_bind`):**
   - For an HVM domU, `struct hvm_irq` is a `116`-byte allocation (`offsetof(struct hvm_irq, gsi_assert_count) + 48 = 68 + 48`) in a `128`-byte `xmalloc` block, with `struct hvm_irq_dpci *dpci` at offset `+56` (`0x38..0x3f`). Pre-fix `pt_irq_create_bind()` and `pt_irq_destroy_bind()` omit `u.pci.device <= 0x1f` and `u.pci.intx <= 3` checks while `ASSERT` compiles out (`CONFIG_DEBUG=n`), permitting bit-set (`hvm_dirq_assist` -> `__hvm_pci_intx_assert`) and zero-IRQ bit-clear (`vioapic_update_EOI` -> `__hvm_pci_intx_deassert`) across bits `0..1275` (bytes `0..159` from `hvm_irq->pci_intx.i`), overlapping `hvm_irq->dpci` (`56..63`), `nr_gsis`/`gsi_assert_count[]` (`64..115`), the adjacent `xmalloc` block header (`128..143`), and 16 bytes of the adjacent `xmalloc` block (`144..159`).
   - Static CFG across all 9 `xen-syms` builds proves **`0` dynamic indirect calls and `0` dynamic indirect jumps** in `pt_irq_create_bind` and `pt_irq_destroy_bind` (0 heap/register indirect calls; 1 RIP-relative call via post-boot read-only `.rodata` `hvm_funcs+0x1d8`), `domain_get_irq_dpci`, `free_hvm_irq_dpci`, `dpci_softirq`, `hvm_do_IRQ_dpci`, `hvm_dpci_eoi`, `hvm_dpci_msi_eoi`, `vioapic_update_EOI`, `__hvm_pci_intx_assert`, and `__hvm_pci_intx_deassert` *(note: legacy `pt_irq_time_out` was removed prior to Xen 4.19 in favour of `dpci_softirq` and `irq_guest_eoi_timer_fn`)*. Furthermore, `struct hvm_irq_dpci` (`xen/arch/x86/include/asm/hvm/irq.h`) contains **zero function pointers** (`struct list_head girq[48]`, `isairq_map`, `uint8_t link_cnt[4]`).
   - **Pre-fix classification (`Class C`):** Untested live on bare-metal VT-d/AMD-Vi IOMMU hardware (the nested AWS lab lacks IOMMU, and reaching the hypercall requires a prior device-model stubdomain compromise); pointer (`hvm_irq->dpci`) and adjacent `xmalloc` metadata/data corruption exist in the source model without demonstrated `PC` control (`canary_hits == 0`, `PC_CONTROLLED == 0`).
   - **Post-fix (`hv-post-rel/xen-syms`):** Both `pt_irq_create_bind+0x2fb` (`0xffff82d040273f3b`) and `pt_irq_destroy_bind+0x60` (`0xffff82d0402737b0`) enforce `cmpb $0x1f, 0x9(%r12)` and `cmpb $0x3, 0xa(%r12)` for non-hardware domains, returning `-EINVAL` (`$0xffffffea`) with **`0` OOB and `0` `PC` control**.

2. **`45-MEDIUM` `0013` (`p1-xen-419/0013`, `msixtbl_addr_to_desc` / `msixtbl_write` / `msi_free_irq`):**
   - Static CFG confirms `msixtbl_addr_to_desc` (`35` insns) and `msixtbl_write.part.0.isra.0` (`167` insns pre-fix / `174` insns post-fix) have **`0` dynamic indirect calls and `0` dynamic indirect jumps**. Pre-fix `msi_free_irq` (`0xffff82d040304d64`) writes non-canonical `LIST_POISON1` (`0x0100100100100100`) to `0x10(%rbp)` (`entry->list.next`) and calls `xfree(entry)`, while pre-fix `struct msi_desc` contains zero function pointers.
   - **Pre-fix classification (`Class C`):** Untested live on MSI-X passthrough hardware; concurrent RCU walk hits either a non-canonical `#GP(0)` pure data load (`cmpb $0x11, (%rax)`) or freed `xmalloc` heap data (plus stale `irq_desc` vector masking) without demonstrated `PC` control (`canary_hits == 0`, `PC_CONTROLLED == 0`).
   - **Post-fix (`patched/xen-syms`):** `msi_free_irq` (`0xffff82d040304e73`) uses `list_del_rcu` and `call_rcu(&entry->rcu, free_msi_entry)` (`0xffff82d040304e93`), and `msixtbl_write` uses `read_atomic(&msi_desc->irq)` + runtime `desc->msi_desc != msi_desc` validation (`0` UAF, `0` `PC` control).

3. **`45-MEDIUM` `0004` (`p1-xen-419/0004`, `vpt` `pt_irq_vector` GSI >= 16 `vpic[2]` OOB Read):**
   - In `p1-xen/build/prefix/xen-syms`, `pt_intr_post+0x10e` (`0xffff82d0402c9a0e`) executes `movzbl 0x2e3(%rdi,%rsi,8), %edx` with `%rsi = 2` (`pt->irq >> 3` for HPET `PTSRC_ioapic` GSIs `20..23`), reading 1 byte (`uint8_t`) from byte 3 of `d->arch.hvm.vioapic` solely to compare against the injected 8-bit PIC vector (`cmp %eax, %r12d`). Zero memory writes occur, and `pt->cb` remains Xen's static `.text` timer callback (`Class C`, no security impact demonstrated).
   - **Post-fix (`p1-xen/build/final/xen-syms`):** `pt_intr_post+0x118` (`0xffff82d0402c9b88`) checks `cmp $0x1, %al` (`pt->source == PTSRC_isa`) and skips non-ISA timers before indexing `vpic[]`.

### 1.5 `Class B` (Unreachable Across Untrusted Guest Boundaries on Qubes R4.3) & Remaining Hardening Patches

- **Xen `__init` Boot Decompressors (`45-MEDIUM` `0005`–`0009`, `0011`; `37-MEDIUM` `0010`, `0014`):** `unlzma.c`, `bunzip2.c`, `unlz4.c`, and `lz4/decompress.c` in `__XEN__` mode decompress **only dom0's own trusted kernel and initramfs** at host boot on Qubes R4.3 (while Linux `libxenguest.so` links system `liblzma`, `libbz2`, and `liblz4`). Thus they are **`Class B`** (unreachable across any untrusted guest boundary). Post-fix bounds checks (`0007` EOF refill stop, `0008` `runPos > dbufSize` guard, `0009` `j < groupCount` selector check, `0011` `iend` input bound and single-pass `last_chunk`/`out_len` accounting) reject all crafted streams cleanly.
- **Bootloaders & Domain-Builder Libraries (`37-MEDIUM` `S1-02` `pvgrub2` & upstream `grub`, `S1-03` TrenchBoot `qubes-grub2` TXT ACM processor list, `0009`/`0011`/`0014`/`0015` `libelf`/`libxenguest`) and Dom0-Only `hypfs` (`45-MEDIUM` `0015`):** `pvgrub2` `kern/xen/cmdline.c` runs inside the guest itself on the domain-builder command line (`Class B`); `qubes-grub2` `acmod.c` parses BIOS/slaunch SINIT ACMs (`Class B`); `libelf`/`libxenguest` parse trusted kernel/save images in dom0 (`Class B`); and `do_hypfs_op` is restricted to dom0 (`Class B`).
- **Remaining Hypervisor & `xenstored` Hardening (`37-MEDIUM` `0001`–`0008`, `0013`; `45-MEDIUM` `0002`, `0003`, `0010`, `0014`, `0016`–`0018`):**
  - `45-MEDIUM` `0002` (`compat_memory_op` `gprintk`), `0003` (`xenoprof` `gdprintk`), `0014` (pinned cache attrs / `WBINVD`), `0010`/`0017`/`0018` (`xenstored` accounting, orphaned transaction keys, ignored-ring live-update abort), `0016` (MTRR save slot index): pure rate-limit / cache-flush / accounting / functional fixes with zero memory corruption (`Class A1`).
  - `37-MEDIUM` `0001` (AMD-Vi IVRS alias NULL deref -> `Class A2`), `0002` (VMX `vpid=0` skipped `INVEPT` -> non-default `vpid=0` config), `0003`–`0005` & `0013` (VT-d/AMD-Vi init/fault register bounds -> firmware/hardware init `Class B`/`A2`), `0006` (AMD legacy 3DNow! `FEMMS` `#NM` crash -> `Class A2`, absent on Intel/Zen CPUs), `0007` (32-bit `VPCMPESTR*` `VEX.W` emulation flags mismatch -> data-only `EFLAGS` calculation), `0008` (SVM OSVW init shift-by-64 UB -> boot-time MSR masking `Class B`).

---

## Task 2: Executable C + Python Verification Suite (`tests/`)

To reproduce all static CFG checks, pre-fix vs `-DFIX_APPLIED` hardware `pc_guard` proofs, ASan/UBSan OOB/UAF proofs (across both **GCC** and **Clang**), and AWS `xen-syms` + 38-patch SHA-256 checks:

```bash
python3 reproducers/pc-control-proofs/lane-05-xen-s1-p1/tests/run_test.py --aws-verify
```

For standalone portable execution on any Linux x86_64 host (requiring only `common/pc_guard.h` and `common/elf_cfg_check.py`):

```bash
python3 reproducers/pc-control-proofs/lane-05-xen-s1-p1/tests/run_test.py --standalone-only
```

### Verbatim Dynamic Execution Highlights (`results.log`)

```text
[1/5] (gcc) Standalone .o compilation & Static ELF CFG Proof
  PASS: gcc pre.o (18 fns) & post.o (18 fns) have 0 dynamic indirect calls/jmps (positive control lane05_cfg_positive_control indirect_calls=1)
[2/5] (gcc) Pre-fix pc_guard Hardware Fault-Site & Canary-Poison Proof
  [p1_0012_vioapic_write_straddle_cr2_0x18] exit=139 sig=11 pc=0x5b4055b0e810 addr=0x18 pc_in_rx_text=1 ind_br_fault=0 canary_hits=0 PC_CONTROLLED=0
  [p1_0012_vioapic_write_load_cr2_0x18]     exit=139 sig=11 pc=0x5b4055b0e800 addr=0x18 pc_in_rx_text=1 ind_br_fault=0 canary_hits=0 PC_CONTROLLED=0
  [p1_0012_vioapic_read_load_cr2_0x18]      exit=139 sig=11 pc=0x5b4055b0e7d0 addr=0x18 pc_in_rx_text=1 ind_br_fault=0 canary_hits=0 PC_CONTROLLED=0
  [p1_0001_vpic_poll_race_bug_on_ud2]       exit=132 sig=4  pc=0x5b4055b0e2e0 addr=0x5b4055b0e2e0 pc_in_rx_text=1 ind_br_fault=0 canary_hits=0 PC_CONTROLLED=0
  [p1_0013_msix_list_rcu_uaf_race]          exit=139 sig=11 pc=0x5b4055b0f988 addr=0x0  pc_in_rx_text=1 ind_br_fault=0 canary_hits=0 PC_CONTROLLED=0
  === Summary: ran=14 failures=0 (ALL canary_hits=0, ALL PC_CONTROLLED=0) ===
[3/5] (gcc) Post-fix (-DFIX_APPLIED) pc_guard Execution Proof
  === Summary: ran=14 failures=0 (ALL exit=0, ALL sig=0, ALL canary_hits=0, ALL PC_CONTROLLED=0) ===
[4/5] (gcc & clang) ASan/UBSan Pre-fix OOB/UAF Detection -> Post-fix Zero-Error Proof
  PASS: 7/7 pre-fix OOB/UAF subtests caught by ASan/UBSan with canary_hits=0, PC_CONTROLLED=0
  PASS: 14/14 post-fix (-DFIX_APPLIED -fno-sanitize-recover=all) exit=0, 0 errors, PC_CONTROLLED=0
[5/5] Real AWS Xen 4.19.6 xen-syms Static ELF CFG, Disassembly, Trace 40 & Patch SHA-256 Proof
  PASS: 9/9 xen-syms builds (26 functions each, 0 dynamic indirect calls, 0 dynamic indirect jmps)
  PASS: Trace 40 RIP 0xffff82d0402c3bc0 (<89> 59 18, cr2=0x18) & S1B-01 bounds checks verified; 20/20 s1-xen-boot + 18/18 p1-xen-419 patch SHA-256 digests verified.
LANE_05_ALL_CHECKS_PASSED
```

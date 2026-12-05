# Defensive Technical QA Review (`gemini-4-neon#xhigh`) — Lane P1 Xen Patch Series (`0001`–`0011`)

Date: 2026-12-05 (UTC)  
Reviewer workspace: `/srv/qubes-lab/runs/post-sat-20261204/verify-carbon-p1/`  
Reviewed input (read-only): `/srv/qubes-lab/runs/post-sat-20261204/p1-xen/` (`6e3e1610..bd4c0e18`, patches `0001`–`0011`)  
Refined drop-in patch series: `/srv/qubes-lab/runs/post-sat-20261204/verify-carbon-p1/patches-fixed/` (`0001`–`0011` + `SHA256SUMS.txt`)

---

## Executive Summary

All 11 patches produced by Lane P1 (`0001`–`0011`) were audited against the Xen 4.19.6 (Qubes R4.3) source tree, release-build disassembly, standalone ASan/UBSan/LSan harnesses, deterministic lifecycle tests, and a full `-Werror` hypervisor + toolstack rebuild.

- **Patches `0001`–`0009`: APPROVED as-is** (sound, minimal, no lock-ordering inversions or regressions identified; optional upstream polish notes recorded below).
- **Patch `0010` (`P1-09`, `tools/xenstored/domain.c`): REFINED in `patches-fixed/0010-*.patch`.** Deterministic lifecycle testing (`xenstored-verify/test_target_lifecycle`) revealed a second regression from `fd30823a` that Lane P1's fuzzer could not reach (because `XS_CONTROL` live-update was not fuzzed): `disconnect_domain()` cleared `conn->ref_list` but left `conn->delayed` (delayed `XS_TRANSACTION_START` requests during live-update) and `conn->target` intact on inert stubdomain-targeted connections. When live-update aborted, `call_delayed()` executed `process_delayed_message()` on the ignored, domain-less connection (`conn->domain == NULL`), triggering `"Missing domain"` store-corruption alerts and `check_store()`. Our refined `0010` clears `conn->delayed` (freeing `dreq->in`) and calls `conn_free_target(conn)` in `disconnect_domain()`.
- **Patch `0011` (`P1-10`, `xen/common/lz4/decompress.c`, `xen/common/unlz4.c`, `xen/include/xen/lz4.h`): REFINED in `patches-fixed/0011-*.patch`.** Boundary and round-trip testing (`decomp-verify/`) revealed four remaining defects in Lane P1's `0011`:
  1. Multi-chunk output buffer write overflow in `unlz4()` (`__XEN__`/`__MINIOS__` path) when `out_len < uncomp_chunksize` and additional chunks follow (because `out_len` was neither zeroed nor terminated after the final chunk).
  2. Silent success on zero-byte chunks (`lz4_uncompress()` returning `-(ip - source) == 0` when failing at `ip == source`, mistaken for success by `lz4_decompress()`) and truncated multi-chunk frames (loop terminating with `out_len != 0`), leaving output memory unwritten.
  3. Pointer-overflow/underflow UB and 32-bit safety gaps in `lz4_uncompress()` (`cpy = op + length` prior to output-space check, `oend - COPYLENGTH` when `osize < COPYLENGTH`, `op + length - (STEPSIZE - 4)` evaluating past `oend` before subtraction, unguarded `LZ4_SECURECOPY()` when `oend - op <= COPYLENGTH`, 32-bit `size_t` wraparound in long `0xFF` extension loops, and unconsumed trailing bytes inside a chunk in `unlz4()`).
  4. Missing `INT_MAX` upper-bound validation on `*src_len` and `actual_dest_len` in `lz4_decompress()`.
- **Clean Apply & `-Werror` Build Verification:** The complete 11-patch series in `patches-fixed/` applies cleanly to baseline `6e3e1610` with `git am --whitespace=error` (byte-identical round-trip), builds the Xen 4.19.6 hypervisor with Qubes R4.3 `.config` (`-j2`, `-Werror`, zero compiler warnings), and builds all toolstack libraries + `xenstored` (`-j2`, `-Werror`, zero compiler warnings).
- **Threat-Model Classification:** None of `P1-04`..`P1-10` or `0005` belong in `01-in-qubes-threat-model-qsb/`. `P1-01` and `P1-02` are in the Xen/Qubes guest-to-host DoS threat model, but both require additional verification/sign-off (live SMP triggerability for `P1-01`; unprivileged domU + dom0 `hypervisor.log`/logrotate impact for `P1-02`; plus mandatory Fable adversarial review) before any promotion to `01-in-qubes-threat-model-qsb/`. `P1-03` is PV-only (stubdomain kernel required in default Qubes R4.3) and should remain non-QSB alongside a Qubes config recommendation (`CONFIG_XENOPROF=n`).

---

## Detailed Patch-by-Patch QA Findings

### 1. `P1-01` (`0001-x86-vPIC-clear-the-poll-flag-under-the-vPIC-lock.patch`) — APPROVED

- **File:** `xen/arch/x86/hvm/vpic.c` (`vpic_ioport_read()`)
- **Root-Cause Verification:** Confirmed from `struct hvm_hw_vpic` (`xen/include/public/arch-x86/hvm/save.h:294–339`). `poll` is a 1-bit field in byte offset `5` (`0x25` within `struct hvm_domain` / `vpic[0]`) shared with `readsel_isr`, `auto_eoi`, `rotate_on_auto_eoi`, `special_fully_nested_mode`, `special_mask_mode`, and `is_master`. Pre-fix `vpic_ioport_read()` loaded and wrote back byte `0x25` without holding `vpic_lock(vpic)`, allowing a concurrent `vpic_ioport_write()` (e.g., OCW3 setting `special_mask_mode` and raising `int_output`) to have its bitfield update reverted, violating `int_output == (!init_state && vpic_get_highest_priority_irq(vpic) >= 0)` and hitting `BUG_ON(irq < 0)` (`ud2` confirmed present in `CONFIG_DEBUG=n` `xen-syms`).
- **Lock-Ordering Audit (vs `hvm`, `vioapic`, `vlapic`, `vpt`, `dpci`):**
  - `vpic_lock(vpic)` expands to `spin_lock(&d->arch.hvm.irq_lock)` via `container_of(v, struct hvm_domain, vpic[!(v)->is_master])->irq_lock`.
  - **Callers of `vpic_ioport_read()`:** Sole caller is `vpic_intercept_pic_io()` (`vpic.c:385`), invoked through `hvmemul_do_io()` -> `hvm_io_intercept()` -> `hvm_process_io_intercept()` -> `hvm_portio_read()`. No spinlock or rwlock is held on entry. The sibling `IOREQ_WRITE` branch (`vpic_ioport_write()`) already acquires `vpic_lock(vpic)` unconditionally, and the poll branch of `vpic_ioport_read()` already acquired `vpic_lock(vpic)` via `vpic_intack()`.
  - **Locks nested inside `vpic_ioport_read()`:** None. `vpic_ioport_read()` acquires `vpic_lock(vpic)`, tests/clears `vpic->poll`, releases `vpic_unlock(vpic)` **before** invoking `vpic_intack(vpic)` (preventing self-deadlock), or reads `isr`/`irr`/`imr` and unlocks.
  - **Interaction with `vioapic`:** `vioapic` shares the same `d->arch.hvm.irq_lock` (not a separate lock; no lock-ordering cycle possible).
  - **Interaction with `vlapic`:** `vlapic` only holds leaf `spin_lock_irqsave(&vlapic->esr_lock, flags)` around ESR updates and never acquires `hvm.irq_lock`. `vpic_ioport_read()` does not touch `vlapic`.
  - **Interaction with `d->event_lock` (`hvm_dpci_eoi`) and `vpt` (`tm_lock`/`pt_migrate` via `pt_may_unmask_irq`):** Both are always acquired strictly outside `hvm.irq_lock` (`vpic_ioport_write()` and `vioapic.c` drop `irq_lock` before calling them), and neither is called by `vpic_ioport_read()`.
- **Release-Build Disassembly Verification:** Full `objdump -d --disassemble=vpic_intercept_pic_io` on both `p1-xen/build/final/xen-syms` and our rebuilt `verify-carbon-p1/xen-build/xen/xen-syms` confirms:
  - Entry reads byte `0x25` strictly for immutable bit 6 (`is_master`, masked with `and $0x40,%eax`) to compute `&d->arch.hvm.irq_lock`.
  - After `call <_spin_lock>` + `lfence` (`0xffff82d0402c8976`–`897b`), the read path performs a **fresh load** `movzbl 0x25(%rbp,%r15,8),%edx` (`897e`), masks off bit 1 (`and $0xfffffffd,%eax`), stores back `mov %al,0x25(%rbp,%r15,8)` (`8a6b`), and calls `_spin_unlock` (`8a7c`) before `call <vpic_intack>` (`8a84`).
- **Unlock-then-relock soundness:** Dropping `vpic_lock` between `vpic->poll = 0` and `vpic_intack(vpic)` cannot reintroduce the invariant violation because every concurrent mutator runs under `vpic_lock` and maintains `int_output` via `vpic_update_int_output()`, and `vpic_intack()` re-checks `if ( !vpic->int_output ) goto out;` under `vpic_lock`. (Optional upstream cleanup note: splitting a `vpic_intack_locked()` helper would avoid a redundant unlock/relock on poll reads, but `0001` is completely sound as written.)
- **Sibling code check (`vpic_intercept_elcr_io`):** `elcr` occupies its own standalone byte (offset 6) and master bit 2 is always forced on (`data |= 1 << 2`), so unlocked writes to `elcr` cannot corrupt bitfield byte 5 or break `int_output` invariants.

---

### 2. `P1-02` (`0002-compat-memory-rate-limit-the-XENMEM_exchange-transla.patch`) — APPROVED

- **File:** `xen/common/compat/memory.c` (`compat_memory_op()`, `XENMEM_exchange`)
- **Verification:** Confirmed `hvm_hypercall()` (`xen/arch/x86/hvm/hypercall.c:164–176`) sets `curr->hcall_compat = true` and routes any CPL0 non-64-bit HVM/PVH hypercall through `hvm_memory_op()` -> `compat_memory_op()` with only `XENMEM_machphys_mapping` filtered. Zero-extent `XENMEM_exchange` with `|out.extent_order - in.extent_order| >= 10` passes all preceding checks with zero privilege requirements and hits `end_extent == 0`.
- **Fix Check:** Replacing plain `printk(...)` (default `XENLOG_INFO`, always printed and un-ratelimited in release builds because `XENLOG_LOWER_THRESHOLD == 3`) with `gprintk(XENLOG_INFO, ...)` tags the message with `XENLOG_GUEST` (`<G>`) + `%pv`. In release builds (`XENLOG_GUEST_UPPER_THRESHOLD == 2`, `XENLOG_GUEST_LOWER_THRESHOLD == 0`), guest `INFO` messages are suppressed by default and rate-limited if `guest_loglvl` is raised. Matches Xen conventions and confirmed via P1's nested-Xen logs (`2000 -> 0` lines; `loglvl=warning/info` workaround `2000 -> 0`). No other un-ratelimited `printk()` remains in `xen/common/compat/memory.c`.

---

### 3. `P1-03` (`0003-xenoprof-do-not-log-unconditionally-from-xenoprof_re.patch`) — APPROVED

- **File:** `xen/common/xenoprof.c` (`xenoprof_reset_buf()`)
- **Verification:** Confirmed `xen/include/hypercall-defs.c:269` exposes `xenoprof_op` to PV guests only (`compat`/`do`, `-` for HVM/PVH) and Qubes R4.3 `.config` builds with `CONFIG_XENOPROF=y`. `XENOPROF_enable_virq` is in `NONPRIV_OP(op)` and calls `xenoprof_reset_buf(current->domain)` unconditionally when `d->xenoprof == NULL`.
- **Fix Check:** Converting plain `printk(...)` to `gdprintk(XENLOG_DEBUG, "%pd: no xenoprof buffer to reset\n", d)` matches XSA-152's sibling conversions (`xenoprof.c:729,735,958`), compiles out in release builds (`CONFIG_DEBUG=n`), and is guest-tagged and rate-limited in debug builds. Confirmed via P1's nested-Xen logs (`2000 -> 0` lines; `loglvl=warning/info` workaround `2000 -> 1`).
- **Additional Note:** The two remaining plain `printk()` calls in `alloc_xenoprof_struct()` (`xenoprof.c:256,265`) only fire on hypervisor `xzalloc` failure (host OOM). We endorse Lane P1's recommendation that Qubes R4.3 disable `CONFIG_XENOPROF=n` (upstream removed xenoprof completely in `69e8aaf9cc`), removing the entire legacy hypercall from PV stubdomains.

---

### 4. `P1-04` (`0004-x86-vpt-do-not-index-vpic-with-an-IO-APIC-GSI-in-pt_.patch`) — APPROVED

- **File:** `xen/arch/x86/hvm/vpt.c` (`pt_irq_vector()`)
- **Array-Bounds Audit across `vpt.c`:**
  - `struct hvm_domain` (`xen/arch/x86/include/asm/hvm/domain.h:72–73`) embeds `struct hvm_hw_vpic vpic[2]` (16 bytes) immediately before `struct hvm_vioapic **vioapic`.
  - Non-legacy HPET timers (`xen/arch/x86/hvm/hpet.c:36,291–292`) use `PTSRC_ioapic` with `HPET_TN_INT_ROUTE_CAP_VAL` allowing GSIs `20..23` (`isa_irq >> 3 == 2`), so pre-fix `pt_irq_vector()` read `vpic[2].irq_base` (byte 3 of `d->arch.hvm.vioapic`).
  - With `0004`, `if ( pt->source != PTSRC_isa ) return -1;` ensures `vpic[isa_irq >> 3]` is only indexed when `pt->source == PTSRC_isa`.
  - All `PTSRC_isa` creation paths (`emul-i8254.c`: IRQ 0, `rtc.c`: IRQ 8, `hpet.c` legacy: IRQ 0/8) plus `create_periodic_time()` (`vpt.c:501`: `irq >= NR_ISAIRQS && pt->source == PTSRC_isa`) guarantee `isa_irq < 16`, so `isa_irq >> 3` is strictly `0` or `1`.
  - Checked all other `vpic[]` indexing sites in `vpt.c`: `pt_irq_masked()` (`vpt.c:120`) and `pt_update_irq()` (`vpt.c:386`) both execute strictly inside `case PTSRC_isa:` with `irq < 16`.
- **Minor Observation (non-blocking):** `pt_irq_vector()` returns `pt->irq` for `PTSRC_lapic` at line 74 before checking `src == hvm_intsrc_pic`. If a guest configures the PIC and LAPIC timer to share a vector number, a PIC interrupt could match the LAPIC timer in `pt_intr_post()`. Not an array-bounds issue; worth noting for upstream review (`return src == hvm_intsrc_lapic ? pt->irq : -1;`).
- **Impact Assessment:** Although `vpic[2].irq_base` overlaps byte 3 of the `d->arch.hvm.vioapic` heap pointer, no information leak or crash was demonstrated end-to-end; treat strictly as a correctness / undefined-behavior fix with **no security impact demonstrated**.

---

### 5. `0005` & `P1-05` (`0006`, `xen/common/unlzma.c`) — APPROVED

- **`0005`:** Clean upstream cherry-pick (`5b1185cf26`, Jan Beulich) switching `read_int()` to `unsigned long long` to eliminate signed left-shift UB.
- **`0006` (`P1-05`):** Adds `dist_ok(wr, offs)` (`offs <= wr->header->dict_size && offs <= get_pos(wr)`) before `peek_old_byte()` in both `copy_byte()` and `process_bit0()`. Verified `rep0..rep3` start at `1` and `++cst->rep0 == 0` returns early as EOS, so `offs` is always `>= 1` during decoding. Verified both direct-buffer and flush-mode index bounds when `dist_ok()` holds (including `global_pos > 0` wrap-around modulo `dict_size`).
- **Dynamic Verification (`decomp-verify/`):** Byte-for-byte valid round-trip passed across 12 payload sizes (`1 B` to `250 KB`) in both streamed (`dst_size = -1ULL`) and known-size LZMA formats across flush, direct-buffer, and streaming fill+flush modes, plus malformed-input error-cleanup leak checks under ASan + UBSan + LSan (0 leaks, 0 errors).

---

### 6. `P1-06`, `P1-07`, `P1-08` (`0007`, `0008`, `0009`, `xen/common/bunzip2.c`) — APPROVED

- **`0007` (`P1-06`):** Sets `bd->inbufCount = bd->inbufPos;` after failed `fill()` (`<= 0`), keeping the buffer appearing empty so both `get_bits()` and the inline bit reader in `get_next_block()` immediately hit `bd->io_error` without walking past `bd->inbuf`.
- **`0008` (`P1-07`):** Rejects `runPos > dbufSize` before `t += (runPos << nextSym)` and `runPos <<= 1`. Because `dbufSize <= 900,000`, `runPos` stays `<= 1,048,576`, `t` stays `<= 2,097,150`, and `dbufCount + t <= 2,997,150 << INT_MAX` — completely preventing signed overflow and the subsequent `dbuf[]` heap write overflow while rejecting zero valid bzip2 streams.
- **`0009` (`P1-08`):** Fixes unary selector MTF loop bound from `j >= groupCount` to `j + 1 >= groupCount`, ensuring `0 <= j < groupCount <= MAX_GROUPS (6)` before indexing `mtfSymbol[j]` and preventing uninitialized stack bytes from indexing past `bd->groups[6]`.
- **Dynamic Verification (`decomp-verify/`):** Byte-for-byte valid round-trip passed for `0 B` and all 12 sizes (`1 B` to `250 KB`) at both `bzip2 -1` and `bzip2 -9` across flush, direct-buffer, and streaming fill+flush modes, plus malformed-input leak checks under ASan + UBSan + LSan (0 leaks, 0 errors). (Note: `bunzip2.c` still requires the pre-existing `get_next_block()` UBSan ignorelist for intentional `hufGroup->base - 1` / `limit - 1` pointer bias; shift checks remain enabled.)

---

### 7. `P1-09` (`0010`, `tools/xenstored/domain.c`) — REFINED (`patches-fixed/0010-*.patch`)

- **Audit of Lane P1's `0010` on top of `fd30823a`:**
  - Lane P1 correctly identified and fixed the `conn->ref_list` regression introduced by `fd30823a`: when an HVM guest dies while targeted by a stubdomain (`XS_SET_TARGET`), `disconnect_domain()` freed `struct domain` while `conn` lived on as an inert connection, leaving `conn->ref_list` intact so later watch-event consumption invoked `domain_outstanding_dec()` on a deleted domain (`Missing domain` corruption alert + `check_store()`).
  - **Gap Found During QA (`xenstored-verify/test_target_lifecycle`):** Full field-by-field audit of `struct connection` (`tools/xenstored/core.h:115–171`) plus Scenario 4 of `test_target_lifecycle` demonstrated that Lane P1's `0010` missed two additional fields on an inert connection outliving its `struct domain`:
    1. **`conn->delayed`:** If live-update is pending (`XS_CONTROL live-update -f ...`) and the HVM guest sends `XS_TRANSACTION_START`, `consider_message()` queues a `struct delayed_request` on `conn->delayed` and increments `delayed_requests`. Neither `ignore_connection()` nor Lane P1's `disconnect_domain()` freed `conn->delayed`. When the HVM guest died while targeted by a stubdomain, `delayed_requests` remained `1`; once live-update aborted, `main()` invoked `call_delayed()` -> `process_delayed_message()` on the dead, ignored, domain-less connection (`conn->domain == NULL`), reproducing `corruption detected by connection 2: err No such file or directory: Missing domain 2` and leaving zombie state.
    2. **`conn->target`:** In a target chain (`A -> B -> C`), if `B` dies while targeted by `A`, leaving `B->target` intact kept `C` pinned after `C` died until `A` also exited.
- **Refinement (`patches-fixed/0010-tools-xenstored-drop-pending-request-accounting-and-.patch`):**
  - Inside `disconnect_domain()`, after detaching `conn->ref_list`:
    - Free every delayed request via `list_for_each_entry_safe(dreq, dtmp, &conn->delayed, list) talloc_free(dreq->in ? (void *)dreq->in : (void *)dreq);` (invoking `undelay_request()` to unlink and decrement `delayed_requests` and freeing the request buffer without leaking).
    - Release any outgoing target reference via `conn_free_target(conn);`.
- **Verification (`xenstored-verify/`):**
  - `test_target_lifecycle` (ASan + UBSan + LSan, `detect_leaks=1`) verified all lifecycles: stubdom dies first (`XS_RELEASE` and `VIRQ_DOM_EXC`), HVM dies first (`XS_RELEASE` with `null_refs > 0` + stubdom post-death R/W, and `VIRQ_DOM_EXC` + watch draining + retargeting), concurrent death in both domid orders (`1,2` and `2,1`), **Scenario 4** (live-update pending + delayed `XS_TRANSACTION_START` + HVM dies while targeted + live-update abort: `delayed_requests` drops `1 -> 0`, `inconsistency == ''`, 0 leaks), and **Scenario 5** (3-domain chain `1 -> 2 -> 3`, `dom2` and `dom3` die while `dom1` stays alive: `dom3` freed immediately, active conns == 4). Exact talloc accounting stayed locked at `null=1186 auto=584 conns=2` before and after every scenario.
  - Stateful `fuzz-xenstored` under ASan + UBSan + LSan (`detect_leaks=1`, `-rss_limit_mb=512`): 108,490 runs prior (`fuzz_lsan.log`) + 66,550 runs on the refined `domain.c` (`fuzz_lsan_refined.log`), **0 crashes, 0 leaks, 0 artifacts**.

---

### 8. `P1-10` (`0011`, `xen/common/lz4/decompress.c`, `xen/common/unlz4.c`, `xen/include/xen/lz4.h`) — REFINED (`patches-fixed/0011-*.patch`)

- **Gaps Found in Lane P1's `0011` (`decomp-verify/`):**
  1. **`adv-multichunk-overflow` (Heap write overflow in `unlz4.c`):** When `out_len < uncomp_chunksize` (e.g., `out_len = 8`), `unlz4()` assigned `dest_len = out_len` without clearing `out_len` or stopping further chunks. A legacy LZ4 frame containing a second chunk advanced `outp += 8` and wrote 8 bytes past the end of `output` (confirmed under ASan on `verify_p1_tip`; rejected with `rc=-1` on `verify_fixed`).
  2. **`adv-zero-chunk` & `adv-short-total` (Silent acceptance leaving output unwritten):**
     - When `lz4_uncompress()` hit `ip >= iend` at the first byte (`isize == 0`), `_output_error` returned `-(int)(ip - source) == 0`, which `lz4_decompress()` treated as success (`input_len >= 0`), causing `unlz4()` to return `rc=0` while leaving `output[0..4095]` untouched.
     - When a multi-chunk frame ended (`size == 0`) with `out_len > 0` remaining (e.g., 1 valid 8 MiB chunk with trailer claiming `8 MiB + 4096`), `unlz4()` returned `rc=0` leaving the trailing 4096 bytes unwritten.
  3. **`adv-intmax-bounds`:** `lz4_decompress()` passed `size_t` `*src_len` and `actual_dest_len` into `int` parameters/return values without checking `<= INT_MAX` (`verify_p1_tip` returned `rc1=0` for `*src_len = INT32_MAX + 10`).
  4. **Pointer UB, 32-bit safety, and chunk-size enforcement:**
     - `cpy = op + length` before checking `length <= (size_t)(oend - op)`.
     - `oend - COPYLENGTH` pointer underflow when `osize < COPYLENGTH` (valid small outputs 1–7 B).
     - Match copy `cpy = op + length - (STEPSIZE - 4)` forming an out-of-bounds pointer before subtraction (fixed via `op + ((ptrdiff_t)length - (STEPSIZE - 4))` after checking `length <= (size_t)(oend - op) + (STEPSIZE - 4)`).
     - Unguarded `LZ4_SECURECOPY(ref, op, oend - COPYLENGTH)` when `(size_t)(oend - op) <= COPYLENGTH` (OOB write on 32-bit where `LZ4_SECURECOPY` is a `do...while` `LZ4_WILDCOPY`).
     - Potential 32-bit `size_t` wraparound in `length += len` during `0xFF` extension runs (fixed by checking `length > (size_t)(oend - op)` inside both `len == 255` loops).
     - `unlz4()` not verifying that `lz4_decompress()` consumed the exact declared `chunksize` (`chunksize != in_chunk`), preventing chunk framing desynchronization.
- **Refinement (`patches-fixed/0011-lz4-bound-input-reads-and-output-chunks-in-the-hyper.patch`):** Fixes all four classes in `xen/common/lz4/decompress.c` and `xen/common/unlz4.c` (using portable `int last_chunk = 0;` so both `__XEN__` and `__MINIOS__` build cleanly without extra headers) while keeping `xen/include/xen/lz4.h` doc updates and leaving the Linux tools variant (`lz4_uncompress_unknownoutputsize`) untouched.
- **Verification (`decomp-verify/`):**
  - Valid round-trips passed byte-for-byte for 12 payload sizes (`1 B` to `250 KB`, produced with system `liblz4.so.1`) in flush and direct-buffer modes, plus `valid-two-chunk` (`8 MiB + 12 B` 2-chunk legacy frame, `rc=0 ok=1`).
  - All boundary/regression checks (`adv-zero-chunk`, `adv-multichunk-overflow`, `adv-short-total`, `adv-intmax-bounds`, `edge-chunk-trailing`, `malformed-leakcheck`) passed cleanly (`rc=-1`, 0 ASan/UBSan/LSan errors).

---

## Patch Application & `-Werror` Build Verification

All checks ran inside `/srv/qubes-lab/runs/post-sat-20261204/verify-carbon-p1/` (`<= -j2`, `< 1 GiB` RAM), reading `p1-xen` read-only:

| Check | Command / Scope | Result |
|---|---|---|
| Clean `git am --whitespace=error` round-trip | Fresh `--shared` clone at `6e3e1610` + `patches-fixed/0001..0011*.patch` | **PASS** (0 whitespace errors, `diff -ruN` empty) |
| Xen 4.19.6 hypervisor build (`-Werror`, Qubes R4.3 `.config`, `-j2`) | `make -C xen -j2` (`CONFIG_HVM=y`, `CONFIG_COMPAT=y`, `CONFIG_XENOPROF=y`, `CONFIG_DEBUG=n`, `CONFIG_PV32=n`) | **PASS** (`XEN_BUILD_EXIT=0`, 0 compiler warnings; `build-verify-xen.log`) |
| Xen toolstack build (`-Werror`, `-j2`) | `tools/include`, `tools/libs/{toolcore..guest}`, `tools/xenstored` | **PASS** (`TOOLS_BUILD_EXIT=0`, 0 compiler warnings; `build-verify-tools.log`) |
| Linux `libxenguest.so.4.19.0` invariance | SHA256 check (`13eec9a03d2d844fa4181bfeeb36bc8a92ec209b61dc7133d531663e44133c6f`) | **IDENTICAL** to baseline |
| Rebuilt `xen-syms` `vpic_intercept_pic_io` disassembly | `_spin_lock` -> `lfence` -> fresh `movzbl 0x25(...)` -> store -> `_spin_unlock` -> `vpic_intack` | **VERIFIED** |

Output artifact SHA256 sums (from `verify-carbon-p1/xen-build/`):
- `xen/xen`: `7ce59527775187dedf1fae6d3262eba7b0ffbdff333c37fd80916383119ef7e0`
- `xen/xen-syms`: `90ff287d982e6f6aef75e8bd0fb4f0d9e86e598cbd25fb3b642f5066f387ff44`
- `tools/xenstored/xenstored`: `b287954e6d9724c5be2b57cf5eb5e7a5ff28c22631a5fa210e238e88536078f1`
- `tools/libs/guest/libxenguest.so.4.19.0`: `13eec9a03d2d844fa4181bfeeb36bc8a92ec209b61dc7133d531663e44133c6f`

---

## Qubes OS R4.3 Threat-Model & QSB Classification (`P1-01`–`P1-10`)

Applying the strict Qubes OS R4.3 threat model, standing claim bar (demonstrated end-to-end impact / reproducible verification steps; never overclaim), and dual-review gate (`anthropic/claude-fable-5-2` + `google/gemini-4-carbon`):

| ID | Patch | Threat-Model Scope (Qubes R4.3 Default) | Recommended Classification | Rationale & Conditions |
|---|---|---|---|---|
| **P1-01** | `0001` | **In threat model** (multi-vCPU HVM guest kernel -> Xen `BUG_ON` host crash; affects `sys-net`, `sys-usb`, HVM qubes) | **QSB-candidate — HOLD in `02-outside-threat-model-worth-fixing` until live-SMP / upstream-XSA & Fable bar met** | Proven via forced-interleaving harness on unmodified `vpic.c` + release `xen-syms` disassembly (`ud2` present), **not** yet triggered on a live running hypervisor (7-instruction window; practical SMP win rate unmeasured). Genuine Xen security bug worth reporting upstream with exact scope clearly stated; do not promote to `01-in-qubes-threat-model-qsb/` until either live SMP trigger is shown or Fable + Gemini both approve source+disassembly evidence under the strict bar. |
| **P1-02** | `0002` | **In threat model** (any HVM or PVH domU kernel via 32-bit mode -> un-ratelimited hypervisor `printk` DoS, XSA-141/152 class) | **QSB-candidate (Low–Medium DoS) — HOLD pending unprivileged domU + dom0 `hypervisor.log`/logrotate measurement & Fable review** | Live nested-Xen proof (`2000 -> 0` lines) used a 32-bit PVH dom0 kernel; source confirms zero privilege check before the `printk`. To meet the strictest Qubes QSB publication bar (vs `02-outside-threat-model-worth-fixing`), measure unprivileged domU invocation and real dom0 `hypervisor.log` growth/rotation impact on Qubes R4.3, and complete Fable review. |
| **P1-03** | `0003` | Narrower in Qubes R4.3 (PV guests only: requires compromised PV stubdom kernel or non-default PV qube; `CONFIG_XENOPROF=y`) | **`02-outside-threat-model-worth-fixing`** | Same XSA-152 class missed upstream (deleted in Xen `staging` `69e8aaf9cc`), but unreachable from default PVH AppVMs. Best Qubes mitigation is building with `CONFIG_XENOPROF=n`. |
| **P1-04** | `0004` | HVM guest kernel (`vpic[2].irq_base` OOB read into `d->arch.hvm.vioapic` byte 3) | **`02-outside-threat-model-worth-fixing`** | **No security impact demonstrated.** Correctness / UBSan fix only; theoretical 1-byte pointer comparison oracle was not demonstrated. |
| `0005` | `0005` | Host boot `__init` (dom0-owned kernel/initramfs) / MiniOS `libxenguest` | **`02-outside-threat-model-worth-fixing`** | Upstream cherry-pick (`5b1185cf26`) for signed-shift UB; not guest-reachable in Qubes R4.3. |
| **P1-05** | `0006` | Host boot `__init` (dom0-owned files) / MiniOS `libxenguest` | **`02-outside-threat-model-worth-fixing`** | Not guest-reachable in Qubes R4.3 (Linux `libxenguest` uses system `liblzma`). Valuable upstream Xen / MiniOS hardening. |
| **P1-06** | `0007` | Host boot `__init` (dom0-owned files) / MiniOS `libxenguest` | **`02-outside-threat-model-worth-fixing`** | Not guest-reachable in Qubes R4.3 (Linux `libxenguest` uses system `libbz2`). Valuable upstream Xen / MiniOS hardening. |
| **P1-07** | `0008` | Host boot `__init` (dom0-owned files) / MiniOS `libxenguest` | **`02-outside-threat-model-worth-fixing`** | Real heap write overflow in `bunzip2.c`, but not guest-reachable in Qubes R4.3. Valuable upstream Xen / MiniOS hardening. |
| **P1-08** | `0009` | Host boot `__init` (dom0-owned files) / MiniOS `libxenguest` | **`02-outside-threat-model-worth-fixing`** | Not guest-reachable in Qubes R4.3. Valuable upstream Xen / MiniOS hardening. |
| **P1-09** | `0010` (refined) | Project-local regression of `fd30823a` (`11327`), not present in upstream Xen / unpatched Qubes R4.3 | **`02-outside-threat-model-worth-fixing` (internal patch-series fixup)** | Must be folded into or shipped strictly alongside `fd30823a`. Never publish as an upstream Qubes/Xen vulnerability. |
| **P1-10** | `0011` (refined) | Host boot `__init` (dom0-owned files) / MiniOS `libxenguest` | **`02-outside-threat-model-worth-fixing`** | Not guest-reachable in Qubes R4.3 (Linux `libxenguest` uses `lz4_uncompress_unknownoutputsize`, byte-identical). Refined patch fixes both original over-read and newly found multi-chunk write overflow + UB/truncation bugs for Xen/MiniOS. |

---

## Artifacts Produced Inside `verify-carbon-p1/`

- `patches-fixed/0001..0011*.patch` + `patches-fixed/SHA256SUMS.txt` (complete drop-in series on baseline `6e3e1610`, with `0010` and `0011` refined)
- `decomp-verify/` (round-trip + boundary/leak verification suite across LZMA, bzip2, LZ4 comparing `p1_tip` vs `fixed`)
- `xenstored-verify/` (`test_target_lifecycle` covering Scenarios 1–5 with exact talloc zero-drift checks + `fuzz_lsan.log` + `fuzz_lsan_refined.log`)
- `xen-build/` + `build-verify-xen.log` + `build-verify-tools.log` (clean `git am --whitespace=error` + `-Werror` hypervisor and toolstack verification build)
- `review.md` (this report)

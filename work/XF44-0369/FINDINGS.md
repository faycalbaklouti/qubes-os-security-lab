# Findings — X44-0369 (`xen/crypto/vmac.c:1-1090`)

No attacker-reachable security vulnerabilities were found in chunk `X44-0369` (`xen/crypto/vmac.c:1-1090`, tree `r44`). All 6 compiled functions (`vhash_abort`, `l3hash`, `vhash_update`, `vhash`, `vmac`, `vmac_set_key`) are reachable only on dom0-initiated ACPI S3 suspend/resume under Intel TXT `tboot` (`D0`, moved from `BOOT`), and the remaining 5 functions (`nh_16_func`, both `poly_step_func` variants, `prime`, `main`) are not compiled in the Qubes x86_64 build.

One dom0-only memory-safety defect in `vhash_update()` is recorded below as a `code-note` lead (not a security issue under the Qubes OS threat model).

## LEAD X44-0369-01 | xen/crypto/vmac.c:722 | code-note: vhash_update() truncates 64-bit frame_table lengths to unsigned int and underflows signed loop counter i to -1 on first block, causing a 512 GiB out-of-bounds read

Classification: `code-note` (not security; dom0-only S3 suspend/resume path under Intel TXT `tboot`).

### Path

1. Dom0 invokes `__HYPERVISOR_platform_op` (`XENPF_enter_acpi_sleep`, `sleep_state == ACPI_STATE_S3`).
2. `do_platform_op()` (`xen/arch/x86/platform_hypercall.c:254,501-502`) checks `xsm_platform_op(XSM_PRIV, op->cmd)` (dom0 only under the dummy XSM policy) and calls `acpi_enter_sleep()` (`xen/arch/x86/acpi/power.c:330`).
3. `acpi_enter_sleep()` schedules `enter_state_helper()` -> `enter_state(ACPI_STATE_S3)` (`power.c:171,237`), which calls `do_suspend_lowlevel()` (`xen/arch/x86/acpi/wakeup_prot.S:31`) -> `acpi_enter_sleep_state(ACPI_STATE_S3)` (`power.c:452-458`).
4. When `tboot_in_measured_env()` is true (`g_tboot_shared != NULL`), `acpi_enter_sleep_state()` calls `tboot_sleep(ACPI_STATE_S3)` (`power.c:406,448`) -> `tboot_shutdown(TB_SHUTDOWN_S3)` (`xen/arch/x86/tboot.c:295,357`) -> `tboot_gen_frametable_integrity(g_tboot_shared->s3_key, &frametable_mac)` (`tboot.c:267-293`). (The same function also runs on wakeup from `tboot_s3_resume()` at `tboot.c:486`.)
5. `tboot_gen_frametable_integrity()` calls `vmac_set_key(key, &ctx)` (which sets `ctx.first_block_processed = 0`) and then passes a 64-bit `size_t` frame-table slice size into `vmac_update()` (macro for `vhash_update()` at `xen/include/crypto/vmac.h:122`):
   - `tboot.c:282-284`: `vmac_update((uint8_t *)pdx_to_page(sidx * PDX_GROUP_COUNT), (eidx - sidx) * PDX_GROUP_COUNT * sizeof(*frame_table), &ctx);`
   - `tboot.c:286-288`: `vmac_update((uint8_t *)pdx_to_page(sidx * PDX_GROUP_COUNT), (max_pdx - sidx * PDX_GROUP_COUNT) * sizeof(*frame_table), &ctx);`

### Defect in code

```c
// xen/crypto/vmac.c:705-758
void vhash_update(unsigned char  m[],
                  unsigned int   mbytes, /* Pos multiple of VMAC_NHBYTES */
                  vmac_ctx_t    *ctx)
{
    uint64_t rh, rl, *mptr;
    const uint64_t *kptr = (uint64_t *)ctx->nhkey;
    int i;
    ...
    mptr = (uint64_t *)m;
    i = mbytes / VMAC_NHBYTES;  /* Must be non-zero */
    ...
    if ( ! ctx->first_block_processed) {
        ctx->first_block_processed = 1;
        #if (VMAC_TAG_LEN == 64)
        nh_vmac_nhbytes(mptr,kptr,VMAC_NHBYTES/8,rh,rl);
        ...
        rh &= m62;
        ADD128(ch,cl,rh,rl);
        mptr += (VMAC_NHBYTES/sizeof(uint64_t));
        i--;
    }

    while (i--) {
        #if (VMAC_TAG_LEN == 64)
        nh_vmac_nhbytes(mptr,kptr,VMAC_NHBYTES/8,rh,rl);
        ...
        rh &= m62;
        poly_step(ch,cl,pkh,pkl,rh,rl);
        mptr += (VMAC_NHBYTES/sizeof(uint64_t));
    }
```

Two defects combine in `vhash_update()`:

1. **Missing zero-block check and signed loop-counter underflow (`xen/crypto/vmac.c:722,731-757`):** `vhash_update()` relies on a comment (`/* Must be non-zero */`) instead of checking `i == 0` (i.e., `mbytes < VMAC_NHBYTES`, where `VMAC_NHBYTES == 128`). When `mbytes < 128` and `ctx->first_block_processed == 0`, lines 731-743 unconditionally read 128 bytes from `mptr` and execute `i--`, setting `i = -1`. The subsequent `while (i--)` loop sees `-1 != 0`, underflows signed `int i` (undefined behavior on signed overflow at `INT_MIN`), and walks `mptr` sequentially forward by `128` bytes per iteration for `2^32 - 1` iterations (`~512 GiB` past `m`) until hitting unmapped kernel virtual memory and crashing Xen with a ring-0 `#PF`.
2. **32-bit `unsigned int mbytes` parameter truncates 64-bit `frame_table` sizes (`xen/crypto/vmac.c:706`, `xen/include/crypto/vmac.h:125`):** On x86_64 with `# CONFIG_BIGMEM is not set` (Qubes default), `sizeof(*frame_table)` (`sizeof(struct page_info)`) is `32` bytes, `FRAMETABLE_SIZE` is `128 GiB` (`xen/arch/x86/include/asm/config.h:178`, supporting up to `16 TiB` of RAM), and `PDX_GROUP_COUNT` is `65536` (`2 MiB` of `frame_table` per `256 MiB` PDX group). A contiguous valid PDX range of `2048` PDX groups (`512 GiB` of RAM) has a `frame_table` slice of `4 GiB` (`0x100000000ULL` bytes). Passing that 64-bit `size_t` value into `vhash_update`'s 32-bit `unsigned int mbytes` parameter truncates it modulo `2^32`:
   - If the first valid PDX range (`ctx.first_block_processed == 0`) has length congruent to `0..127` bytes modulo `4 GiB` (e.g., an exact `512 GiB` contiguous PDX range, or `512 GiB + 0..3` pages at `max_pdx`), `mbytes` truncates to `{0, 32, 64, 96} < 128`, producing `i = 0` and immediately triggering the `i-- -> -1` underflow and `512 GiB` out-of-bounds read crash inside `vhash_update()`.
   - For any other contiguous valid PDX range `> 512 GiB`, `unsigned int mbytes` silently drops `4 GiB` multiples of `frame_table` from the S3 integrity MAC.

Confirmed directly in the compiled `r44` release binary (`build-r44/xen/xen-syms`, GCC 14.3.1):
- In `tboot_gen_frametable_integrity` (`ffff82d040357170`), both length calculations truncate to 32-bit `%esi` via `shl $0x15, %esi` (`ffff82d0403571e6`) and `shl $0x5, %esi` (`ffff82d04035724b`).
- In `vhash_update` (`ffff82d040360100`), GCC computes `mov %esi,%ecx; shr $0x7,%ecx` (`+0x2..+0x9`), then in the `!first_block_processed` path executes `sub $0x1,%ecx` (`+0x4f`, turning `0` into 64-bit zero-extended `%rcx = 0x00000000ffffffff`), checks `test %ecx,%ecx; je +0x374` (`+0x139..+0x13b`, not taken), computes `shl $0x7,%rcx` (`+0x145`, yielding `0x0000007fffffff80` = `512 GiB - 128 B`), sets the loop end pointer `lea (%r8,%rcx,1),%rax; mov %rax,%r14` (`+0x1f5..+0x1f9`), and loops reading `(%r8)..0x78(%r8)` until `cmp %r14,%r8; jne +0x200` (`+0x360..+0x363`). The `r43` binary (`build-r43/xen/xen-syms`, `ffff82d0403586d0 <vhash_update>`) emits the identical sequence.

### Preconditions

- `CONFIG_TBOOT=y` and `CONFIG_CRYPTO=y` (both `y` in Qubes `r44` and `r43` `xen/.config`).
- `# CONFIG_BIGMEM is not set` (Qubes default; `sizeof(struct page_info) == 32`, `4 GiB` truncation occurs at `512 GiB` contiguous PDX RAM; with `CONFIG_BIGMEM=y`, `sizeof(struct page_info) == 40` and truncation occurs around `409.6 GiB`).
- `# CONFIG_XSM is not set` (Qubes default; dummy XSM policy restricts `XENPF_enter_acpi_sleep` to dom0 via `XSM_PRIV`).
- Host must boot through Intel TXT `tboot` passing `tboot=<pa>` on Xen's command line (`g_tboot_shared != NULL`); under Qubes OS defaults, `tboot` is not used (`opt_tboot_pa == 0`, `g_tboot_shared == NULL`).
- Dom0 initiates ACPI S3 suspend on a host with a contiguous valid PDX range of at least `512 GiB` (exact `512 GiB` multiple plus `0..3` pages on the first valid range to trigger the `i == -1` OOB read crash; any contiguous range `> 512 GiB` to trigger silent MAC truncation).

### Duplicate search

- Newest upstream tree (`/srv/qubes-lab/repos/xen`, HEAD `119f9b8f47a2a5288d2d83219c70ad7c9f48ebbd`): `xen/crypto/vmac.c` is byte-identical to `r44`. `git log -L 705,768:xen/crypto/vmac.c` shows only two commits: original introduction (`6deab1ae31`, 2009-03-03) and MISRA Rule 8.3 parameter syntax adjustment (`7df89867c6`, 2026-01-03, `*m` to `m[]`). The defect is still present unchanged upstream.
- `r43` tree (`/srv/lanes/xenwave/trees/r43/xen/crypto/vmac.c:775-838`): identical `vhash_update()` body and identical compiled assembly in `build-r43/xen/xen-syms`.
- `xsa-history.tsv`: no XSAs touch `xen/crypto/vmac.c` or `xen/arch/x86/tboot.c`.
- Tracker (`/srv/qubes-lab/tracker`): grep for `vmac`, `vhash`, and `tboot_gen_` found no existing finding, issue, or PR.
- Variants checked (`xenidx.py similar r44:xen/crypto/vmac.c:vhash_update` and `xenidx.py query`):
  - `vhash()` (`xen/crypto/vmac.c:772-873`): takes `unsigned int mbytes`, but guards `i--` with `else if (i)` (lines 801-814) so it does not underflow when `i == 0`, and all `tboot.c` callers pass `m = NULL, mbytes = 0`.
  - `xxh64_update()` (`xen/lib/xxhash64.c:178-242`): uses `const size_t len`, handles short lengths via `if (state->memsize + len < 32)` before the block loop, and guards the 32-byte block loop with `if (p + 32 <= b_end)` / `while (p <= limit)`; unaffected.

### Ratings

- `defect: medium` - Unchecked `i == 0` underflow in `vhash_update()` combined with 32-bit `unsigned int mbytes` truncation of 64-bit `size_t` `frame_table` lengths produces a deterministic ring-0 sequential out-of-bounds read (~512 GiB walk until `#PF` crash during S3 suspend) or silent 4 GiB-modulo omission from the S3 integrity MAC; rated medium because it is a dom0-only `code-note` defect outside the guest threat model.
- `trigger under Qubes defaults: low` - Unreachable by any unprivileged HVM/PVH qube, stub domain, or driver domain (`xsm_platform_op(XSM_PRIV)` restricts S3 entry to dom0), Qubes OS defaults do not boot with Intel TXT `tboot` (`g_tboot_shared == NULL`), and triggering it further requires a `tboot`-measured host with `>= 512 GiB` of contiguous valid PDX RAM entering S3 sleep.

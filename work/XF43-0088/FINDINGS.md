No leads

## Review summary

Chunk `X43-0088` (`xen/arch/x86/cpu/microcode/core.c:1-926`, 29 functions, tree `r43`) remains class `D0`:

- 0 functions are reachable by an HVM/PVH qube, a PV64 stub domain, or a PCI-passthrough driver domain (directly or via dom0-forwarded data). All runtime entry points are gated by `xsm_platform_op(XSM_PRIV, op->cmd)` (`xen/arch/x86/platform_hypercall.c:229` -> `xen/include/xsm/dummy.h:611` -> `is_control_domain`) or boot/AP bringup paths.
- All 29 functions are `unreachable` (9 boot-only `__init`, 20 dom0-only/boot).
- No clear memory-safety defect (`code-note`) was found in the chunk.

## Memory-safety checks performed

- Boot module and cmdline parsing (`parse_ucode`, `microcode_grab_module`, `microcode_scan_module`, `early_microcode_update_cpu`, `microcode_init_cache`, `microcode_init`): `ucode_mod_idx` is checked against `0 < idx < mbi->mods_count` and `module_map` before indexing `mod[]`; early non-heap patches (`make_copy=false`) are never passed to `microcode_free_patch`; `__initdata` globals are touched only by `__init` functions.
- Cache and late-load synchronization (`microcode_update_cache`, `microcode_update_cpu`, `microcode_update_helper`, `control_thread_fn`, `microcode_nmi_callback`, `primary_thread_work`): `microcode_mutex` serializes all reads, replacements, and frees of `microcode_cache`; `microcode_update_helper` frees `buffer` and `patch` on every exit path and serializes on CPU 0; `nmi_patch` stays live until `stop_machine_run` returns, and early-abort transitions `LOADING_CALLIN -> LOADING_EXIT` prevent `primary_thread_work` from dereferencing `ZERO_BLOCK_PTR`.
- XSA history (`xsa-history.tsv`): no XSAs recorded for `xen/arch/x86/cpu/microcode/core.c`.

## Non-qualifying observation (excluded per method step 3)

- `microcode_update()` (`xen/arch/x86/cpu/microcode/core.c:743`, also unchanged in `r44` and upstream `dev-qubes` `ucode_update_hcall()` at line 664) returns `continue_hypercall_on_cpu(0, microcode_update_helper, buffer)` directly without calling `xfree(buffer)` when `continue_hypercall_on_cpu()` fails (`-ENOMEM` if `xmalloc(struct migrate_info)` fails, or `-EINVAL` if CPU 0 is offline). Per `xen/include/xen/domain.h:137-139`, the helper never runs on error, leaking the heap-allocated `buffer`. Excluded because it is a dom0-only OOM-path resource leak rather than a memory-safety corruption bug or guest-reachable defect.

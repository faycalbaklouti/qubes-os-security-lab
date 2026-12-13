# Nested Xen Verification: `ioreq_server_alloc_pages()` Frees Guest GFN Page on `-EPERM`

## Summary

A device-model stubdomain that maps an IOREQ server through the legacy GFN interface (`XEN_DMOP_get_ioreq_server_info`) and then calls `XENMEM_acquire_resource(XENMEM_resource_ioreq_server)` on the same server causes Xen to free the target HVM guest's RAM page back to Xen's domheap while leaving that GFN mapped read-write (`p2m_ram_rw`) in the target guest's P2M and IOMMU.

Inside `ioreq_server_alloc_pages()` (`xen/common/ioreq.c:467-480`), `ioreq_server_alloc_mfn(s, false)` sees `!gfn_eq(iorp->gfn, INVALID_GFN)` and returns `-EPERM`, but `ioreq_server_alloc_pages()` runs `ioreq_server_free_mfn(s, false)` unconditionally on any non-zero `rc`. `ioreq_server_free_mfn()` clears `iorp->page` and `iorp->va` (leaving `iorp->gfn` set), drops `_PGC_allocated` via `put_page_alloc_ref()`, and drops the helper reference via `put_page_and_type()`, freeing the page to Xen's domheap. Because the server was not enabled, `hvm_remove_ioreq_gfn()` never removed the GFN from the target's P2M.

This path is independent of `QubesOS/qubes-issues#11325` (`hvm_add_ioreq_gfn()` P2M re-insertion after `XENMEM_decrease_reservation`) and remains unfixed even with the `#11325` patch applied.

The patch moves `if ( rc ) ioreq_server_free_mfn(s, false);` inside the `bufioreq` allocation branch so `s->ioreq` is only rolled back if `s->ioreq` was allocated and `s->bufioreq` then fails, and adds `ASSERT(gfn_eq(iorp->gfn, INVALID_GFN))` in `ioreq_server_free_mfn()`.

## Environment and Versions

- Upstream `xen.git` `staging`: `fd1959f8f6f5c9a7cb056eaae65884d9fa4824e4` (`Xen 4.23-unstable`), built with `CONFIG_DEBUG=n` and `CONFIG_DEBUG=y`, `gcc (Ubuntu 13.3.0-6ubuntu2~24.04.2) 13.3.0`.
- Upstream `xen.git` `stable-4.19`: `43da705865dda30f7edc7ed76710388f5d729e11`, built with Qubes OS R4.3 `xen-hypervisor-4.19.6-7.fc41` config (`# CONFIG_DEBUG is not set`, `# CONFIG_XSM is not set`, `CONFIG_IOREQ_SERVER=y`); patch also passes `git apply --check` on Qubes's patched 4.19.6 tree.
- Live test harness: nested KVM QEMU (`-machine q35,accel=kvm -cpu host,+vmx -smp 4 -m 4096`), 2.70 GHz x86_64 host, KSM on at L0 (`host_ksm=1`, `dom0_ksm=0`).
- Attacker context: non-control PV64 XTF stubdomain paired with a paused HVM target domain via `XEN_DOMCTL_set_target` (`XSM_DM_PRIV` under `# CONFIG_XSM is not set`).

## Before / After Results

| Check | Build | Stock (`fd1959f`) | Patched (`fix.patch` only) |
|---|---|---|---|
| `get_info` (`gfn=0xfeff0`) -> `XENMEM_acquire_resource` | `CONFIG_DEBUG=n` | `acq_rc=-1`, `pages_before=32752 -> pages_after=32751` (`delta=-1`), `mem_type_after=0` (`HVMMEM_ram_rw`), `destroy rc=0`, `final=32751` (`Test result: FAILURE`) | `acq_rc=-1`, `pages_before=32752 -> pages_after=32752` (`delta=0`), `mem_type_after=0`, `enable -> disable -> destroy` clean (`final=32752`, `Test result: SUCCESS`) |
| `get_info` (`gfn=0xfeff0`) -> `XENMEM_acquire_resource` | `CONFIG_DEBUG=y` | `acq_rc=-1`, `pages_before=32752 -> pages_after=32751` (`delta=-1`), `mem_type_after=0`, `destroy rc=0`, `final=32751` (no `ASSERT` or `BUG_ON`, `Test result: FAILURE`) | `acq_rc=-1`, `pages_before=32752 -> pages_after=32752` (`delta=0`), `mem_type_after=0`, `enable -> disable -> destroy` clean (`final=32752`, `Test result: SUCCESS`) |
| Normal `acquire_resource` ioreq lifecycle (`create -> acquire -> enable -> destroy`) | `CONFIG_DEBUG=n` & `=y` | `PASS 1` | `PASS 1` |
| Standard XTF `hvm64` and `pv64` `selftest` | `CONFIG_DEBUG=n` & `=y` | N/A | `Test result: SUCCESS` on both builds |
| Qubes R4.3 `4.19.6` `-Werror` build & `objdump` | `CONFIG_DEBUG=n` | `0xffff82d0402292fc` (`jne`) jumps to `ioreq_server_free_mfn` on `-EPERM` | `ioreq_server_free_mfn` only called when `bufioreq` allocation fails |

## Untested Scope

Defensive verification only: no cross-domain memory read/write or page reallocation exploit was executed against unpatched Xen, and the fix was not booted on bare-metal Xen hardware. Qubes `4.19.6` verification covers `-Werror` compilation, `git apply --check`, and `xen-syms` disassembly (live nested Xen runs used `staging` `fd1959f`).

## Artifacts

- `fix.patch`, `fix-4.19.patch` -- minimal 7-line patch on `xen/common/ioreq.c`
- `expu19v-ioreq-check-main.c`, `expu19v_set_target.c` -- non-control PV64 stubdomain XTF test and `set_target` helper
- `stock-debugn-dom0.log`, `stock-debugy-dom0.log` -- verbatim pre-fix live traces (`32752 -> 32751` while `mem_type=0`)
- `patched-01-debugn-dom0.log`, `patched-01-debugy-dom0.log` -- verbatim post-fix live traces (`32752 -> 32752` + XTF selftests)
- `objdump-ioreq_server_get_frame-*.txt` -- stock vs patched `xen-syms` disassembly on `staging` and Qubes `4.19.6`

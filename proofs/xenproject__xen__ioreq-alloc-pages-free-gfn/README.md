# Xen ioreq: a device model can make Xen free a page its guest still maps

A device model can make Xen free a RAM page of its HVM guest while the guest still maps the page read-write. It happens when a device-model stubdomain maps an IOREQ server through the legacy GFN interface (`XEN_DMOP_get_ioreq_server_info`) and then calls `XENMEM_acquire_resource(XENMEM_resource_ioreq_server)` on the same server. Xen then frees the target HVM guest's RAM page back to Xen's domheap, and that GFN stays mapped read-write (`p2m_ram_rw`) in the target guest's P2M and IOMMU.

The attacker is the device model of an HVM guest, such as a compromised QEMU in its stubdomain, which controls these calls for its target. The effect crosses from the device model into the hypervisor's heap. On stock `staging` the target's page count dropped from 32752 to 32751 while the GFN stayed `HVMMEM_ram_rw`. With the patch it stayed at 32752. No exploit of the freed page was attempted.

On 16 Dec 2026 the bug went to the Xen security team as a report without the patch on this page, as the Xen Project asks when a contributor can't sign off a patch ([Stefano Stabellini on xen-devel](https://lists.xenproject.org/archives/html/xen-devel/2026-12/msg01088.html)). The report cites a new run on a later `staging`, in [the record of 15 Dec](../xenproject__xen__kits-2026-12-15/README.md). The team acknowledged it privately that day. No advisory or fix is public yet ([upstream status, 18 Dec](../../advisories/UPSTREAM-STATUS.md)).

This path is independent of `QubesOS/qubes-issues#11325` (`hvm_add_ioreq_gfn()` P2M re-insertion after `XENMEM_decrease_reservation`) and remains unfixed even with the `#11325` patch applied.

## Results

Live tests compared stock `staging` (`fd1959f`) with `fix.patch` alone, using `CONFIG_DEBUG=n` and `CONFIG_DEBUG=y`:

| Check | Stock | Patched |
|---|---|---|
| target's pages, before and after | 32752, 32751 | 32752, 32752 |
| GFN type afterwards | RAM | RAM |
| test verdict | FAILURE | SUCCESS |
| normal ioreq lifecycle | `PASS 1` | `PASS 1` |
| XTF selftests | N/A | SUCCESS |

- `get_info` (`gfn=0xfeff0`) -> `XENMEM_acquire_resource`. Stock: `acq_rc=-1`, `pages_before=32752 -> pages_after=32751` (`delta=-1`), `mem_type_after=0` (`HVMMEM_ram_rw`). Patched: `acq_rc=-1`, `pages_before=32752 -> pages_after=32752` (`delta=0`), `mem_type_after=0`.
- Then the server is torn down. Stock: `destroy rc=0`, `final=32751` (`Test result: FAILURE`). Patched: `enable -> disable -> destroy` clean (`final=32752`, `Test result: SUCCESS`).
- The normal `acquire_resource` ioreq lifecycle (`create -> acquire -> enable -> destroy`) gives `PASS 1` on both.
- Both patched builds pass the XTF `hvm64` and `pv64` `selftest` (`Test result: SUCCESS`).

On the `CONFIG_DEBUG=y` stock build the page was freed with no `ASSERT` or `BUG_ON`, and the test still reported `Test result: FAILURE`.

On the Qubes R4.3 `4.19.6` tree (`CONFIG_DEBUG=n`), the `-Werror` build and `objdump` show the same path in the shipped code: in stock `xen-syms`, the `jne` at `0xffff82d0402292fc` jumps to `ioreq_server_free_mfn` on `-EPERM`. With the patch, `ioreq_server_free_mfn` is only called when the `bufioreq` allocation fails.

## The bug and the patch

Inside `ioreq_server_alloc_pages()` (`xen/common/ioreq.c:467-480`), `ioreq_server_alloc_mfn(s, false)` sees `!gfn_eq(iorp->gfn, INVALID_GFN)` and returns `-EPERM`. But `ioreq_server_alloc_pages()` runs `ioreq_server_free_mfn(s, false)` unconditionally on any non-zero `rc`.

`ioreq_server_free_mfn()` clears `iorp->page` and `iorp->va`, leaving `iorp->gfn` set. It drops `_PGC_allocated` via `put_page_alloc_ref()`, and drops the helper reference via `put_page_and_type()`, which frees the page to Xen's domheap. Because the server was not enabled, `hvm_remove_ioreq_gfn()` never removed the GFN from the target's P2M.

The patch moves `if ( rc ) ioreq_server_free_mfn(s, false);` inside the `bufioreq` allocation branch, so `s->ioreq` is only rolled back if `s->ioreq` was allocated and `s->bufioreq` then fails. It also adds `ASSERT(gfn_eq(iorp->gfn, INVALID_GFN))` in `ioreq_server_free_mfn()`.

## Environment and versions

- Upstream `xen.git` `staging`: `fd1959f8f6f5c9a7cb056eaae65884d9fa4824e4` (`Xen 4.23-unstable`), built with `CONFIG_DEBUG=n` and `CONFIG_DEBUG=y`, `gcc (Ubuntu 13.3.0-6ubuntu2~24.04.2) 13.3.0`.
- Upstream `xen.git` `stable-4.19`: `43da705865dda30f7edc7ed76710388f5d729e11`, built with the config of Qubes OS R4.3 `xen-hypervisor-4.19.6-7.fc41` (`# CONFIG_DEBUG is not set`, `# CONFIG_XSM is not set`, `CONFIG_IOREQ_SERVER=y`). The patch also passes `git apply --check` on the Qubes patched 4.19.6 tree.
- Live test harness: nested KVM QEMU (`-machine q35,accel=kvm -cpu host,+vmx -smp 4 -m 4096`) on a 2.70 GHz x86_64 host, KSM on at L0 (`host_ksm=1`, `dom0_ksm=0`).
- Attacker context: a non-control PV64 XTF stubdomain paired with a paused HVM target domain via `XEN_DOMCTL_set_target` (`XSM_DM_PRIV` under `# CONFIG_XSM is not set`).

## What was not covered

No cross-domain memory read/write or page reallocation exploit was run against unpatched Xen, and the fix was not booted on bare-metal Xen hardware. On the Qubes `4.19.6` tree the verification covers `-Werror` compilation, `git apply --check` and `xen-syms` disassembly. The live nested Xen runs used `staging` `fd1959f`.

## Files

- `fix.patch`, `fix-4.19.patch`: the minimal 7-line patch on `xen/common/ioreq.c`.
- `expu19v-ioreq-check-main.c`, `expu19v_set_target.c`: the non-control PV64 stubdomain XTF test and its `set_target` helper.
- `stock-debugn-dom0.log`, `stock-debugy-dom0.log`: the verbatim pre-fix live traces (`32752 -> 32751` while `mem_type=0`).
- `patched-01-debugn-dom0.log`, `patched-01-debugy-dom0.log`: the verbatim post-fix live traces (`32752 -> 32752` + XTF selftests).
- `objdump-ioreq_server_get_frame-*.txt`: stock and patched `xen-syms` disassembly on `staging` and Qubes `4.19.6`.

Models used: finding by a model the records don't name, patch by Gemini 4 Neon, code verification, builds and live tests by Claude Fable 5.2, page text rewritten on 18 Dec by Claude Opus 5.5 with text review by GPT 6.3 Astra.

Written with AI assistance.

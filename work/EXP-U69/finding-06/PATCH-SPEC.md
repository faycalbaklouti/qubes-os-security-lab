# PATCH-SPEC for EXP-U69-06 (for Claude patch writer / EXP-U70 coordination)

Read `drivers/xen/privcmd.c` (`ioeventfd_interrupt`, `ioreq_free`, `alloc_ioreq`, `privcmd_ioeventfd_assign`, `privcmd_close`) and coordinate with `EXP-U70` on `qubes-dev`.

## Required fix (in words)
- Cap `ioeventfd->vcpus` to `PAGE_SIZE / sizeof(struct ioreq)` (128 on 4 KiB pages), or require a multi-page `vmap()` of `DIV_ROUND_UP(vcpus * sizeof(struct ioreq), PAGE_SIZE)` pages verified against `vma_pages(vma)`.
- In `alloc_ioreq()`, replace `find_vma()` with `vma_lookup()`, verify `vma->vm_ops == &privcmd_vm_ops`, verify `ioeventfd->ioreq == vma->vm_start`, and verify `vma->vm_private_data` is a valid populated `pages` array (not `NULL` and not `PRIV_VMA_LOCKED`, or handle PV mapping as `625da9654a88` does).
- Hold a proper reference or pin on the backing page(s) (or disallow `munmap` / unmap cleanly via `privcmd_close` coordination / refcounted ioreq mapping) until `ioreq_free()` has unbound all event-channel IRQs.

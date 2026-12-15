# Xen PV: machine-to-physical entry written for a page that may already be freed. On hold.

Status: on hold. No patch kit.

For PV guests `guest_physmap_add_page()` writes the machine-to-physical (M2P)
entry of a page without holding a reference on it. Another vCPU of the same PV
guest can free the page in between, so the entry of a free page is left with a
guest-chosen value. That interleaving is possible by reading
(`xen/arch/x86/mm/physmap.c:23-50`, `xen/common/memory.c:392`).

What is missing is harm. The M2P table is read-only for guests, the next owner
of the page overwrites the entry when the page is mapped, and the one Xen-side
user we found (`paging_mark_dirty()`) checks the page owner first. For the
stale value to survive, free, reallocation and mapping by another domain all
have to fit into a window of a few instructions. We found no path from the
stale value to memory corruption or an information leak.

Evidence tier: source reading only. The earlier pthreads program in this
repository is a model of the race, not a test of Xen.

It needs a PV guest with two or more vCPUs. Qubes OS runs no such guests by
default.

Missing before anything is sent: a user of the wrong M2P value that harms Xen
or another domain, and a run on a booted Xen (for example an XTF PV test)
that hits the window. Advisory 22 should say "robustness issue, no security
impact demonstrated".

Staging commit `1c07278d9083` (special pages in `guest_remove_page()`) is about
shared-info and grant-table frames and does not change this path.

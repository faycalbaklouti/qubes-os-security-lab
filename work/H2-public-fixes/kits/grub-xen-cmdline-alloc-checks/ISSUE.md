Title: kern/xen/cmdline: allocation failures lead to NULL writes

If an allocation fails while grub_parse_xen_cmdline() builds the key/value lists, GRUB writes through a NULL pointer instead of returning an error. The code checks the `param_keys` / `param_vals` arrays after allocating an element, not the element itself, and `append_word_to_list()` bumps `words_count` before growing `ps->words`, so the cleanup loop walks a NULL array when that realloc fails.

This only matters when memory runs out while a Xen PV/PVH GRUB parses its command line, so it is a robustness fix with no known security impact.

How to check: compile the unchanged `grub-core/kern/xen/cmdline.c` against small shims that make allocation N fail (harness attached). On master (3f18b9a49) 16 of the 33 allocations of a sample parse crash under ASan; with the attached patch none do. GRUB itself was not built or booted.

The patch (attached, 12 insertions, 9 deletions) checks the new elements, allocates the two arrays with grub_calloc() so the cleanup loop never frees an uninitialized slot, and counts a word only after it has been stored.

I can't sign off on it (I write under a pseudonym), so I'm filing it as an issue rather than an MR. If it's useful, please carry it under your own name. It was prepared with the help of an AI coding assistant.

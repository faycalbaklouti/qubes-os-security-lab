#!/usr/bin/env python3
"""Build a userspace test program from the real free-list code in drivers/xen/grant-table.c."""
import re
import sys

FUNCS = [
    "static int get_free_entries(unsigned count)",
    "static int get_seq_entry_count(void)",
    "static int get_free_seq(unsigned int count)",
    "static int get_free_entries_seq(unsigned int count)",
    "static void do_free_callbacks(void)",
    "static inline void check_free_callbacks(void)",
    "static void put_free_entry_locked(grant_ref_t ref)",
    "static void put_free_entry(grant_ref_t ref)",
    "static void gnttab_set_free(unsigned int start, unsigned int n)",
    "void gnttab_free_grant_reference(grant_ref_t ref)",
    "void gnttab_free_grant_references(grant_ref_t head)",
    "void gnttab_free_grant_reference_seq(grant_ref_t head, unsigned int count)",
    "int gnttab_alloc_grant_references(u16 count, grant_ref_t *head)",
    "int gnttab_alloc_grant_reference_seq(unsigned int count, grant_ref_t *first)",
    "int gnttab_claim_grant_reference(grant_ref_t *private_head)",
    "void gnttab_release_grant_reference(grant_ref_t *private_head,",
    "static unsigned int gnttab_frames(unsigned int frames, unsigned int align)",
    "static int grow_gnttab_list(unsigned int more_frames)",
    "static int gnttab_expand(unsigned int req_entries)\n{",
]


def extract(src, sig):
    start = src.find(sig)
    if start < 0:
        sys.exit(f"signature not found: {sig!r}")
    end = src.find("\n}\n", start)
    return src[start:end + 3]


def globals_block(src):
    a = src.find("static grant_ref_t **gnttab_list;")
    b = src.find("static DEFINE_SPINLOCK(gnttab_list_lock);")
    block = src[a:b] + "static DEFINE_SPINLOCK(gnttab_list_lock);\n"
    block = re.sub(r"/\*.*?\*/", "", block, flags=re.S)
    return block


def macros_block(src):
    a = src.find("#define RPP")
    b = src.find("#define gnttab_entry(entry)")
    e = src.find("\n", b)
    return src[a:e + 1]


def main():
    path, harness, out = sys.argv[1], sys.argv[2], sys.argv[3]
    src = open(path).read()
    parts = [open(harness.replace("driver", "shim")).read(), globals_block(src),
             "static struct gnttab_free_callback *gnttab_free_callback_list;\n",
             "static int gnttab_expand(unsigned int req_entries);\n",
             macros_block(src)]
    for sig in FUNCS:
        parts.append(extract(src, sig))
    parts.append(open(harness).read())
    open(out, "w").write("\n".join(parts))


if __name__ == "__main__":
    main()

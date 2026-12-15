HARNESS = "/srv/qubes-lab/runs/completion-20261212/G-linux-rfc/harness/t_gntalloc.c"
G = "drivers/xen/gntalloc.c"
INCS = {
    "real_extracted.inc": [(G, "struct notify_info {"), (G, "struct gntalloc_gref {"),
                           (G, "struct gntalloc_file_private_data {")],
    "real_funcs.inc": [(G, "static void __del_gref("), (G, "static int add_grefs(")],
}
REFS = [("base", "c7e6e95444f8"), ("patched", "g-xen~1")]
TESTS = ["ok", "kzalloc_fail", "page_fail", "grant_fail"]

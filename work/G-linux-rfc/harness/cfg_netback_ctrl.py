HARNESS = "/srv/qubes-lab/runs/completion-20261212/G-linux-rfc/harness/t_netback_ctrl.c"
NB = "drivers/net/xen-netback/netback.c"
R = "include/xen/interface/io/ring.h"
INCS = {
    "real_extracted.inc": [
        (R, "#define XEN_RING_NR_UNCONSUMED_REQUESTS(_r)", "#define RING_HAS_UNCONSUMED_RESPONSES"),
        (R, "#define RING_HAS_UNCONSUMED_REQUESTS(_r)", "/* Direct access"),
        (R, "#define RING_REQUEST_PROD_OVERFLOW(_r, _prod)", "/* Ill-behaved backend"),
    ],
    "real_funcs.inc": [(NB, "re:static (void|int) xenvif_ctrl_action\\("),
                       (NB, "static bool xenvif_ctrl_work_todo("),
                       (NB, "irqreturn_t xenvif_ctrl_irq_fn(")],
}
REFS = [("base", "c7e6e95444f8"), ("patched", "g-netback")]
TESTS = ["normal", "bogus_prod"]

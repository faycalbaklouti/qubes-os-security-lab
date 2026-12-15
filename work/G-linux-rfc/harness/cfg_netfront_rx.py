HARNESS = "/srv/qubes-lab/runs/completion-20261212/G-linux-rfc/harness/t_netfront_rx.c"
N = "drivers/net/xen-netfront.c"
INCS = {
    "real_extracted.inc": [("include/xen/interface/io/netif.h", "struct xen_netif_rx_response {")],
    "real_funcs.inc": [
        (N, "static int xennet_rxidx("),
        (N, "static struct sk_buff *xennet_get_rx_skb("),
        (N, "static grant_ref_t xennet_get_rx_ref("),
        (N, "static void xennet_set_rx_rsp_cons("),
        (N, "static int xennet_get_responses("),
        (N, "static int xennet_fill_frags("),
    ],
}
REFS = [("base", "c7e6e95444f8"), ("patched", "g-netfront~1")]
TESTS = ["normal", "double_fetch"]

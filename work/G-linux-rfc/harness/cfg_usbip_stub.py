HARNESS = "/srv/qubes-lab/runs/completion-20261212/G-linux-rfc/harness/t_usbip_stub.c"
U = "drivers/usb/usbip/"
INCS = {
    "real_extracted.inc": [
        (U + "usbip_common.h", "struct usbip_header_basic {", "struct usbip_iso_packet_descriptor {"),
        (U + "stub.h", "struct stub_device {"),
        (U + "stub.h", "struct stub_priv {"),
        (U + "stub.h", "struct stub_unlink {"),
    ],
    "real_funcs.inc": [
        (U + "stub_tx.c", "void stub_enqueue_ret_unlink("),
        (U + "stub_tx.c", "void stub_complete("),
        (U + "stub_main.c", "void stub_free_priv_and_urb("),
        (U + "stub_main.c", "static struct stub_priv *stub_priv_pop_from_listhead("),
        (U + "stub_main.c", "static struct stub_priv *stub_priv_pop("),
        (U + "stub_main.c", "void stub_device_cleanup_urbs("),
        (U + "stub_rx.c", "static int stub_recv_cmd_unlink("),
        (U + "stub_rx.c", "static struct stub_priv *stub_priv_alloc("),
        (U + "stub_rx.c", "static void stub_recv_cmd_submit("),
    ],
}
REFS = [("base", "c7e6e95444f8"), ("patch1", "g-usbip-stub~2"),
        ("patch2", "g-usbip-stub~1"), ("patch3", "g-usbip-stub")]
TESTS = ["normal", "unlink_race", "unlink_sync", "submit_race", "alloc_fail_urb", "alloc_fail_array"]

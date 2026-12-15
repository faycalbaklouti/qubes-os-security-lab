HARNESS = "/srv/qubes-lab/runs/completion-20261212/G-linux-rfc/harness/t_vhci_unlink.c"
U = "drivers/usb/usbip/"
INCS = {
    "real_extracted.inc": [
        (U + "vhci.h", "struct vhci_priv {"),
        (U + "vhci.h", "struct vhci_unlink {"),
    ],
    "real_funcs.inc": [
        (U + "vhci_rx.c", "struct urb *pickup_urb_and_free_priv("),
        (U + "vhci_hcd.c", "static int vhci_urb_dequeue("),
        (U + "vhci_hcd.c", "static void vhci_cleanup_unlink_list(", "static void vhci_shutdown_connection("),
    ],
}
REFS = [("base", "c7e6e95444f8"), ("patched", "g-usbip-stub")]
TESTS = ["sent_unlinked", "not_unlinked", "unsent_unlinked"]

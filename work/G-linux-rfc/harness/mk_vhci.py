#!/usr/bin/env python3
import os
import subprocess
import sys

WT = sys.argv[1]
ENV = dict(os.environ, GIT_AUTHOR_NAME="faycalbaklouti", GIT_AUTHOR_EMAIL="uugzozefng@proton.me",
           GIT_COMMITTER_NAME="faycalbaklouti", GIT_COMMITTER_EMAIL="uugzozefng@proton.me",
           GIT_AUTHOR_DATE="2026-12-12T09:00:00+0000", GIT_COMMITTER_DATE="2026-12-12T09:00:00+0000")


def rep(path, old, new):
    p = os.path.join(WT, path)
    t = open(p).read()
    assert t.count(old) == 1, (path, old[:80], t.count(old))
    open(p, "w").write(t.replace(old, new, 1))


F = "drivers/usb/usbip/vhci_hcd.c"
rep(F, """static void vhci_device_unlink_cleanup(struct vhci_device *vdev)
{""", """/*
 * An unlinked URB cannot be dequeued again: usb_hcd_check_unlink_urb()
 * returns -EBUSY. vhci_cleanup_unlink_list() only finds URBs on priv_rx
 * that have an unlink request, so give back all other unlinked URBs here.
 */
static void vhci_giveback_unlinked_urbs(struct vhci_device *vdev,
					struct list_head *priv_list)
{
	struct vhci_hcd *vhci_hcd = vdev_to_vhci_hcd(vdev);
	struct usb_hcd *hcd = vhci_hcd_to_hcd(vhci_hcd);
	struct vhci *vhci = vhci_hcd->vhci;
	struct vhci_priv *priv;
	unsigned long flags;
	struct urb *urb;

	spin_lock_irqsave(&vhci->lock, flags);
	spin_lock(&vdev->priv_lock);
restart:
	list_for_each_entry(priv, priv_list, list) {
		urb = priv->urb;
		if (!urb->unlinked)
			continue;

		list_del(&priv->list);
		kfree(priv);
		urb->hcpriv = NULL;

		urb->status = -ENODEV;
		usb_hcd_unlink_urb_from_ep(hcd, urb);

		spin_unlock(&vdev->priv_lock);
		spin_unlock_irqrestore(&vhci->lock, flags);

		usb_hcd_giveback_urb(hcd, urb, urb->status);

		spin_lock_irqsave(&vhci->lock, flags);
		spin_lock(&vdev->priv_lock);
		goto restart;
	}
	spin_unlock(&vdev->priv_lock);
	spin_unlock_irqrestore(&vhci->lock, flags);
}

static void vhci_device_unlink_cleanup(struct vhci_device *vdev)
{""")
rep(F, """	/* give back URB of unanswered unlink request */
	vhci_cleanup_unlink_list(vdev, &vdev->unlink_rx);
}""", """	/* give back URB of unanswered unlink request */
	vhci_cleanup_unlink_list(vdev, &vdev->unlink_rx);

	/* give back unlinked URBs that were not sent or have no unlink */
	vhci_giveback_unlinked_urbs(vdev, &vdev->priv_tx);
	vhci_giveback_unlinked_urbs(vdev, &vdev->priv_rx);
}""")
subprocess.run(["git", "-C", WT, "commit", "-qa", "-F", "-"], text=True, env=ENV, check=True, input="""\
usbip: vhci_hcd: give back unlinked URBs that were never sent

When a driver unlinks a URB while the connection is up,
vhci_urb_dequeue() marks it with usb_hcd_check_unlink_urb() and queues
a CMD_UNLINK. If the connection goes down before vhci_tx has sent the
URB, vhci_cleanup_unlink_list() does not find it, because
pickup_urb_and_free_priv() only looks at priv_rx. The unlink entry is
freed and the URB stays on priv_tx.

Nothing gives that URB back later. The USB core flushes the endpoint
on disconnect and calls vhci_urb_dequeue() again, which now fails with
-EBUSY in usb_hcd_check_unlink_urb(). usb_kill_urb() in the driver and
usb_hcd_flush_endpoint() then wait forever. The same happens when the
GFP_ATOMIC allocation of the unlink request fails after the URB was
marked.

This can happen on a normal detach. A server that stops reading from
the socket makes it easy to hit, because vhci_tx then blocks with URBs
still queued.

After the unlink lists were processed, give back every URB on priv_tx
and priv_rx that is already marked as unlinked. URBs that are not
unlinked are still given back by vhci_urb_dequeue() when the USB core
flushes them.

Fixes: 258c81b341c8 ("usbip: give back URBs for unsent unlink requests during cleanup")
""")

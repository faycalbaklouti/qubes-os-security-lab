// SPDX-License-Identifier: GPL-2.0
/*
 * Test-only driver (lab use): submits one ISO IN URB with a NULL
 * transfer_buffer and two 32-byte scatterlist entries (64 bytes, one frame at
 * offset 0), the request shape Yongjin Lee described for the usbip_pad_iso()
 * SG regression, and logs how it completes.
 */
#include <linux/completion.h>
#include <linux/module.h>
#include <linux/scatterlist.h>
#include <linux/slab.h>
#include <linux/usb.h>

static void isosg_complete(struct urb *urb)
{
	complete(urb->context);
}

static void isosg_run(struct usb_device *udev)
{
	DECLARE_COMPLETION_ONSTACK(done);
	struct scatterlist sg[2];
	struct urb *urb;
	u8 *b0, *b1;
	int ret;

	b0 = kzalloc(32, GFP_KERNEL);
	b1 = kzalloc(32, GFP_KERNEL);
	urb = usb_alloc_urb(1, GFP_KERNEL);
	if (!b0 || !b1 || !urb)
		goto out;
	sg_init_table(sg, 2);
	sg_set_buf(&sg[0], b0, 32);
	sg_set_buf(&sg[1], b1, 32);
	urb->dev = udev;
	urb->pipe = usb_rcvisocpipe(udev, 1);
	urb->transfer_flags = URB_ISO_ASAP;
	urb->interval = 1;
	urb->transfer_buffer = NULL;
	urb->sg = sg;
	urb->num_sgs = 2;
	urb->transfer_buffer_length = 64;
	urb->number_of_packets = 1;
	urb->iso_frame_desc[0].offset = 0;
	urb->iso_frame_desc[0].length = 64;
	urb->complete = isosg_complete;
	urb->context = &done;
	ret = usb_submit_urb(urb, GFP_KERNEL);
	if (ret) {
		pr_info("ISOSG submit failed %d\n", ret);
		goto out;
	}
	if (!wait_for_completion_timeout(&done, msecs_to_jiffies(5000))) {
		usb_kill_urb(urb);
		pr_info("ISOSG timeout\n");
		goto out;
	}
	pr_info("ISOSG round status=%d actual_length=%u frame0_status=%d frame0_actual=%u frame0_offset=%u sg0=%*phN sg1=%*phN\n",
		urb->status, urb->actual_length, urb->iso_frame_desc[0].status,
		urb->iso_frame_desc[0].actual_length, urb->iso_frame_desc[0].offset,
		32, b0, 32, b1);
out:
	usb_free_urb(urb);
	kfree(b0);
	kfree(b1);
}

static int isosg_probe(struct usb_interface *intf, const struct usb_device_id *id)
{
	struct usb_device *udev = interface_to_usbdev(intf);
	int ret = usb_set_interface(udev, intf->cur_altsetting->desc.bInterfaceNumber, 1);

	pr_info("ISOSG probe set_interface=%d\n", ret);
	if (!ret)
		isosg_run(udev);
	return 0;
}

static void isosg_disconnect(struct usb_interface *intf)
{
}

static const struct usb_device_id isosg_ids[] = {
	{ USB_DEVICE(0x1209, 0x7503) },
	{ }
};
MODULE_DEVICE_TABLE(usb, isosg_ids);

static struct usb_driver isosg_driver = {
	.name = "isosg_test",
	.probe = isosg_probe,
	.disconnect = isosg_disconnect,
	.id_table = isosg_ids,
};
module_usb_driver(isosg_driver);
MODULE_LICENSE("GPL");
MODULE_DESCRIPTION("usbip SG ISO IN regression test (lab only)");

// End-to-end live USB/IP client test & regression helper for Linux usbip 1/4..4/4.
#define _GNU_SOURCE
#include <dirent.h>
#include <errno.h>
#include <fcntl.h>
#include <linux/usb/ch9.h>
#include <linux/usbdevice_fs.h>
#include <poll.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/ioctl.h>
#include <sys/time.h>
#include <sys/types.h>
#include <sys/wait.h>
#include <time.h>
#include <unistd.h>

struct gzero_dev {
	char path[1024];
	int fd;
	int iface;
	unsigned char ep_in;
	unsigned char ep_out;
};

static uint64_t now_ms(void)
{
	struct timespec ts;
	clock_gettime(CLOCK_MONOTONIC, &ts);
	return (uint64_t)ts.tv_sec * 1000ULL + (uint64_t)ts.tv_nsec / 1000000ULL;
}

static int parse_and_open_gzero(const char *path, struct gzero_dev *out)
{
	unsigned char desc[4096];
	int fd = open(path, O_RDWR);
	if (fd < 0)
		return -1;
	ssize_t n = read(fd, desc, sizeof(desc));
	if (n < (ssize_t)sizeof(struct usb_device_descriptor)) {
		close(fd);
		return -1;
	}
	struct usb_device_descriptor *dd = (struct usb_device_descriptor *)desc;
	if (dd->bDescriptorType != USB_DT_DEVICE ||
	    dd->idVendor != 0x0525 ||
	    (dd->idProduct != 0xa4a0 && dd->idProduct != 0xa4a4)) {
		close(fd);
		return -1;
	}

	int iface = -1;
	unsigned char ep_in = 0, ep_out = 0;
	ssize_t off = dd->bLength;
	while (off + 2 <= n) {
		unsigned char blen = desc[off];
		unsigned char btype = desc[off + 1];
		if (blen < 2 || off + blen > n)
			break;
		if (btype == USB_DT_INTERFACE && blen >= sizeof(struct usb_interface_descriptor)) {
			struct usb_interface_descriptor *id = (struct usb_interface_descriptor *)(desc + off);
			if (iface < 0 && id->bNumEndpoints >= 2)
				iface = id->bInterfaceNumber;
		} else if (btype == USB_DT_ENDPOINT && blen >= USB_DT_ENDPOINT_SIZE && iface >= 0) {
			struct usb_endpoint_descriptor *ed = (struct usb_endpoint_descriptor *)(desc + off);
			if ((ed->bmAttributes & USB_ENDPOINT_XFERTYPE_MASK) == USB_ENDPOINT_XFER_BULK) {
				if ((ed->bEndpointAddress & USB_DIR_IN) && !ep_in)
					ep_in = ed->bEndpointAddress;
				else if (!(ed->bEndpointAddress & USB_DIR_IN) && !ep_out)
					ep_out = ed->bEndpointAddress;
			}
		}
		if (ep_in && ep_out)
			break;
		off += blen;
	}
	if (iface < 0 || !ep_in || !ep_out) {
		close(fd);
		return -1;
	}

	struct usbdevfs_ioctl disc = {
		.ifno = iface,
		.ioctl_code = USBDEVFS_DISCONNECT,
		.data = NULL,
	};
	(void)ioctl(fd, USBDEVFS_IOCTL, &disc);

	unsigned int ifnum = (unsigned int)iface;
	if (ioctl(fd, USBDEVFS_CLAIMINTERFACE, &ifnum) < 0) {
		perror("USBDEVFS_CLAIMINTERFACE");
		close(fd);
		return -1;
	}

	memset(out, 0, sizeof(*out));
	snprintf(out->path, sizeof(out->path), "%s", path);
	out->fd = fd;
	out->iface = iface;
	out->ep_in = ep_in;
	out->ep_out = ep_out;
	return 0;
}

static int find_gzero(struct gzero_dev *out)
{
	DIR *bdir = opendir("/dev/bus/usb");
	if (!bdir) {
		perror("opendir /dev/bus/usb");
		return -1;
	}
	struct dirent *be;
	while ((be = readdir(bdir)) != NULL) {
		if (be->d_name[0] == '.')
			continue;
		char bpath[512];
		snprintf(bpath, sizeof(bpath), "/dev/bus/usb/%s", be->d_name);
		DIR *ddir = opendir(bpath);
		if (!ddir)
			continue;
		struct dirent *de;
		while ((de = readdir(ddir)) != NULL) {
			if (de->d_name[0] == '.')
				continue;
			char dpath[1024];
			snprintf(dpath, sizeof(dpath), "%s/%s", bpath, de->d_name);
			if (parse_and_open_gzero(dpath, out) == 0) {
				closedir(ddir);
				closedir(bdir);
				printf("Found g_zero at %s (iface=%d ep_in=0x%02x ep_out=0x%02x)\n",
				       out->path, out->iface, out->ep_in, out->ep_out);
				fflush(stdout);
				return 0;
			}
		}
		closedir(ddir);
	}
	closedir(bdir);
	fprintf(stderr, "g_zero (0525:a4a0) not found under /dev/bus/usb\n");
	return -1;
}

static int reap_one_timeout(int fd, struct usbdevfs_urb **reaped_out, int timeout_ms)
{
	uint64_t deadline = now_ms() + (uint64_t)timeout_ms;
	for (;;) {
		struct usbdevfs_urb *r = NULL;
		if (ioctl(fd, USBDEVFS_REAPURBNDELAY, &r) == 0) {
			if (reaped_out)
				*reaped_out = r;
			return 0;
		}
		if (errno != EAGAIN)
			return -1;
		if (now_ms() >= deadline) {
			errno = ETIMEDOUT;
			return -1;
		}
		struct pollfd pfd = { .fd = fd, .events = POLLOUT | POLLWRNORM | POLLERR | POLLHUP };
		(void)poll(&pfd, 1, 5);
	}
}

static int run_patch1_loopback(struct gzero_dev *gz, int iters, int delay_us)
{
	unsigned char buf[512];
	int submitted = 0, unlinked = 0, reaped = 0;

	for (int i = 0; i < iters; i++) {
		struct usbdevfs_urb urb;
		memset(&urb, 0, sizeof(urb));
		urb.type = USBDEVFS_URB_TYPE_BULK;
		urb.endpoint = gz->ep_in;
		urb.buffer = buf;
		urb.buffer_length = sizeof(buf);

		if (ioctl(gz->fd, USBDEVFS_SUBMITURB, &urb) < 0) {
			printf("iter %d: SUBMITURB stopped: %s\n", i, strerror(errno));
			break;
		}
		submitted++;
		if (delay_us > 0)
			usleep((useconds_t)delay_us);
		if (ioctl(gz->fd, USBDEVFS_DISCARDURB, &urb) == 0)
			unlinked++;
		struct usbdevfs_urb *r = NULL;
		if (reap_one_timeout(gz->fd, &r, 2000) < 0) {
			printf("iter %d: REAPURB stopped: %s\n", i, strerror(errno));
			break;
		}
		reaped++;
	}
	printf("patch1_loopback summary: target=%d submitted=%d unlinked=%d reaped=%d delay_us=%d\n",
	       iters, submitted, unlinked, reaped, delay_us);
	return (reaped == iters) ? 0 : 1;
}

static int run_patch1_race(struct gzero_dev *gz, int iters)
{
	unsigned char buf[4096];
	int submitted = 0, discard_ok = 0, reaped = 0;
	unsigned int seed = 0x12345678U;

	for (int i = 0; i < iters; i++) {
		struct usbdevfs_urb urb;
		memset(&urb, 0, sizeof(urb));
		urb.type = USBDEVFS_URB_TYPE_BULK;
		urb.endpoint = (i & 1) ? gz->ep_in : gz->ep_out;
		urb.buffer = buf;
		urb.buffer_length = sizeof(buf);

		if (ioctl(gz->fd, USBDEVFS_SUBMITURB, &urb) < 0) {
			printf("iter %d: SUBMITURB stopped: %s\n", i, strerror(errno));
			break;
		}
		submitted++;
		seed = seed * 1103515245U + 12345U;
		unsigned int wait_us = (seed >> 16) % 300U;
		if (wait_us > 0)
			usleep(wait_us);
		if (ioctl(gz->fd, USBDEVFS_DISCARDURB, &urb) == 0)
			discard_ok++;
		struct usbdevfs_urb *r = NULL;
		if (reap_one_timeout(gz->fd, &r, 2000) < 0) {
			printf("iter %d: REAPURB stopped: %s\n", i, strerror(errno));
			break;
		}
		reaped++;
	}
	printf("patch1_race summary: target=%d submitted=%d discard_ok=%d reaped=%d\n",
	       iters, submitted, discard_ok, reaped);
	return (reaped == iters) ? 0 : 1;
}

static int run_patch2_clear_halt(struct gzero_dev *gz, int iters)
{
	int ok = 0;
	for (int i = 0; i < iters; i++) {
		unsigned int ep = gz->ep_in;
		if (ioctl(gz->fd, USBDEVFS_CLEAR_HALT, &ep) < 0) {
			printf("iter %d: CLEAR_HALT failed: %s\n", i, strerror(errno));
			break;
		}
		ok++;
	}
	printf("patch2_clear_halt summary: target=%d completed=%d\n", iters, ok);
	return (ok == iters) ? 0 : 1;
}


static int run_patch3_zero_ctrl(struct gzero_dev *gz)
{
	struct {
		struct usb_ctrlrequest setup;
	} __attribute__((packed)) req;
	memset(&req, 0, sizeof(req));
	req.setup.bRequestType = USB_DIR_OUT | USB_TYPE_VENDOR | USB_RECIP_DEVICE;
	req.setup.bRequest = 0x99;
	req.setup.wValue = 0;
	req.setup.wIndex = 0;
	req.setup.wLength = 0;

	struct usbdevfs_urb urb;
	memset(&urb, 0, sizeof(urb));
	urb.type = USBDEVFS_URB_TYPE_CONTROL;
	urb.endpoint = 0;
	urb.buffer = &req;
	urb.buffer_length = sizeof(req);

	if (ioctl(gz->fd, USBDEVFS_SUBMITURB, &urb) < 0) {
		perror("SUBMITURB zero_ctrl");
		return 1;
	}
	struct usbdevfs_urb *r = NULL;
	int rc = reap_one_timeout(gz->fd, &r, 4000);
	printf("patch3_zero_ctrl: reap_rc=%d status=%d errno=%d\n",
	       rc, r ? r->status : -999, rc < 0 ? errno : 0);
	return 0;
}

static int run_patch3_one_urb(struct gzero_dev *gz)
{
	unsigned char buf[512];
	struct usbdevfs_urb urb;
	memset(&urb, 0, sizeof(urb));
	urb.type = USBDEVFS_URB_TYPE_BULK;
	urb.endpoint = gz->ep_in;
	urb.buffer = buf;
	urb.buffer_length = sizeof(buf);

	if (ioctl(gz->fd, USBDEVFS_SUBMITURB, &urb) < 0) {
		perror("SUBMITURB");
		return 1;
	}
	struct usbdevfs_urb *r = NULL;
	int rc = reap_one_timeout(gz->fd, &r, 4000);
	printf("patch3_one_urb: reap_rc=%d status=%d errno=%d\n",
	       rc, r ? r->status : -999, rc < 0 ? errno : 0);
	return 0;
}

static int pid_in_sendmsg_wait(int pid)
{
	char p[128], buf[2048];
	snprintf(p, sizeof(p), "/proc/%d/stack", pid);
	int fd = open(p, O_RDONLY);
	if (fd < 0)
		return 0;
	ssize_t n = read(fd, buf, sizeof(buf) - 1);
	close(fd);
	if (n <= 0)
		return 0;
	buf[n] = '\0';
	return (strstr(buf, "sk_stream_wait_memory") != NULL ||
		strstr(buf, "tcp_sendmsg") != NULL);
}

static int any_task_in_usb_kill_urb(char *who, size_t wholen)
{
	DIR *d = opendir("/proc");
	if (!d)
		return 0;
	struct dirent *e;
	while ((e = readdir(d)) != NULL) {
		if (e->d_name[0] < '0' || e->d_name[0] > '9')
			continue;
		char sp[512], sbuf[2048];
		snprintf(sp, sizeof(sp), "/proc/%s/stack", e->d_name);
		int fd = open(sp, O_RDONLY);
		if (fd < 0)
			continue;
		ssize_t n = read(fd, sbuf, sizeof(sbuf) - 1);
		close(fd);
		if (n <= 0)
			continue;
		sbuf[n] = '\0';
		if (strstr(sbuf, "usb_kill_urb") != NULL) {
			char cp[512], cbuf[128] = {0};
			snprintf(cp, sizeof(cp), "/proc/%s/comm", e->d_name);
			int cfd = open(cp, O_RDONLY);
			if (cfd >= 0) {
				ssize_t cn = read(cfd, cbuf, sizeof(cbuf) - 1);
				close(cfd);
				if (cn > 0 && cbuf[cn - 1] == '\n')
					cbuf[cn - 1] = '\0';
			}
			snprintf(who, wholen, "pid=%s comm=%s", e->d_name, cbuf);
			closedir(d);
			return 1;
		}
	}
	closedir(d);
	return 0;
}

static int run_patch4_unsent_unlink(struct gzero_dev *gz, int vhci_tx_pid)
{
	enum { MAX_URBS = 512, BUF_SZ = 16384 };
	struct usbdevfs_urb *urbs = calloc(MAX_URBS + 1, sizeof(*urbs));
	unsigned char *buf = calloc(1, BUF_SZ);
	if (!urbs || !buf) {
		perror("calloc");
		return 1;
	}
	memset(buf, 0x42, BUF_SZ);

	int count = 0;
	int blocked = 0;
	for (int i = 0; i < MAX_URBS; i++) {
		urbs[i].type = USBDEVFS_URB_TYPE_BULK;
		urbs[i].endpoint = gz->ep_out;
		urbs[i].buffer = buf;
		urbs[i].buffer_length = BUF_SZ;
		if (ioctl(gz->fd, USBDEVFS_SUBMITURB, &urbs[i]) < 0) {
			perror("SUBMITURB filler");
			break;
		}
		count++;
		if ((i % 8) == 7) {
			usleep(5000);
			if (pid_in_sendmsg_wait(vhci_tx_pid)) {
				blocked = 1;
				break;
			}
		}
	}
	if (!blocked) {
		usleep(50000);
		blocked = pid_in_sendmsg_wait(vhci_tx_pid);
	}
	printf("Filler URBs submitted=%d, vhci_tx(pid=%d) blocked_in_sendmsg=%d\n",
	       count, vhci_tx_pid, blocked);
	if (!blocked) {
		fprintf(stderr, "ERROR: vhci_tx did not block in kernel_sendmsg\n");
		return 1;
	}

	// Submit one more URB guaranteed to remain unsent on vdev->priv_tx, then unlink it.
	struct usbdevfs_urb *unsent = &urbs[count];
	unsent->type = USBDEVFS_URB_TYPE_BULK;
	unsent->endpoint = gz->ep_out;
	unsent->buffer = buf;
	unsent->buffer_length = BUF_SZ;
	if (ioctl(gz->fd, USBDEVFS_SUBMITURB, unsent) < 0) {
		perror("SUBMITURB unsent");
		return 1;
	}
	count++;
	// Fork a child to call USBDEVFS_DISCARDURB (which enters usb_kill_urb -> vhci_urb_dequeue
	// marking unsent->unlinked while unsent is still on vdev->priv_tx, then waits for giveback).
	fflush(stdout);
	pid_t dpid = fork();
	if (dpid == 0) {
		int drc = ioctl(gz->fd, USBDEVFS_DISCARDURB, unsent);
		_exit(drc == 0 ? 0 : 1);
	}
	// Wait 250 ms so DISCARDURB has called vhci_urb_dequeue() and entered usb_kill_urb().
	usleep(250000);

	uint64_t t0 = now_ms();
	int sys_rc = -1;
	int dfd = open("/sys/devices/platform/vhci_hcd.0/detach", O_WRONLY);
	if (dfd >= 0) {
		if (write(dfd, "0\n", 2) == 2)
			sys_rc = 0;
		close(dfd);
	}
	uint64_t detach_sysfs_ms = now_ms() - t0;
	printf("vhci sysfs detach port 0 returned rc=%d in %llu ms; waiting for DISCARDURB child & URB givebacks...\n",
	       sys_rc, (unsigned long long)detach_sysfs_ms);
	fflush(stdout);

	int child_done = 0, child_rc = -1;
	int reaped = 0, unsent_reaped = 0, unsent_status = 0;
	uint64_t deadline = now_ms() + 4000ULL;
	while ((reaped < count || !child_done) && now_ms() < deadline) {
		if (!child_done) {
			int st = 0;
			pid_t w = waitpid(dpid, &st, WNOHANG);
			if (w == dpid) {
				child_done = 1;
				child_rc = WIFEXITED(st) ? WEXITSTATUS(st) : -2;
			}
		}
		struct usbdevfs_urb *r = NULL;
		if (ioctl(gz->fd, USBDEVFS_REAPURBNDELAY, &r) == 0) {
			reaped++;
			if (r == unsent) {
				unsent_reaped = 1;
				unsent_status = r->status;
			}
			continue;
		}
		usleep(15000);
	}
	uint64_t total_ms = now_ms() - t0;
	char hung_who[512] = "none";
	int hung = any_task_in_usb_kill_urb(hung_who, sizeof(hung_who));
	printf("patch4_unsent_unlink summary: total_urbs=%d reaped=%d unsent_reaped=%d unsent_status=%d discard_child_done=%d discard_child_rc=%d elapsed_ms=%llu task_stuck_in_usb_kill_urb=%d (%s)\n",
	       count, reaped, unsent_reaped, unsent_status, child_done, child_rc, (unsigned long long)total_ms, hung, hung_who);
	fflush(stdout);
	return (reaped == count && unsent_reaped && child_done && !hung) ? 0 : 2;
}

static int run_loopback_verify(struct gzero_dev *gz, int blocks)
{
	unsigned char tx[4096], rx[4096];
	for (int b = 0; b < blocks; b++) {
		for (size_t j = 0; j < sizeof(tx); j++)
			tx[j] = (unsigned char)((b * 131U + j * 17U + 0x5aU) & 0xffU);
		memset(rx, 0, sizeof(rx));

		struct usbdevfs_bulktransfer out_bt = {
			.ep = gz->ep_out,
			.len = sizeof(tx),
			.timeout = 5000,
			.data = tx,
		};
		int w = ioctl(gz->fd, USBDEVFS_BULK, &out_bt);
		if (w != (int)sizeof(tx)) {
			fprintf(stderr, "block %d: BULK OUT returned %d (%s)\n", b, w, strerror(errno));
			return 1;
		}
		struct usbdevfs_bulktransfer in_bt = {
			.ep = gz->ep_in,
			.len = sizeof(rx),
			.timeout = 5000,
			.data = rx,
		};
		int r = ioctl(gz->fd, USBDEVFS_BULK, &in_bt);
		if (r != (int)sizeof(rx)) {
			fprintf(stderr, "block %d: BULK IN returned %d (%s)\n", b, r, strerror(errno));
			return 1;
		}
		if (memcmp(tx, rx, sizeof(tx)) != 0) {
			fprintf(stderr, "block %d: DATA MISMATCH!\n", b);
			return 1;
		}
	}
	printf("loopback_verify PASS: %d x 4096-byte blocks (%d bytes) matched byte-for-byte\n",
	       blocks, blocks * 4096);
	return 0;
}

int main(int argc, char **argv)
{
	if (argc < 2) {
		fprintf(stderr, "usage: %s <mode> [args...]\n", argv[0]);
		return 1;
	}
	const char *mode = argv[1];
	struct gzero_dev gz;
	if (find_gzero(&gz) < 0)
		return 1;

	int rc = 1;
	if (!strcmp(mode, "patch1_loopback")) {
		int iters = argc > 2 ? atoi(argv[2]) : 500;
		int delay_us = argc > 3 ? atoi(argv[3]) : 1000;
		rc = run_patch1_loopback(&gz, iters, delay_us);
	} else if (!strcmp(mode, "patch1_race")) {
		int iters = argc > 2 ? atoi(argv[2]) : 2000;
		rc = run_patch1_race(&gz, iters);
	} else if (!strcmp(mode, "patch2_clear_halt")) {
		int iters = argc > 2 ? atoi(argv[2]) : 500;
		rc = run_patch2_clear_halt(&gz, iters);
	} else if (!strcmp(mode, "patch3_zero_ctrl")) {
		rc = run_patch3_zero_ctrl(&gz);
	} else if (!strcmp(mode, "patch3_one_urb")) {
		rc = run_patch3_one_urb(&gz);
	} else if (!strcmp(mode, "patch4_unsent_unlink")) {
		int pid = argc > 2 ? atoi(argv[2]) : 0;
		if (pid <= 0) {
			fprintf(stderr, "patch4_unsent_unlink requires <vhci_tx_pid>\n");
			return 1;
		}
		rc = run_patch4_unsent_unlink(&gz, pid);
	} else if (!strcmp(mode, "loopback_verify")) {
		int blocks = argc > 2 ? atoi(argv[2]) : 64;
		rc = run_loopback_verify(&gz, blocks);
	} else {
		fprintf(stderr, "unknown mode: %s\n", mode);
		rc = 1;
	}
	close(gz.fd);
	return rc;
}

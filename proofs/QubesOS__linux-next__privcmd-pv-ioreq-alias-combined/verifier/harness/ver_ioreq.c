#define __XEN_TOOLS__ 1
#include <errno.h>
#include <fcntl.h>
#include <inttypes.h>
#include <poll.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/eventfd.h>
#include <sys/ioctl.h>
#include <sys/mman.h>
#include <unistd.h>

#include <xendevicemodel.h>
#include <xenevtchn.h>
#include <xenforeignmemory.h>
#include <xen/hvm/dm_op.h>
#include <xen/hvm/ioreq.h>
#include <xen/memory.h>

struct privcmd_ioeventfd_u {
	uint64_t ioreq;
	uint64_t ports;
	uint64_t addr;
	uint32_t addr_len;
	uint32_t event_fd;
	uint32_t vcpus;
	uint32_t vq;
	uint32_t flags;
	uint16_t dom;
	uint8_t pad[2];
};
#define IOCTL_PRIVCMD_IOEVENTFD_U _IOW('P', 9, struct privcmd_ioeventfd_u)
#define PRIVCMD_IOEVENTFD_FLAG_DEASSIGN_U (1u << 0)

#define MMIO_BASE 0x200000000ULL
#define MMIO_SIZE 0x1000ULL
#define MARKER 0x56455237304d4b52ULL
#define MARKER_SLOT 100

static void die(const char *what)
{
	fprintf(stderr, "FAIL %s: %s\n", what, strerror(errno));
	exit(1);
}

static void poke_debugfs(const char *path, unsigned long val)
{
	int fd = open(path, O_WRONLY);
	char buf[32];
	int n;

	if (fd < 0)
		return;
	n = snprintf(buf, sizeof(buf), "%#lx", val);
	if (write(fd, buf, n) != n)
		fprintf(stderr, "write %s failed: %s\n", path, strerror(errno));
	close(fd);
}

int main(int argc, char **argv)
{
	if (argc < 4) {
		fprintf(stderr, "usage: %s DOMID VCPUS KICKS\n", argv[0]);
		return 2;
	}
	domid_t domid = atoi(argv[1]);
	unsigned int vcpus = atoi(argv[2]);
	int kicks = atoi(argv[3]);

	xendevicemodel_handle *dmod = xendevicemodel_open(NULL, 0);
	xenforeignmemory_handle *fmem = xenforeignmemory_open(NULL, 0);
	xenevtchn_handle *xce = xenevtchn_open(NULL, 0);
	if (!dmod || !fmem || !xce)
		die("open xen handles");

	ioservid_t id;
	if (xendevicemodel_create_ioreq_server(dmod, domid, HVM_IOREQSRV_BUFIOREQ_OFF, &id))
		die("create_ioreq_server");

	void *page = NULL;
	xenforeignmemory_resource_handle *res =
		xenforeignmemory_map_resource(fmem, domid, XENMEM_resource_ioreq_server, id,
					      XENMEM_resource_ioreq_server_frame_ioreq(0), 1,
					      &page, PROT_READ | PROT_WRITE, 0);
	if (!res)
		die("map_resource");

	if (xendevicemodel_map_io_range_to_ioreq_server(dmod, domid, id, 1, MMIO_BASE,
						       MMIO_BASE + MMIO_SIZE - 1))
		die("map_io_range");
	if (xendevicemodel_set_ioreq_server_state(dmod, domid, id, 1))
		die("set_state");

	shared_iopage_t *iop = page;
	uint32_t *ports = calloc(vcpus, sizeof(*ports));
	for (unsigned int i = 0; i < vcpus; i++) {
		xenevtchn_port_or_error_t p =
			xenevtchn_bind_interdomain(xce, domid, iop->vcpu_ioreq[i].vp_eport);
		if (p < 0)
			die("bind_interdomain");
		ports[i] = p;
	}

	volatile uint64_t *marker = (volatile uint64_t *)&iop->vcpu_ioreq[MARKER_SLOT].addr;
	*marker = MARKER;

	poke_debugfs("/sys/kernel/debug/ver_user", (unsigned long)page);

	if (getenv("VER_PAUSE")) {
		char go[16];
		printf("MAPPED_PAUSED\n");
		fflush(stdout);
		if (!fgets(go, sizeof(go), stdin))
			go[0] = 0;
	}

	int privcmd = open("/dev/xen/privcmd", O_RDWR | O_CLOEXEC);
	if (privcmd < 0)
		die("open privcmd");
	int kick = eventfd(0, EFD_CLOEXEC | EFD_NONBLOCK);
	struct privcmd_ioeventfd_u op = {
		.ioreq = (uintptr_t)page,
		.ports = (uintptr_t)ports,
		.addr = MMIO_BASE,
		.addr_len = 4,
		.event_fd = kick,
		.vcpus = vcpus,
		.vq = 0,
		.dom = domid,
	};
	if (ioctl(privcmd, IOCTL_PRIVCMD_IOEVENTFD_U, &op))
		die("ioeventfd assign");
	printf("ASSIGNED dom=%u ioservid=%u ioreq_va=%p ports=%u\n", domid, id, page, ports[0]);
	fflush(stdout);

	poke_debugfs("/sys/kernel/debug/ver_user", (unsigned long)page);

	int got = 0, served = 0, payload_got = 0;
	struct pollfd pfd[2] = {
		{ .fd = kick, .events = POLLIN },
		{ .fd = xenevtchn_fd(xce), .events = POLLIN },
	};
	for (int waited_ms = 0; (got < kicks || payload_got < 1) && waited_ms < 120000;) {
		int pr = poll(pfd, 2, 1000);
		if (pr <= 0) {
			waited_ms += 1000;
			continue;
		}
		if (pfd[0].revents & POLLIN) {
			uint64_t n;
			if (read(kick, &n, sizeof(n)) == sizeof(n)) {
				got += n;
				printf("KICK count=%" PRIu64 " total=%d\n", n, got);
				fflush(stdout);
			}
		}
		if (!(pfd[1].revents & POLLIN))
			continue;
		xenevtchn_port_or_error_t port = xenevtchn_pending(xce);
		if (port < 0)
			continue;
		xenevtchn_unmask(xce, port);
		for (unsigned int i = 0; i < vcpus; i++) {
			ioreq_t *req = &iop->vcpu_ioreq[i];

			if (ports[i] != (uint32_t)port || req->state != STATE_IOREQ_READY)
				continue;
			__sync_synchronize();
			if (req->type == IOREQ_TYPE_COPY && req->addr == MMIO_BASE + 0x50)
				continue;
			printf("USERSPACE_IOREQ vcpu=%u addr=%#" PRIx64 " data=%#" PRIx64 " size=%u dir=%u\n",
			       i, (uint64_t)req->addr, (uint64_t)req->data, req->size, req->dir);
			fflush(stdout);
			req->state = STATE_IOREQ_INPROCESS;
			if (req->dir == IOREQ_READ && !req->data_is_ptr)
				req->data = 0;
			__sync_synchronize();
			req->state = STATE_IORESP_READY;
			xenevtchn_notify(xce, port);
			served++;
			if (req->type == IOREQ_TYPE_COPY && req->addr == MMIO_BASE + 0x0d0) payload_got++;
		}
	}
	printf("USERSPACE_SERVED_IOREQS %d\n", served);
	printf("KICKS_RECEIVED %d of %d\n", got, kicks);
	printf("WAITING_FOR_ENTER\n");
	fflush(stdout);

	char line[16];
	if (!fgets(line, sizeof(line), stdin))
		line[0] = 0;
	printf("MARKER_AFTER %#" PRIx64 " (expected %#" PRIx64 ")\n", (uint64_t)*marker, (uint64_t)MARKER);
	fflush(stdout);

	op.flags = PRIVCMD_IOEVENTFD_FLAG_DEASSIGN_U;
	if (ioctl(privcmd, IOCTL_PRIVCMD_IOEVENTFD_U, &op))
		fprintf(stderr, "deassign failed: %s\n", strerror(errno));
	else
		printf("DEASSIGNED\n");
	xendevicemodel_set_ioreq_server_state(dmod, domid, id, 0);
	xenforeignmemory_unmap_resource(fmem, res);
	xendevicemodel_destroy_ioreq_server(dmod, domid, id);
	printf("CLEANED_UP\n");
	return 0;
}

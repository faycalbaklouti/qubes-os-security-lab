#define __XEN_TOOLS__ 1
#include <errno.h>
#include <fcntl.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/mman.h>
#include <unistd.h>

#include <xendevicemodel.h>
#include <xenforeignmemory.h>
#include <xen/hvm/dm_op.h>
#include <xen/memory.h>

static void poke(const char *path, unsigned long v)
{
	int fd = open(path, O_WRONLY);
	char b[32];
	int n;

	if (fd < 0)
		return;
	n = snprintf(b, sizeof(b), "%#lx", v);
	if (write(fd, b, n) != n)
		perror("write debugfs");
	close(fd);
}

int main(int argc, char **argv)
{
	if (argc < 2)
		return 2;
	domid_t domid = atoi(argv[1]);
	xendevicemodel_handle *dmod = xendevicemodel_open(NULL, 0);
	xenforeignmemory_handle *fmem = xenforeignmemory_open(NULL, 0);
	if (!dmod || !fmem) {
		perror("open xen handles");
		return 1;
	}
	int pfd = open("/dev/xen/privcmd", O_RDWR);
	void *p_off1 = mmap(NULL, 4096, PROT_READ | PROT_WRITE, MAP_SHARED, pfd, 4096);
	void *p_off2 = mmap(NULL, 4096, PROT_READ | PROT_WRITE, MAP_SHARED, pfd, 8192);
	ioservid_t id1;
	void *p1 = NULL;
	if (xendevicemodel_create_ioreq_server(dmod, domid, HVM_IOREQSRV_BUFIOREQ_OFF, &id1)) {
		perror("create");
		return 1;
	}
	xenforeignmemory_resource_handle *r1 =
		xenforeignmemory_map_resource(fmem, domid, XENMEM_resource_ioreq_server, id1,
					      XENMEM_resource_ioreq_server_frame_ioreq(0), 1,
					      &p1, PROT_READ | PROT_WRITE, 0);
	if (!r1) {
		perror("map_resource");
		return 1;
	}
	printf("IMMAP_MAPPED p_off1=%p p_off2=%p p1=%p\n", p_off1, p_off2, p1);
	fflush(stdout);
	poke("/sys/kernel/debug/ver_immap", (unsigned long)p1);
	if (p_off1 != MAP_FAILED)
		munmap(p_off1, 4096);
	if (p_off2 != MAP_FAILED)
		munmap(p_off2, 4096);
	close(pfd);
	xenforeignmemory_unmap_resource(fmem, r1);
	xendevicemodel_destroy_ioreq_server(dmod, domid, id1);
	printf("IMMAP_DONE\n");
	return 0;
}

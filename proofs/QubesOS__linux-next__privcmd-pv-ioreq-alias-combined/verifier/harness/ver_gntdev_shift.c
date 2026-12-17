#define __XEN_TOOLS__ 1
#include <errno.h>
#include <fcntl.h>
#include <inttypes.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/ioctl.h>
#include <sys/mman.h>
#include <unistd.h>
#include <xen/xen.h>
#include <xen/grant_table.h>
#include <xen/gntdev.h>

static struct ioctl_gntdev_map_grant_ref *alloc_op(uint32_t count)
{
	size_t sz = sizeof(struct ioctl_gntdev_map_grant_ref) +
		    (size_t)(count - 1) * sizeof(struct ioctl_gntdev_grant_ref);
	struct ioctl_gntdev_map_grant_ref *op = calloc(1, sz);
	if (op)
		op->count = count;
	return op;
}

int main(void)
{
	int fd = open("/dev/xen/gntdev", O_RDWR);
	if (fd < 0) {
		perror("open gntdev");
		return 1;
	}

	uint32_t c1 = 524288;
	struct ioctl_gntdev_map_grant_ref *op1 = alloc_op(c1);
	struct ioctl_gntdev_map_grant_ref *op2 = alloc_op(c1);
	int rc1 = ioctl(fd, IOCTL_GNTDEV_MAP_GRANT_REF, op1);
	printf("T1_MAP1 count=%u rc=%d errno=%d index=%#" PRIx64 "\n", c1, rc1, errno, (uint64_t)op1->index);

	struct ioctl_gntdev_unmap_notify nop_oob = { .index = 0x100000000ULL, .action = 0 };
	int nrc_oob = ioctl(fd, IOCTL_GNTDEV_SET_UNMAP_NOTIFY, &nop_oob);
	printf("T1_NOTIFY_4G_OOB rc=%d errno=%d\n", nrc_oob, errno);

	int rc2 = ioctl(fd, IOCTL_GNTDEV_MAP_GRANT_REF, op2);
	printf("T2_MAP2 count=%u rc=%d errno=%d index=%#" PRIx64 "\n", c1, rc2, errno, (uint64_t)op2->index);
	if (rc2 == 0) {
		struct ioctl_gntdev_unmap_grant_ref uop2 = { .index = op2->index, .count = c1 };
		errno = 0;
		int urc2 = ioctl(fd, IOCTL_GNTDEV_UNMAP_GRANT_REF, &uop2);
		printf("T2_UNMAP2_WITH_RETURNED_INDEX index=%#" PRIx64 " rc=%d errno=%d (%s)\n",
		       (uint64_t)op2->index, urc2, errno, strerror(errno));
		void *m = mmap(NULL, 4096, PROT_READ | PROT_WRITE, MAP_SHARED, fd, (off_t)op2->index);
		printf("T2_MMAP2_WITH_RETURNED_INDEX ptr=%p errno=%d (%s)\n", m, errno, strerror(errno));
	}
	close(fd);

	fd = open("/dev/xen/gntdev", O_RDWR);
	uint32_t c3 = 1048576;
	struct ioctl_gntdev_map_grant_ref *op3 = alloc_op(c3);
	int rc3 = ioctl(fd, IOCTL_GNTDEV_MAP_GRANT_REF, op3);
	printf("T3_MAP_1M count=%u rc=%d errno=%d index=%#" PRIx64 "\n", c3, rc3, errno, (uint64_t)op3->index);
	if (rc3 == 0) {
		struct ioctl_gntdev_unmap_notify nop0 = { .index = 0, .action = 0 };
		errno = 0;
		int nrc0 = ioctl(fd, IOCTL_GNTDEV_SET_UNMAP_NOTIFY, &nop0);
		printf("T3_NOTIFY_OFFSET_0 rc=%d errno=%d (%s)\n", nrc0, errno, strerror(errno));
	}
	free(op1);
	free(op2);
	free(op3);
	close(fd);
	return 0;
}

// SPDX-License-Identifier: GPL-2.0
/*
 * Minimal live Xen PVH guest reproducer for two drivers/xen/privcmd.c bugs:
 *   1) 11331e-mismatch: IOCTL_PRIVCMD_MMAP_RESOURCE with num=1 on a 16-page
 *      privcmd VMA, followed by munmap() -> out-of-bounds pages[] read in
 *      privcmd_close().
 *   2) 11331e-rollback: IOCTL_PRIVCMD_MMAP_RESOURCE with num=16 on a 16-page
 *      privcmd VMA where XENMEM_acquire_resource fails, called twice ->
 *      BUG_ON(vma->vm_private_data != NULL) in alloc_empty_pages().
 *   3) s3-0003-mremap: same-size whole-VMA mremap(MREMAP_MAYMOVE|MREMAP_FIXED)
 *      on a populated 2-page privcmd VMA, followed by munmap() ->
 *      use-after-free / double-free of vma->vm_private_data in privcmd_close().
 */
#define _GNU_SOURCE
#include <errno.h>
#include <fcntl.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/ioctl.h>
#include <sys/mman.h>
#include <unistd.h>

typedef uint16_t domid_t;
typedef unsigned long xen_pfn_t;

#define DOMID_IDLE 0x7FFFU

struct privcmd_mmapbatch_v2 {
	unsigned int num;
	domid_t dom;
	uint64_t addr;
	const xen_pfn_t *arr;
	int *err;
};

struct privcmd_mmap_resource {
	domid_t dom;
	uint32_t type;
	uint32_t id;
	uint32_t idx;
	uint64_t num;
	uint64_t addr;
};

#define IOCTL_PRIVCMD_MMAPBATCH_V2 \
	_IOC(_IOC_NONE, 'P', 4, sizeof(struct privcmd_mmapbatch_v2))
#define IOCTL_PRIVCMD_RESTRICT \
	_IOC(_IOC_NONE, 'P', 6, sizeof(domid_t))
#define IOCTL_PRIVCMD_MMAP_RESOURCE \
	_IOC(_IOC_NONE, 'P', 7, sizeof(struct privcmd_mmap_resource))

static int run_11331e_mismatch(int fd, size_t pg)
{
	size_t vma_len = 16 * pg;
	void *vma = mmap(NULL, vma_len, PROT_READ | PROT_WRITE, MAP_SHARED, fd, 0);
	if (vma == MAP_FAILED) {
		perror("mmap privcmd");
		return 2;
	}

	/* Also check misaligned addr != vma->vm_start when fixed */
	struct privcmd_mmap_resource bad_addr = {
		.dom = DOMID_IDLE,
		.type = 0,
		.id = 0,
		.idx = 0,
		.num = 16,
		.addr = (uint64_t)(uintptr_t)vma + pg,
	};
	errno = 0;
	int rc_addr = ioctl(fd, IOCTL_PRIVCMD_MMAP_RESOURCE, &bad_addr);
	int err_addr = errno;
	printf("11331e-bad-addr: ioctl rc=%d errno=%d (%s)\n",
	       rc_addr, err_addr, strerror(err_addr));
	fflush(stdout);
	if (rc_addr == 0 || err_addr != EINVAL) {
		/* On stock kernel bad_addr already polluted vm_private_data; unmap fresh VMA instead. */
		printf("11331e-bad-addr: UNEXPECTED (expected -1/EINVAL on offset addr)\n");
		fflush(stdout);
	}
	munmap(vma, vma_len);

	vma = mmap(NULL, vma_len, PROT_READ | PROT_WRITE, MAP_SHARED, fd, 0);
	if (vma == MAP_FAILED) {
		perror("mmap privcmd 2");
		return 2;
	}
	struct privcmd_mmap_resource req = {
		.dom = DOMID_IDLE,
		.type = 0,
		.id = 0,
		.idx = 0,
		.num = 1,
		.addr = (uint64_t)(uintptr_t)vma,
	};
	errno = 0;
	int rc = ioctl(fd, IOCTL_PRIVCMD_MMAP_RESOURCE, &req);
	int err = errno;
	printf("11331e-mismatch: ioctl(vma=16 pages, num=1) rc=%d errno=%d (%s)\n",
	       rc, err, strerror(err));
	fflush(stdout);

	int urc = munmap(vma, vma_len);
	printf("11331e-mismatch: munmap rc=%d\n", urc);
	fflush(stdout);
	return (rc == -1 && err == EINVAL && rc_addr == -1 && err_addr == EINVAL && urc == 0) ? 0 : 1;
}

static int run_11331e_rollback(int fd, size_t pg)
{
	size_t vma_len = 16 * pg;
	void *vma = mmap(NULL, vma_len, PROT_READ | PROT_WRITE, MAP_SHARED, fd, 0);
	if (vma == MAP_FAILED) {
		perror("mmap privcmd");
		return 2;
	}
	struct privcmd_mmap_resource req = {
		.dom = DOMID_IDLE,
		.type = 0,
		.id = 0,
		.idx = 0,
		.num = 16,
		.addr = (uint64_t)(uintptr_t)vma,
	};
	errno = 0;
	int rc1 = ioctl(fd, IOCTL_PRIVCMD_MMAP_RESOURCE, &req);
	int err1 = errno;
	printf("11331e-rollback: call1 rc=%d errno=%d (%s)\n",
	       rc1, err1, strerror(err1));
	fflush(stdout);

	errno = 0;
	int rc2 = ioctl(fd, IOCTL_PRIVCMD_MMAP_RESOURCE, &req);
	int err2 = errno;
	printf("11331e-rollback: call2 rc=%d errno=%d (%s)\n",
	       rc2, err2, strerror(err2));
	fflush(stdout);

	int urc = munmap(vma, vma_len);
	printf("11331e-rollback: munmap rc=%d\n", urc);
	fflush(stdout);
	/* Fixed: call1 reaches Xen (ESRCH), call2 is refused (EINVAL), munmap cleans up. */
	return (rc1 == -1 && err1 == ESRCH && rc2 == -1 && err2 == EINVAL &&
		urc == 0) ? 0 : 1;
}

static int run_s3_0003_mremap(int fd, size_t pg)
{
	size_t len = 2 * pg;
	/* Keep dst mapped so src gets a distinct VA; MREMAP_FIXED replaces dst. */
	void *dst = mmap(NULL, len, PROT_NONE, MAP_PRIVATE | MAP_ANONYMOUS, -1, 0);
	if (dst == MAP_FAILED) {
		perror("mmap dst");
		return 2;
	}

	void *src = mmap(NULL, len, PROT_READ | PROT_WRITE, MAP_SHARED, fd, 0);
	if (src == MAP_FAILED) {
		perror("mmap privcmd");
		munmap(dst, len);
		return 2;
	}

	xen_pfn_t gfns[2] = { 0, 1 };
	int errs[2] = { 0, 0 };
	struct privcmd_mmapbatch_v2 mb = {
		.num = 2,
		.dom = DOMID_IDLE,
		.addr = (uint64_t)(uintptr_t)src,
		.arr = gfns,
		.err = errs,
	};
	errno = 0;
	int mrc = ioctl(fd, IOCTL_PRIVCMD_MMAPBATCH_V2, &mb);
	int merr = errno;
	printf("s3-0003-mremap: mmapbatch_v2 rc=%d errno=%d (%s) errs=[%d,%d]\n",
	       mrc, merr, strerror(merr), errs[0], errs[1]);
	fflush(stdout);

	errno = 0;
	void *moved = mremap(src, len, len, MREMAP_MAYMOVE | MREMAP_FIXED, dst);
	int rerr = errno;
	if (moved == MAP_FAILED) {
		printf("s3-0003-mremap: mremap rejected as expected: errno=%d (%s)\n",
		       rerr, strerror(rerr));
		fflush(stdout);
		int urc = munmap(src, len);
		munmap(dst, len);
		printf("s3-0003-mremap: munmap(src) rc=%d\n", urc);
		fflush(stdout);
		return (rerr == EINVAL && urc == 0) ? 0 : 1;
	}

	printf("s3-0003-mremap: BUG: mremap SUCCEEDED (moved=%p, expected MAP_FAILED/EINVAL); unmapping moved VMA...\n",
	       moved);
	fflush(stdout);
	int urc = munmap(moved, len);
	printf("s3-0003-mremap: munmap(moved) rc=%d\n", urc);
	fflush(stdout);
	return 1;
}

/*
 * Normal-use check: a correctly shaped request (addr == VMA start,
 * num == VMA pages) on a fresh VMA must still reach Xen, the size query
 * (addr == 0, num == 0) must behave as before, and an unrestricted fd
 * must still issue a plain hypercall (xen_version).
 */
#define IOCTL_PRIVCMD_HYPERCALL \
	_IOC(_IOC_NONE, 'P', 0, sizeof(struct privcmd_hypercall))
struct privcmd_hypercall {
	uint64_t op;
	uint64_t arg[5];
};

static int run_regress(int fd, size_t pg)
{
	int ok = 1;

	for (int n = 1; n <= 16; n *= 4) {
		void *vma = mmap(NULL, n * pg, PROT_READ | PROT_WRITE, MAP_SHARED, fd, 0);
		if (vma == MAP_FAILED) {
			perror("mmap privcmd");
			return 2;
		}
		struct privcmd_mmap_resource req = {
			.dom = DOMID_IDLE, .num = n,
			.addr = (uint64_t)(uintptr_t)vma,
		};
		errno = 0;
		int rc = ioctl(fd, IOCTL_PRIVCMD_MMAP_RESOURCE, &req);
		int err = errno;
		int urc = munmap(vma, n * pg);
		printf("regress: well-formed mmap_resource(vma=%d pages, num=%d) rc=%d errno=%d (%s), munmap rc=%d\n",
		       n, n, rc, err, strerror(err), urc);
		if (!(rc == -1 && err == ESRCH && urc == 0))
			ok = 0;
	}

	struct privcmd_mmap_resource q = { .dom = DOMID_IDLE };
	errno = 0;
	int qrc = ioctl(fd, IOCTL_PRIVCMD_MMAP_RESOURCE, &q);
	int qerr = errno;
	printf("regress: size query (addr=0, num=0) rc=%d errno=%d (%s)\n",
	       qrc, qerr, strerror(qerr));

	int ufd = open("/dev/xen/privcmd", O_RDWR);
	if (ufd < 0) {
		perror("open unrestricted");
		return 2;
	}
	struct privcmd_hypercall hc = { .op = 17 /* __HYPERVISOR_xen_version */,
					.arg = { 0 /* XENVER_version */ } };
	long v = ioctl(ufd, IOCTL_PRIVCMD_HYPERCALL, &hc);
	printf("regress: unrestricted fd IOCTL_PRIVCMD_HYPERCALL(xen_version) = %ld -> Xen %ld.%ld\n",
	       v, v >> 16, v & 0xffff);
	if (v <= 0)
		ok = 0;
	close(ufd);
	fflush(stdout);
	return ok ? 0 : 1;
}

int main(int argc, char **argv)
{
	if (argc != 2) {
		fprintf(stderr, "usage: %s <11331e-mismatch|11331e-rollback|regress|s3-0003-mremap>\n", argv[0]);
		return 2;
	}
	size_t pg = (size_t)sysconf(_SC_PAGESIZE);
	int fd = open("/dev/xen/privcmd", O_RDWR);
	if (fd < 0) {
		perror("open /dev/xen/privcmd");
		return 2;
	}
	/* Restrict fd to DOMID_IDLE (matching default upstream domU target_domain). */
	domid_t restrict_dom = DOMID_IDLE;
	if (ioctl(fd, IOCTL_PRIVCMD_RESTRICT, &restrict_dom) < 0) {
		perror("IOCTL_PRIVCMD_RESTRICT");
		close(fd);
		return 2;
	}
	int rc;
	if (strcmp(argv[1], "11331e-mismatch") == 0)
		rc = run_11331e_mismatch(fd, pg);
	else if (strcmp(argv[1], "11331e-rollback") == 0)
		rc = run_11331e_rollback(fd, pg);
	else if (strcmp(argv[1], "regress") == 0)
		rc = run_regress(fd, pg);
	else if (strcmp(argv[1], "s3-0003-mremap") == 0)
		rc = run_s3_0003_mremap(fd, pg);
	else {
		fprintf(stderr, "unknown mode: %s\n", argv[1]);
		rc = 2;
	}
	close(fd);
	return rc;
}

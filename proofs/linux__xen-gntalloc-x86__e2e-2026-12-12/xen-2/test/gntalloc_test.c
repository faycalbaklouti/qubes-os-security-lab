// SPDX-License-Identifier: GPL-2.0
/*
 * Test program for "xen/gntalloc: fix page leak and gref_size underflow in
 * add_grefs()".  Runs as root in a throwaway Xen domU.
 *
 *   gntalloc_test fail <count> <domid>
 *       ask for <count> grant references in one IOCTL_GNTALLOC_ALLOC_GREF
 *       (more than the grant table can hold, so add_grefs() fails part way),
 *       then ask for one reference and use it (mmap, write, read, dealloc).
 *   gntalloc_test cycle <count> <rounds> <domid>
 *       normal use: allocate <count> references, mmap them, write and read
 *       every page, set an unmap notification, dealloc, close; <rounds> times.
 *
 * Every result line is also written to /dev/kmsg so that it shows up in the
 * domain's console log.
 */
#include <errno.h>
#include <fcntl.h>
#include <stdarg.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/ioctl.h>
#include <sys/mman.h>
#include <unistd.h>
#include <xen/gntalloc.h>

static int kmsg = -1;

static void say(const char *fmt, ...)
{
	char buf[512];
	va_list ap;
	int n;

	va_start(ap, fmt);
	n = vsnprintf(buf, sizeof(buf), fmt, ap);
	va_end(ap);
	fputs(buf, stdout);
	fflush(stdout);
	if (kmsg >= 0 && n > 0) {
		char line[560];
		int m = snprintf(line, sizeof(line), "gntalloc_test: %s", buf);

		if (write(kmsg, line, m) < 0)
			kmsg = -1;
	}
}

static struct ioctl_gntalloc_alloc_gref *alloc_op(uint32_t count, uint16_t domid)
{
	struct ioctl_gntalloc_alloc_gref *op;

	op = calloc(1, sizeof(*op) + count * sizeof(uint32_t));
	if (!op) {
		perror("calloc");
		exit(2);
	}
	op->domid = domid;
	op->flags = GNTALLOC_FLAG_WRITABLE;
	op->count = count;
	return op;
}

/* Allocate count refs, map them, write/read, optional notify, dealloc. */
static int use_refs(int fd, uint32_t count, uint16_t domid, int notify)
{
	struct ioctl_gntalloc_alloc_gref *op = alloc_op(count, domid);
	struct ioctl_gntalloc_dealloc_gref dop;
	size_t len = (size_t)count * 4096;
	unsigned char *p;
	uint32_t i;
	int rc = -1;

	if (ioctl(fd, IOCTL_GNTALLOC_ALLOC_GREF, op) < 0) {
		say("alloc count=%u: FAILED errno=%d (%s)\n", count, errno, strerror(errno));
		free(op);
		return -1;
	}
	p = mmap(NULL, len, PROT_READ | PROT_WRITE, MAP_SHARED, fd, op->index);
	if (p == MAP_FAILED) {
		say("alloc count=%u: ok, mmap FAILED errno=%d\n", count, errno);
		goto dealloc;
	}
	for (i = 0; i < count; i++)
		memset(p + (size_t)i * 4096, (int)(i & 0xff) | 1, 4096);
	for (i = 0; i < count; i++)
		if (p[(size_t)i * 4096 + 4095] != ((i & 0xff) | 1))
			break;
	if (i != count) {
		say("alloc count=%u: data mismatch at page %u\n", count, i);
		munmap(p, len);
		goto dealloc;
	}
	if (notify) {
		struct ioctl_gntalloc_unmap_notify un = {
			.index = op->index,
			.action = UNMAP_NOTIFY_CLEAR_BYTE,
		};

		if (ioctl(fd, IOCTL_GNTALLOC_SET_UNMAP_NOTIFY, &un) < 0) {
			say("set_unmap_notify FAILED errno=%d\n", errno);
			munmap(p, len);
			goto dealloc;
		}
	}
	munmap(p, len);
	rc = 0;
	say("alloc count=%u: OK (first gref %u, mmap/write/read ok%s)\n",
	    count, op->gref_ids[0], notify ? ", unmap notify set" : "");
dealloc:
	dop.index = op->index;
	dop.count = count;
	if (ioctl(fd, IOCTL_GNTALLOC_DEALLOC_GREF, &dop) < 0) {
		say("dealloc count=%u FAILED errno=%d\n", count, errno);
		rc = -1;
	}
	free(op);
	return rc;
}

int main(int argc, char **argv)
{
	int fd;

	kmsg = open("/dev/kmsg", O_WRONLY);
	if (argc < 2)
		goto usage;
	fd = open("/dev/xen/gntalloc", O_RDWR);
	if (fd < 0) {
		perror("open /dev/xen/gntalloc");
		return 2;
	}

	if (!strcmp(argv[1], "fail") && argc == 4) {
		uint32_t count = strtoul(argv[2], NULL, 0);
		uint16_t domid = strtoul(argv[3], NULL, 0);
		struct ioctl_gntalloc_alloc_gref *op = alloc_op(count, domid);
		int r1, r2, fd2;

		r1 = ioctl(fd, IOCTL_GNTALLOC_ALLOC_GREF, op);
		say("step1 big alloc count=%u: rc=%d errno=%d (%s)\n", count, r1,
		    r1 < 0 ? errno : 0, r1 < 0 ? strerror(errno) : "ok");
		free(op);
		if (r1 == 0) {
			say("step1 did not fail; table is larger than %u refs\n", count);
			return 3;
		}
		r2 = use_refs(fd, 1, domid, 0);
		say("step2 single alloc on same fd: %s\n", r2 ? "REFUSED" : "SERVED");
		close(fd);
		fd2 = open("/dev/xen/gntalloc", O_RDWR);
		r2 = fd2 >= 0 ? use_refs(fd2, 1, domid, 0) : -1;
		say("step3 single alloc on a new fd: %s\n", r2 ? "REFUSED" : "SERVED");
		if (fd2 >= 0)
			close(fd2);
		return r2 ? 1 : 0;
	}
	if (!strcmp(argv[1], "cycle") && argc == 5) {
		uint32_t count = strtoul(argv[2], NULL, 0);
		int rounds = atoi(argv[3]), r, bad = 0;
		uint16_t domid = strtoul(argv[4], NULL, 0);

		for (r = 0; r < rounds; r++)
			bad += use_refs(fd, count, domid, r & 1) ? 1 : 0;
		close(fd);
		say("cycle count=%u rounds=%d failures=%d\n", count, rounds, bad);
		return bad ? 1 : 0;
	}
usage:
	fprintf(stderr, "usage: %s fail <count> <domid> | cycle <count> <rounds> <domid>\n", argv[0]);
	return 2;
}

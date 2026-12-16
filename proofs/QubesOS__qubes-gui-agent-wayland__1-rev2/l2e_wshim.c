/* l2e_wshim.so: LD_PRELOAD test shim for the clipboard writer in a qube.
 * Writes to a pipe are cut at the byte counts listed in L2E_PAUSE_AT
 * (comma separated, counted per pipe), with a 500 ms pause after each cut,
 * so the reader on the other end sees the pipe run empty exactly there.
 * Each cut and pause is logged to stderr. Nothing else is changed. */
#define _GNU_SOURCE
#include <dlfcn.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/stat.h>
#include <unistd.h>

static ssize_t (*real_write)(int, const void *, size_t);
static ino_t cur_ino;
static size_t done_bytes;
static size_t cuts[16];
static int ncuts = -1;

static void load_cuts(void)
{
	const char *s = getenv("L2E_PAUSE_AT");
	ncuts = 0;
	while (s && *s && ncuts < 16) {
		char *end;
		unsigned long v = strtoul(s, &end, 10);
		if (end == s)
			break;
		cuts[ncuts++] = v;
		s = *end == ',' ? end + 1 : end;
	}
}

ssize_t write(int fd, const void *buf, size_t n)
{
	struct stat st;
	if (!real_write)
		real_write = (ssize_t (*)(int, const void *, size_t))dlsym(RTLD_NEXT, "write");
	if (ncuts < 0)
		load_cuts();
	if (fd <= 2 || fstat(fd, &st) != 0 || !S_ISFIFO(st.st_mode))
		return real_write(fd, buf, n);
	if (st.st_ino != cur_ino) {
		cur_ino = st.st_ino;
		done_bytes = 0;
	}
	size_t len = n;
	int cut = 0;
	for (int i = 0; i < ncuts; i++) {
		if (cuts[i] > done_bytes && cuts[i] < done_bytes + n) {
			len = cuts[i] - done_bytes;
			cut = 1;
			break;
		}
		if (cuts[i] == done_bytes + n)
			cut = 1;
	}
	ssize_t r = real_write(fd, buf, len);
	if (r > 0)
		done_bytes += (size_t)r;
	if (cut && r == (ssize_t)len) {
		char msg[96];
		int m = snprintf(msg, sizeof msg, "l2e_wshim: pipe paused 500 ms after %zu bytes\n", done_bytes);
		real_write(2, msg, (size_t)m);
		usleep(500000);
	}
	return r;
}

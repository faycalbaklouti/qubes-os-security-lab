/* LD_PRELOAD tap: hexdump 72-byte QubesDB frames a process writes.
 * Used to observe, on the LIVE Qubes 4.3.2 dom0, the exact header bytes a
 * dom0 QubesDB client (qubesdb-write / python3-qubesdb) puts on the wire. */
#define _GNU_SOURCE
#include <dlfcn.h>
#include <unistd.h>
#include <sys/syscall.h>
#include <stdio.h>
#include <stdint.h>

static ssize_t (*real_write)(int, const void *, size_t);

ssize_t write(int fd, const void *buf, size_t n) {
    if (!real_write)
        real_write = dlsym(RTLD_NEXT, "write");
    if (n == 72) {
        const unsigned char *b = (const unsigned char *)buf;
        /* qdb_hdr: type(1B 0..13) + path[64] starting with '/' (or empty) */
        if (b[0] <= 13 && (b[1] == '/' || b[1] == 0)) {
            char line[1024];
            int p = 0;
            p += snprintf(line + p, sizeof(line) - p,
                          "[QDB-TAP] fd=%d type=%u hdr72:", fd, b[0]);
            for (int i = 0; i < 72; i++)
                p += snprintf(line + p, sizeof(line) - p, "%s%02x",
                              i && !(i % 8) ? " " : "", b[i]);
            p += snprintf(line + p, sizeof(line) - p, "\n");
            syscall(SYS_write, 2, line, p);
        }
    }
    return real_write(fd, buf, n);
}

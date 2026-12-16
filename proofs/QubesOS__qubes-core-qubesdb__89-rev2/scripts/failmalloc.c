/* LD_PRELOAD library for the live check: malloc() returns NULL for one
 * size (2999 bytes), so a 2999-byte qubesdb-write makes the value
 * allocation in qubesdb_write() fail. Build: gcc -shared -fPIC -O2 -o
 * failmalloc.so failmalloc.c */
#include <stddef.h>
#include <unistd.h>

extern void *__libc_malloc(size_t size);

void *malloc(size_t size) {
    static const char msg[] = "failmalloc: malloc(2999) returns NULL\n";

    if (size == 2999) {
        ssize_t n = write(2, msg, sizeof(msg) - 1);

        (void)n;
        return NULL;
    }
    return __libc_malloc(size);
}

#ifndef STUB_XS_H
#define STUB_XS_H
/* The few xenstore calls that meminfo-writer.c uses, for tests that only
 * call parse(). */
#include <stdbool.h>

struct xs_handle;
typedef unsigned int xs_transaction_t;
#define XBT_NULL 0

static inline struct xs_handle *xs_domain_open(void)
{
    return (struct xs_handle *)1;
}

static inline bool xs_write(struct xs_handle *h, xs_transaction_t t,
                            const char *path, const void *data,
                            unsigned int len)
{
    (void)h;
    (void)t;
    (void)path;
    (void)data;
    (void)len;
    return true;
}
#endif

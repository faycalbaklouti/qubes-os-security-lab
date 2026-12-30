#ifndef STUB_XENSTORE_H
#define STUB_XENSTORE_H
#include <errno.h>
#include <string.h>

struct xs_handle;
struct xs_handle *xs_open(unsigned long flags);
void *xs_read(struct xs_handle *h, unsigned int t, const char *path, unsigned int *len);
void xs_close(struct xs_handle *h);

#endif

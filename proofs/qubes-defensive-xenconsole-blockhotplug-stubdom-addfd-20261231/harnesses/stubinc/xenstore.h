#ifndef STUB_XENSTORE_H
#define STUB_XENSTORE_H
#include <stdbool.h>
#include <stdint.h>
struct xs_handle;
typedef uint32_t xs_transaction_t;
#define XBT_NULL 0
struct xs_handle *xs_open(unsigned long flags);
int xs_fileno(struct xs_handle *h);
char *xs_get_domain_path(struct xs_handle *h, unsigned int domid);
bool xs_watch(struct xs_handle *h, const char *path, const char *token);
char **xs_read_watch(struct xs_handle *h, unsigned int *num);
void *xs_read(struct xs_handle *h, xs_transaction_t t, const char *path,
	      unsigned int *len);
#endif

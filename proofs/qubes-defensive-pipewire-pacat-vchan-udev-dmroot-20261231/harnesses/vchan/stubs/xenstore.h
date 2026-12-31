#pragma once
#include <errno.h>
#include <stdbool.h>
#include <stdint.h>

#define XS_WATCH_PATH 0
#define XS_WATCH_TOKEN 1
#define XBT_NULL 0

typedef uint32_t xs_transaction_t;
struct xs_handle { int fd; int pipe_w; };

struct xs_handle *xs_open(unsigned long flags);
void xs_close(struct xs_handle *h);
bool xs_watch(struct xs_handle *h, const char *path, const char *token);
bool xs_unwatch(struct xs_handle *h, const char *path, const char *token);
int xs_fileno(struct xs_handle *h);
char **xs_check_watch(struct xs_handle *h);
void *xs_read(struct xs_handle *h, xs_transaction_t t, const char *path,
        unsigned int *len);
bool xs_rm(struct xs_handle *h, xs_transaction_t t, const char *path);
char **xs_directory(struct xs_handle *h, xs_transaction_t t, const char *path,
        unsigned int *num);
xs_transaction_t xs_transaction_start(struct xs_handle *h);
bool xs_transaction_end(struct xs_handle *h, xs_transaction_t t, bool abort);

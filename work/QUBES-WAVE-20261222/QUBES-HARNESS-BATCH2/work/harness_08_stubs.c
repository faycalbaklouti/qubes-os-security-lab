#define _GNU_SOURCE
#include <stdarg.h>
#include <stdio.h>
#include <stdlib.h>
#include <unistd.h>
#include <errno.h>
#include <string.h>
#include <gui-fatal.h>
#include <libqubes-rpc-filecopy.h>

void gui_fatal(const char *fmt, ...)
{
    va_list ap;
    va_start(ap, fmt);
    fprintf(stderr, "[gui_fatal] ");
    vfprintf(stderr, fmt, ap);
    fprintf(stderr, " (errno=%d: %s)\n", errno, strerror(errno));
    va_end(ap);
    exit(1);
}

void set_verbose(int value) { (void)value; }
void set_wait_for_space(unsigned long margin) { (void)margin; }
void set_procfs_fd(int fd) { (void)fd; }

int do_unpack_ext(int flags)
{
    (void)flags;
    return 0;
}

/* LD_PRELOAD shim for the qube's GUI agent: append every byte the agent
 * reads from the GUI vchan to $VCHANLOG, unchanged. Test aid only. */
#define _GNU_SOURCE
#include <dlfcn.h>
#include <fcntl.h>
#include <stdlib.h>
#include <unistd.h>

int libvchan_read(void *ctrl, void *data, size_t size)
{
    static int (*real)(void *, void *, size_t);
    static int fd = -2;
    int ret;

    if (!real)
        real = (int (*)(void *, void *, size_t))dlsym(RTLD_NEXT, "libvchan_read");
    ret = real(ctrl, data, size);
    if (fd == -2) {
        const char *p = getenv("VCHANLOG");
        fd = p ? open(p, O_WRONLY | O_CREAT | O_APPEND | O_CLOEXEC, 0600) : -1;
    }
    if (fd >= 0 && ret > 0 && write(fd, data, ret) != ret)
        return ret;
    return ret;
}

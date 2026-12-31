/*
 * Replaces connect() so that a harness can inspect the address that
 * qrexec-client-vm would connect to.
 */
#include <string.h>
#include <sys/socket.h>
#include <sys/un.h>

size_t connect_stub_path_len = (size_t)-1;

int connect(int fd, const struct sockaddr *addr, socklen_t len)
{
    const struct sockaddr_un *un = (const struct sockaddr_un *)addr;
    (void)fd;
    (void)len;
    connect_stub_path_len = strnlen(un->sun_path, sizeof(un->sun_path));
    return 0;
}

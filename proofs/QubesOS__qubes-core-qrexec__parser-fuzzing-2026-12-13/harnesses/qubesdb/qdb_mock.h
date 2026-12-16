/* Force-included into daemon/db-cmds.c: local client sockets are emulated by
 * the H5 harness (partial writes, EAGAIN, EPIPE), so no real fd is touched. */
#include <unistd.h>
#include <fcntl.h>
ssize_t u21q_read(int fd, void *buf, size_t count);
ssize_t u21q_write(int fd, const void *buf, size_t count);
int u21q_fcntl(int fd, int cmd, ...);
#define read u21q_read
#define write u21q_write
#define fcntl u21q_fcntl

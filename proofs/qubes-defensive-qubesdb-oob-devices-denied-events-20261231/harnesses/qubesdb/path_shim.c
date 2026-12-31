#define _GNU_SOURCE
#include <dlfcn.h>
#include <fcntl.h>
#include <stdarg.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/socket.h>
#include <sys/stat.h>
#include <sys/un.h>
#include <unistd.h>

static void rewrite_path(const char *orig, char *out, size_t outsz) {
    const char *base = getenv("QDB_TMP_ROOT");
    if (base && strncmp(orig, "/var/run/qubes", 14) == 0) {
        snprintf(out, outsz, "%s/run%s", base, orig + 14);
    } else if (base && strncmp(orig, "/var/log/qubes", 14) == 0) {
        snprintf(out, outsz, "%s/log%s", base, orig + 14);
    } else {
        snprintf(out, outsz, "%s", orig);
    }
}
int mkdir(const char *p, mode_t m) {
    int (*real)(const char *, mode_t) = dlsym(RTLD_NEXT, "mkdir");
    char buf[256]; rewrite_path(p, buf, sizeof(buf)); return real(buf, m);
}
int unlink(const char *p) {
    int (*real)(const char *) = dlsym(RTLD_NEXT, "unlink");
    char buf[256]; rewrite_path(p, buf, sizeof(buf)); return real(buf);
}
int symlink(const char *t, const char *l) {
    int (*real)(const char *, const char *) = dlsym(RTLD_NEXT, "symlink");
    char b1[256], b2[256]; rewrite_path(t, b1, sizeof(b1)); rewrite_path(l, b2, sizeof(b2));
    return real(b1, b2);
}
int bind(int fd, const struct sockaddr *addr, socklen_t len) {
    int (*real)(int, const struct sockaddr *, socklen_t) = dlsym(RTLD_NEXT, "bind");
    if (addr->sa_family == AF_UNIX) {
        struct sockaddr_un u = *(const struct sockaddr_un *)addr;
        char buf[sizeof(u.sun_path)];
        rewrite_path(u.sun_path, buf, sizeof(buf));
        strncpy(u.sun_path, buf, sizeof(u.sun_path) - 1);
        u.sun_path[sizeof(u.sun_path) - 1] = 0;
        return real(fd, (struct sockaddr *)&u, sizeof(u));
    }
    return real(fd, addr, len);
}
int connect(int fd, const struct sockaddr *addr, socklen_t len) {
    int (*real)(int, const struct sockaddr *, socklen_t) = dlsym(RTLD_NEXT, "connect");
    if (addr->sa_family == AF_UNIX) {
        struct sockaddr_un u = *(const struct sockaddr_un *)addr;
        char buf[sizeof(u.sun_path)];
        rewrite_path(u.sun_path, buf, sizeof(buf));
        strncpy(u.sun_path, buf, sizeof(u.sun_path) - 1);
        u.sun_path[sizeof(u.sun_path) - 1] = 0;
        return real(fd, (struct sockaddr *)&u, sizeof(u));
    }
    return real(fd, addr, len);
}
int open(const char *p, int flags, ...) {
    int (*real)(const char *, int, ...) = dlsym(RTLD_NEXT, "open");
    char buf[256]; rewrite_path(p, buf, sizeof(buf));
    if (flags & O_CREAT) {
        va_list ap; va_start(ap, flags); mode_t m = va_arg(ap, mode_t); va_end(ap);
        return real(buf, flags, m);
    }
    return real(buf, flags);
}
FILE *fopen(const char *p, const char *mode) {
    FILE *(*real)(const char *, const char *) = dlsym(RTLD_NEXT, "fopen");
    char buf[256]; rewrite_path(p, buf, sizeof(buf)); return real(buf, mode);
}

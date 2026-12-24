#define _GNU_SOURCE
#include <dlfcn.h>
#include <stdio.h>
#include <stdlib.h>
#include <stdarg.h>
#include <string.h>
#include <unistd.h>
#include <fcntl.h>
#include <errno.h>
#include <sys/stat.h>
#include <sys/mount.h>
#include <linux/stat.h>

static void touch(const char *p) {
    int fd = open(p, O_CREAT | O_WRONLY, 0644);
    if (fd >= 0) close(fd);
}
static void wait_for(const char *p) {
    for (int i = 0; i < 200; i++) {
        if (access(p, F_OK) == 0) return;
        usleep(50000);
    }
    fprintf(stderr, "TIMEOUT waiting for %s\n", p);
    _exit(99);
}

int chdir(const char *path) {
    int (*real_chdir)(const char *) = dlsym(RTLD_NEXT, "chdir");
    int rc = real_chdir(path);
    const char *role = getenv("RACE_ROLE");
    if (role && strcmp(role, "B") == 0 && strstr(path, "QubesIncoming")) {
        touch("/tmp/real-qfile-unpacker-test/B_CHDIR_DONE");
        wait_for("/tmp/real-qfile-unpacker-test/A_MOUNTED");
    }
    return rc;
}

int open(const char *pathname, int flags, ...) {
    mode_t mode = 0;
    if (flags & O_CREAT) {
        va_list ap; va_start(ap, flags); mode = va_arg(ap, mode_t); va_end(ap);
    }
    int (*real_open)(const char *, int, ...) = dlsym(RTLD_NEXT, "open");
    int fd = (flags & O_CREAT) ? real_open(pathname, flags, mode) : real_open(pathname, flags);
    const char *role = getenv("RACE_ROLE");
    if (role && strcmp(role, "B") == 0 && strstr(pathname, "QubesIncoming/untrusted") && flags == O_RDONLY) {
        touch("/tmp/real-qfile-unpacker-test/B_OPENED_MBIND");
        wait_for("/tmp/real-qfile-unpacker-test/A_UMOUNTED");
    }
    return fd;
}

int mount(const char *source, const char *target, const char *fstype, unsigned long flags, const void *data) {
    int (*real_mount)(const char *, const char *, const char *, unsigned long, const void *) = dlsym(RTLD_NEXT, "mount");
    int rc = real_mount(source, target, fstype, flags, data);
    const char *role = getenv("RACE_ROLE");
    if (role && strcmp(role, "A") == 0 && target && strstr(target, "QubesIncoming/untrusted")) {
        touch("/tmp/real-qfile-unpacker-test/A_MOUNTED");
        wait_for("/tmp/real-qfile-unpacker-test/B_OPENED_MBIND");
    }
    return rc;
}

int umount2(const char *target, int flags) {
    int (*real_umount2)(const char *, int) = dlsym(RTLD_NEXT, "umount2");
    int rc = real_umount2(target, flags);
    const char *role = getenv("RACE_ROLE");
    fprintf(stderr, "[%s] umount2(%s, MNT_DETACH) rc=%d errno=%d (%s)\n",
            role ? role : "?", target, rc, rc < 0 ? errno : 0, rc < 0 ? strerror(errno) : "ok");
    if (role && strcmp(role, "A") == 0 && strstr(target, "QubesIncoming/untrusted")) {
        touch("/tmp/real-qfile-unpacker-test/A_UMOUNTED");
    }
    return rc;
}

int chroot(const char *path) {
    int (*real_chroot)(const char *) = dlsym(RTLD_NEXT, "chroot");
    const char *role = getenv("RACE_ROLE");
    /* Right before chroot(), test if an external user rename() of QubesIncoming/untrusted/subdir -> fakehome/moved_by_user hits EXDEV! */
    char src[256], dst[256];
    snprintf(src, sizeof(src), "/tmp/real-qfile-unpacker-test/fakehome/QubesIncoming/untrusted/subdir_%s", role ? role : "X");
    snprintf(dst, sizeof(dst), "/tmp/real-qfile-unpacker-test/fakehome/moved_by_user_%s", role ? role : "X");
    mkdir(src, 0700);
    errno = 0;
    int rrc = rename(src, dst);
    int rerr = errno;
    fprintf(stderr, "[%s] QSB-014 CHECK external rename(QubesIncoming/untrusted/subdir -> fakehome/moved): rc=%d errno=%d (%s)\n",
            role ? role : "?", rrc, rerr, rrc == 0 ? "MOVED_OUT_OF_CHROOT_NO_EXDEV!" : strerror(rerr));
    return real_chroot(path);
}

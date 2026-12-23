#define _GNU_SOURCE
#include <dirent.h>
#include <errno.h>
#include <fcntl.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/stat.h>
#include <sys/statvfs.h>
#include <unistd.h>

int __real_do_unpack_ext(int flags);

int __wrap_do_unpack_ext(int flags) {
    (void)flags;
    struct statx stx_root, stx_cwd;
    unsigned long long root_mnt = 0, cwd_mnt = 0;
    if (statx(AT_FDCWD, "/", AT_EMPTY_PATH, STATX_MNT_ID, &stx_root) == 0)
        root_mnt = (unsigned long long)stx_root.stx_mnt_id;
    if (statx(AT_FDCWD, ".", AT_EMPTY_PATH, STATX_MNT_ID, &stx_cwd) == 0)
        cwd_mnt = (unsigned long long)stx_cwd.stx_mnt_id;

    struct statvfs vfs;
    unsigned long f_flag = 0;
    if (statvfs(".", &vfs) == 0)
        f_flag = vfs.f_flag;

    int leaked_dir_fds = 0;
    for (int fd = 3; fd < 32; fd++) {
        struct stat st;
        if (fstat(fd, &st) == 0 && S_ISDIR(st.st_mode)) {
            struct statx stx_fd;
            if (statx(fd, "", AT_EMPTY_PATH, STATX_INO, &stx_fd) == 0) {
                if (stx_fd.stx_ino != stx_root.stx_ino)
                    leaked_dir_fds++;
            }
        }
    }

    printf("CHILD_READY pid=%d uid=%u euid=%u root_mnt_id=%llu cwd_mnt_id=%llu "
           "vfs_noexec=%d vfs_nosuid=%d vfs_nodev=%d nonroot_dir_fds=%d\n",
           (int)getpid(), (unsigned)getuid(), (unsigned)geteuid(),
           root_mnt, cwd_mnt,
           (f_flag & ST_NOEXEC) ? 1 : 0,
           (f_flag & ST_NOSUID) ? 1 : 0,
           (f_flag & ST_NODEV) ? 1 : 0,
           leaked_dir_fds);
    fflush(stdout);

    char ch;
    while (read(STDIN_FILENO, &ch, 1) > 0) {
        if (ch == 'Q')
            break;
    }
    return 0;
}

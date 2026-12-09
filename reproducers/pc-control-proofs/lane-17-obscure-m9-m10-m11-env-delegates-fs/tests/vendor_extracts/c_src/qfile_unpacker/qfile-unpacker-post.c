#define _GNU_SOURCE
#include <asm-generic/errno.h>
#include <grp.h>
#include <unistd.h>
#include <stdio.h>
#include <stdlib.h>
#include <pwd.h>
#include <sys/file.h>
#include <libgen.h>
#include <errno.h>
#include <stdbool.h>
#include <sys/stat.h>
#include <sys/mount.h>
#include <sys/wait.h>
#include <fcntl.h>
#include <string.h>
#include <unistd.h>
#include <sys/fsuid.h>
#include <errno.h>
#include <assert.h>
#include <limits.h>
#include <getopt.h>
#include <err.h>

#include <gui-fatal.h>
#include <libqubes-rpc-filecopy.h>

#define INCOMING_DIR_NAME "QubesIncoming"

static char *prepare_creds_return_dir(uid_t uid, uid_t myuid)
{
    const struct passwd *pwd;
    if (myuid != 0 && myuid != (uid_t)uid)
        gui_fatal("Refusing to change to UID other than the caller's UID");
    pwd = getpwuid(uid);
    if (!pwd) {
        perror("getpwuid");
        exit(1);
    }
    setenv("HOME", pwd->pw_dir, 1);
    setenv("USER", pwd->pw_name, 1);
    if (pwd->pw_uid != uid)
        gui_fatal("getpwuid() returned entry for wrong user");
    if (setgid(pwd->pw_gid) < 0)
        gui_fatal("Error setting group permissions");
    if (initgroups(pwd->pw_name, pwd->pw_gid) < 0)
        gui_fatal("Error initializing groups");
    setfsuid(pwd->pw_uid);
    if ((uid_t)setfsuid(-1) != uid)
        gui_fatal("Error setting filesystem level permissions");
    return pwd->pw_dir;
}

static void set_wait_for_space_str(const char *str)
{
    if (strcmp(str, "0") == 0) {
        set_wait_for_space(0);
        return;
    }
    if (str[0] >= '1' && str[0] <= '9') {
        errno = 0;
        char *endp;
        long res = strtol(str, &endp, 10);
        if (errno == 0 && *endp == '\0' && res > 0 && res <= INT_MAX) {
            set_wait_for_space((int)res);
            return;
        }
    }
    errx(1, "Space amount %s is invalid or exceeds %d bytes", str, INT_MAX);
}

enum {
    opt_allow_unsafe_characters = 256,
    opt_allow_unsafe_symlinks,
    opt_no_allow_unsafe_characters,
    opt_no_allow_unsafe_symlinks,
};

const struct option opts[] = {
    { "no-allow-all-names", no_argument, NULL, opt_no_allow_unsafe_characters },
    { "allow-all-names", no_argument, NULL, opt_allow_unsafe_characters },
    { "no-allow-unsafe-symlinks", no_argument, NULL, opt_no_allow_unsafe_symlinks },
    { "allow-unsafe-symlinks", no_argument, NULL, opt_allow_unsafe_symlinks },
    { "verbose", no_argument, NULL, 'v' },
    { "wait-for-space", required_argument, NULL, 'w' },
    { NULL, 0, NULL, 0 },
};

uid_t parse_uid(const char *user)
{
    if (strcmp(user, "0") == 0)
        return 0;
    errno = 0;
    char *end = NULL;
    unsigned long long u = strtoull(user, &end, 10);
    uid_t uid = (uid_t)u;
    if (user[0] < '1' || user[0] > '9' ||
            errno != 0 || *end != '\0' || uid != u)
        gui_fatal("Invalid user ID argument");
    return uid;
}

static bool is_valid_remote_domain(const char *name)
{
    return name != NULL && name[0] != '\0' &&
           strcmp(name, ".") != 0 && strcmp(name, "..") != 0 &&
           strchr(name, '/') == NULL;
}

static bool is_mounted_same_dev(int parent_fd, const char *name,
                                uid_t expected_uid, uid_t caller_uid)
{
    struct statx stx_self, stx_parent;

    /* Look the directory up by name from its parent, so that a bind mount
     * stacked on it (even one made by this process) is seen; "." would still
     * refer to the directory underneath such a mount. */
    if (statx(parent_fd, name, AT_SYMLINK_NOFOLLOW,
              STATX_MNT_ID | STATX_UID | STATX_TYPE, &stx_self))
        gui_fatal("statx for directory failed");

    if (statx(parent_fd, "", AT_EMPTY_PATH, STATX_MNT_ID, &stx_parent))
        gui_fatal("statx for parent directory failed");

    if (!(stx_self.stx_mask & STATX_MNT_ID) || !(stx_parent.stx_mask & STATX_MNT_ID))
        gui_fatal("STATX_MNT_ID not populated, kernel may not support it");

    if (!S_ISDIR(stx_self.stx_mode))
        gui_fatal("Incoming path is not a directory");

    if (caller_uid != 0 && stx_self.stx_uid != expected_uid)
        gui_fatal("Target directory is not owned by UID %u", (unsigned)expected_uid);

    if (stx_self.stx_mnt_id == stx_parent.stx_mnt_id)
        return false;

    if (stx_self.stx_dev_major != stx_parent.stx_dev_major ||
        stx_self.stx_dev_minor != stx_parent.stx_dev_minor)
        gui_fatal("Refusing to operate on pre-existing cross-device mountpoint");

    return true;
}

int main(int argc, char ** argv)
{
    char *home_dir;
    char *incoming_dir_root;
    char *incoming_dir;
    uid_t caller_uid = getuid(), uid = caller_uid;
    pid_t pid;
    const char *remote_domain;
    char *procdir_path;
    int procfs_fd;
    int i, ret;
    int flags = COPY_ALLOW_SYMLINKS | COPY_ALLOW_DIRECTORIES | COPY_ALLOW_NON_CANONICAL_SYMLINKS;
    if (argc < 1)
        errx(EXIT_FAILURE, "NULL argv[0] passed to execve()");
    if (argc >= 3 && argv[1][0] >= '0' && argv[1][0] <= '9') {
        // Legacy case: parse options by hand
        uid = parse_uid(argv[1]);
        incoming_dir = argv[2];

        for (i = 3; i < argc; i++) {
            if (strcmp(argv[i], "-v") == 0)
                set_verbose(1);
            else if (strcmp(argv[i], "-w") == 0) {
                const char *next = argv[i + 1];
                if (next != NULL && next[0] != '-') {
                    set_wait_for_space_str(next);
                    i++;
                } else {
                    set_wait_for_space(1);
                }
            } else {
                gui_fatal("Invalid option %s", argv[i]);
            }
        }
    } else {
        incoming_dir = NULL;
        // Modern case: use getopt(3)
        for (;;) {
            if (optind < 1 || optind > argc) {
                // FIXME: is this actually impossible?
                assert(!"invalid optind() value?");
                abort();
            }
            int longindex = -1;
            const char *const last = argv[optind];
            int opt = getopt_long(argc, argv, "+vw:", opts, &longindex);
            if (opt == -1) {
                if (argc <= optind)
                    break;
                if (argc - optind > 2)
                    errx(1, "Wrong number of non-option arguments (expected no more than 2, got %d)",
                         argc - optind);
                if (argv[optind][0] != '\0')
                    uid = parse_uid(argv[optind]);
                // might be NULL
                incoming_dir = argv[optind + 1];
                break;
            }
            if (opt == '?' || opt == ':')
                return EXIT_FAILURE;
            if (longindex != -1) {
                const char *expected = opts[longindex].name;
                if (strncmp(expected, last + 2, strlen(expected)) != 0)
                    errx(1, "Option %s must be passed as --%s", last, expected);
            }
            switch (opt) {
            case 'v':
                set_verbose(1);
                break;
            case opt_allow_unsafe_characters:
                flags |= COPY_ALLOW_UNSAFE_CHARACTERS;
                break;
            case opt_allow_unsafe_symlinks:
                flags |= COPY_ALLOW_UNSAFE_SYMLINKS;
                break;
            case opt_no_allow_unsafe_characters:
                flags &= ~COPY_ALLOW_UNSAFE_CHARACTERS;
                break;
            case opt_no_allow_unsafe_symlinks:
                flags &= ~COPY_ALLOW_UNSAFE_SYMLINKS;
                break;
            case 'w':
                set_wait_for_space_str(optarg);
                break;
            }
        }
    }
    home_dir = prepare_creds_return_dir(uid, caller_uid);
    int incoming_dir_fd = -1;
    int incoming_dir_parent_fd = -1;
    bool free_incoming_dirs = false;
    char *incoming_dir_copy = NULL;
    char *resolved_cwd = NULL;
    const char *incoming_dir_name = NULL;
    struct stat st_dir;

    if (incoming_dir == NULL) {
        remote_domain = getenv("QREXEC_REMOTE_DOMAIN");
        if (!is_valid_remote_domain(remote_domain)) {
            gui_fatal("Cannot get valid remote domain name");
        }

        if (asprintf(&incoming_dir_root, "%s/%s", home_dir, INCOMING_DIR_NAME) < 0) {
            gui_fatal("Error allocating memory");
        }
        mkdir(incoming_dir_root, 0700);
        incoming_dir_parent_fd = open(incoming_dir_root,
                                      O_RDONLY | O_DIRECTORY | O_CLOEXEC);
        if (incoming_dir_parent_fd < 0)
            gui_fatal("Failed to open directory %s", incoming_dir_root);
        if (fstat(incoming_dir_parent_fd, &st_dir) < 0 ||
                (caller_uid != 0 && st_dir.st_uid != uid))
            gui_fatal("Target directory %s is not owned by UID %u",
                      incoming_dir_root, (unsigned)uid);

        if (asprintf(&incoming_dir, "%s/%s", incoming_dir_root, remote_domain) < 0)
            gui_fatal("Error allocating memory");
        free_incoming_dirs = true;
        incoming_dir_name = remote_domain;
        mkdirat(incoming_dir_parent_fd, remote_domain, 0700);
        incoming_dir_fd = openat(incoming_dir_parent_fd, remote_domain,
                                 O_RDONLY | O_DIRECTORY | O_NOFOLLOW | O_CLOEXEC);
        if (incoming_dir_fd < 0)
            gui_fatal("Failed to open directory %s", incoming_dir);
    } else {
        incoming_dir_copy = strdup(incoming_dir);
        if (!incoming_dir_copy)
            gui_fatal("Error allocating memory");
        size_t dir_len = strlen(incoming_dir_copy);
        while (dir_len > 1 && incoming_dir_copy[dir_len - 1] == '/')
            incoming_dir_copy[--dir_len] = '\0';
        if (incoming_dir_copy[0] == '\0' || strcmp(incoming_dir_copy, "/") == 0)
            gui_fatal("Invalid incoming directory %s", incoming_dir);
        incoming_dir_fd = open(incoming_dir_copy,
                               O_RDONLY | O_DIRECTORY | O_NOFOLLOW | O_CLOEXEC);
        if (incoming_dir_fd < 0)
            gui_fatal("Failed to open directory %s", incoming_dir);
        incoming_dir_parent_fd = openat(incoming_dir_fd, "..",
                                        O_RDONLY | O_DIRECTORY | O_NOFOLLOW | O_CLOEXEC);
        if (incoming_dir_parent_fd < 0)
            gui_fatal("Failed to open parent directory");
    }

    if (fstat(incoming_dir_fd, &st_dir) < 0 || !S_ISDIR(st_dir.st_mode) ||
            (caller_uid != 0 && st_dir.st_uid != uid))
        gui_fatal("Target directory %s is not owned by UID %u",
                  incoming_dir, (unsigned)uid);

    if (fchdir(incoming_dir_fd))
        gui_fatal("Error chdir to %s", incoming_dir);

    if (incoming_dir_name == NULL) {
        const char *slash = strrchr(incoming_dir_copy, '/');
        const char *base = slash ? slash + 1 : incoming_dir_copy;
        if (is_valid_remote_domain(base)) {
            incoming_dir_name = base;
        } else {
            resolved_cwd = getcwd(NULL, 0);
            if (!resolved_cwd || strcmp(resolved_cwd, "/") == 0)
                gui_fatal("Invalid incoming directory %s", incoming_dir);
            slash = strrchr(resolved_cwd, '/');
            incoming_dir_name = slash ? slash + 1 : resolved_cwd;
            if (!is_valid_remote_domain(incoming_dir_name))
                gui_fatal("Invalid incoming directory %s", incoming_dir);
        }
    }

    if (flock(incoming_dir_fd, LOCK_EX | LOCK_NB) == 0) {
        if (!is_mounted_same_dev(incoming_dir_parent_fd, incoming_dir_name, uid, caller_uid)) {
            if (mount(".", ".", NULL, MS_BIND | MS_NODEV | MS_NOEXEC | MS_NOSUID, NULL) < 0)
                gui_fatal("Failed to mount a directory %s", incoming_dir);
        }
        if (flock(incoming_dir_fd, LOCK_SH) < 0)
            gui_fatal("Failed to downgrade lock on directory %s", incoming_dir);
    } else {
        if (errno != EWOULDBLOCK)
            gui_fatal("Could not acquire lock on directory %s", incoming_dir);

        for (;;) {
            if (flock(incoming_dir_fd, LOCK_SH) < 0)
                gui_fatal("Failed to acquire shared lock on directory %s", incoming_dir);

            if (is_mounted_same_dev(incoming_dir_parent_fd, incoming_dir_name, uid, caller_uid))
                break;

            if (flock(incoming_dir_fd, LOCK_UN) < 0)
                gui_fatal("Failed to release lock on directory %s", incoming_dir);

            if (flock(incoming_dir_fd, LOCK_EX | LOCK_NB) == 0) {
                if (!is_mounted_same_dev(incoming_dir_parent_fd, incoming_dir_name, uid, caller_uid)) {
                    if (mount(".", ".", NULL, MS_BIND | MS_NODEV | MS_NOEXEC | MS_NOSUID, NULL) < 0)
                        gui_fatal("Failed to mount a directory %s", incoming_dir);
                }
                if (flock(incoming_dir_fd, LOCK_SH) < 0)
                    gui_fatal("Failed to downgrade lock on directory %s", incoming_dir);
                break;
            } else if (errno != EWOULDBLOCK) {
                gui_fatal("Failed to acquire lock on directory %s", incoming_dir);
            }
        }
    }

    {
        int mounted_fd = openat(incoming_dir_parent_fd, incoming_dir_name,
                                O_RDONLY | O_DIRECTORY | O_NOFOLLOW | O_CLOEXEC);
        if (mounted_fd < 0)
            gui_fatal("Failed to open mounted directory %s", incoming_dir);
        if (fchdir(mounted_fd) < 0) {
            close(mounted_fd);
            gui_fatal("Error chdir to mounted %s", incoming_dir);
        }
        close(mounted_fd);
    }

    /* parse the input in unprivileged child process, parent will hold root
     * access to unmount incoming dir */
    switch (pid=fork()) {
        case -1:
            gui_fatal("Failed to create new process");
        case 0:
            close(incoming_dir_fd);
            close(incoming_dir_parent_fd);
            if (asprintf(&procdir_path, "/proc/%d/fd", getpid()) < 0) {
                gui_fatal("Error allocating memory");
            }
            procfs_fd = open(procdir_path, O_DIRECTORY | O_RDONLY | O_NOCTTY | O_CLOEXEC);
            if (procfs_fd < 0)
                perror("Failed to open /proc");
            else
                set_procfs_fd(procfs_fd);
            free(procdir_path);

            if (chroot("."))
                gui_fatal("Error chroot to %s", incoming_dir);
            if (setuid(uid) < 0) {
                /* no kdialog inside chroot */
                perror("setuid");
                exit(1);
            }
            return do_unpack_ext(flags);
    }
    if (waitpid(pid, &ret, 0) < 0) {
        gui_fatal("Failed to wait for child process");
    }

    if (flock(incoming_dir_fd, LOCK_UN) < 0)
        gui_fatal("Failed to release lock on directory %s", incoming_dir);

    if (flock(incoming_dir_fd, LOCK_EX | LOCK_NB) == 0) {
        if (is_mounted_same_dev(incoming_dir_parent_fd, incoming_dir_name, uid, caller_uid)) {
            if (umount2(".", MNT_DETACH | UMOUNT_NOFOLLOW) < 0)
                gui_fatal("Cannot umount incoming directory");
        }
    } else if (errno != EWOULDBLOCK) {
        gui_fatal("Failed to acquire lock on directory %s", incoming_dir);
    }

    close(incoming_dir_fd);
    close(incoming_dir_parent_fd);
    free(incoming_dir_copy);
    free(resolved_cwd);
    if (free_incoming_dirs) {
        free(incoming_dir);
        free(incoming_dir_root);
    }

    if (!WIFEXITED(ret)) {
        gui_fatal("Child process exited abnormally");
    }
    return WEXITSTATUS(ret);
}

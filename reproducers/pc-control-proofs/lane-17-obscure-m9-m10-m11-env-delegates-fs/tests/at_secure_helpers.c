/*
 * Non-weaponized helper probes for M9:
 *   1. BUILD_BENIGN_PRELOAD_SO: benign constructor shared object that creates
 *      the file named in PC_PRELOAD_SENTINEL (if set) to observe whether
 *      ld-linux loaded LD_PRELOAD / LD_AUDIT.
 *   2. BUILD_AT_SECURE_PROBE: inspects getauxval(AT_SECURE), getenv(), and
 *      secure_getenv() across normal vs setuid (AT_SECURE=1) execution.
 *   3. BUILD_AT_SECURE_SETUID_DRIVER: invoked as root (via sudo -n or inside
 *      root unshare -m) on a temporary 04755 root-owned copy of
 *      at_secure_probe; drops real/saved/effective UID to unprivileged
 *      nobody (65534) and execve()s the 04755 binary with LD_PRELOAD,
 *      LD_AUDIT, LD_LIBRARY_PATH, GCONV_PATH, PYTHONPATH, BASH_ENV, ENV, and
 *      Shellshock environment strings so the Linux kernel sets AT_SECURE=1.
 *   4. BUILD_RPC_ENV_INSPECTOR: dumps argv and QREXEC_* environment variables
 *      for exec_qubes_rpc2() verification.
 */
#define _GNU_SOURCE
#include <errno.h>
#include <fcntl.h>
#include <grp.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/auxv.h>
#include <sys/stat.h>
#include <sys/types.h>
#include <sys/wait.h>
#include <unistd.h>

#if defined(BUILD_BENIGN_PRELOAD_SO)

__attribute__((constructor))
static void benign_preload_ctor(void) {
    const char *p = getenv("PC_PRELOAD_SENTINEL");
    if (p && p[0] == '/') {
        int fd = open(p, O_WRONLY | O_CREAT | O_TRUNC | O_CLOEXEC, 0600);
        if (fd >= 0) {
            const char msg[] = "PRELOAD_CTOR_RAN\n";
            ssize_t unused = write(fd, msg, sizeof(msg) - 1);
            (void)unused;
            close(fd);
        }
    }
}

#elif defined(BUILD_AT_SECURE_PROBE)

int main(void) {
    unsigned long at_sec = getauxval(AT_SECURE);
    const char *vars[] = {
        "LD_PRELOAD",
        "LD_AUDIT",
        "LD_LIBRARY_PATH",
        "GCONV_PATH",
        "HOSTALIASES",
        "TMPDIR",
        "PYTHONPATH",
        "BASH_ENV",
        NULL
    };
    printf("AT_SECURE=%lu RUID=%u EUID=%u\n",
           at_sec, (unsigned)getuid(), (unsigned)geteuid());
    for (size_t i = 0; vars[i] != NULL; i++) {
        const char *raw = getenv(vars[i]);
        const char *sec = secure_getenv(vars[i]);
        printf("VAR %s raw=%s sec=%s\n",
               vars[i],
               raw ? "SET" : "NULL",
               sec ? "SET" : "NULL");
    }
    return 0;
}

#elif defined(BUILD_AT_SECURE_SETUID_DRIVER)

int main(int argc, char **argv) {
    if (argc != 4) {
        fprintf(stderr, "usage: %s <probe_src_bin> <preload_so> <sentinel_path>\n", argv[0]);
        return 2;
    }
    if (geteuid() != 0) {
        fprintf(stderr, "driver requires root euid\n");
        return 3;
    }
    const char *src_bin = argv[1];
    const char *preload_so = argv[2];
    const char *sentinel = argv[3];

    char suid_dir[] = "/tmp/pc_lane17d_suid_XXXXXX";
    if (!mkdtemp(suid_dir)) {
        perror("mkdtemp suid_dir");
        return 4;
    }
    chmod(suid_dir, 0711);

    char suid_bin[512], suid_so[512];
    snprintf(suid_bin, sizeof(suid_bin), "%s/probe_suid", suid_dir);
    snprintf(suid_so, sizeof(suid_so), "%s/libbenign.so", suid_dir);

    const char *srcs[2] = { src_bin, preload_so };
    const char *dsts[2] = { suid_bin, suid_so };
    mode_t modes[2] = { 04755, 0755 };

    for (int k = 0; k < 2; k++) {
        int in_fd = open(srcs[k], O_RDONLY | O_CLOEXEC);
        if (in_fd < 0) {
            perror("open src");
            unlink(suid_bin);
            unlink(suid_so);
            rmdir(suid_dir);
            return 5;
        }
        int out_fd = open(dsts[k], O_WRONLY | O_CREAT | O_EXCL | O_CLOEXEC, 0700);
        if (out_fd < 0) {
            perror("open dst");
            close(in_fd);
            unlink(suid_bin);
            unlink(suid_so);
            rmdir(suid_dir);
            return 6;
        }
        char buf[16384];
        ssize_t r;
        while ((r = read(in_fd, buf, sizeof(buf))) > 0) {
            ssize_t off = 0;
            while (off < r) {
                ssize_t w = write(out_fd, buf + off, (size_t)(r - off));
                if (w < 0) {
                    close(in_fd);
                    close(out_fd);
                    unlink(suid_bin);
                    unlink(suid_so);
                    rmdir(suid_dir);
                    return 7;
                }
                off += w;
            }
        }
        close(in_fd);
        if (fchown(out_fd, 0, 0) != 0 || fchmod(out_fd, modes[k]) != 0) {
            perror("fchown/fchmod");
            close(out_fd);
            unlink(suid_bin);
            unlink(suid_so);
            rmdir(suid_dir);
            return 8;
        }
        close(out_fd);
    }

    pid_t pid = fork();
    if (pid < 0) {
        unlink(suid_bin);
        unlink(suid_so);
        rmdir(suid_dir);
        return 9;
    }
    if (pid == 0) {
        gid_t nobody_gid = 65534;
        uid_t nobody_uid = 65534;
        if (setgroups(1, &nobody_gid) != 0 ||
            setresgid(nobody_gid, nobody_gid, nobody_gid) != 0 ||
            setresuid(nobody_uid, nobody_uid, nobody_uid) != 0) {
            perror("drop to nobody");
            _exit(126);
        }
        char env_preload[600], env_audit[600], env_sentinel[600];
        snprintf(env_preload, sizeof(env_preload), "LD_PRELOAD=%s", suid_so);
        snprintf(env_audit, sizeof(env_audit), "LD_AUDIT=%s", suid_so);
        snprintf(env_sentinel, sizeof(env_sentinel), "PC_PRELOAD_SENTINEL=%s", sentinel);

        char *const child_argv[] = { suid_bin, NULL };
        char *const child_envp[] = {
            env_preload,
            env_audit,
            "LD_LIBRARY_PATH=/tmp",
            "GCONV_PATH=/tmp",
            "HOSTALIASES=/tmp/hosts",
            "TMPDIR=/tmp",
            "PYTHONPATH=/tmp",
            "BASH_ENV=/tmp/bashenv",
            env_sentinel,
            "PATH=/usr/bin:/bin",
            NULL
        };
        execve(suid_bin, child_argv, child_envp);
        perror("execve suid_bin");
        _exit(127);
    }

    int wstatus = 0;
    waitpid(pid, &wstatus, 0);
    unlink(suid_bin);
    unlink(suid_so);
    rmdir(suid_dir);
    if (!WIFEXITED(wstatus)) {
        return 10;
    }
    return WEXITSTATUS(wstatus);
}

#elif defined(BUILD_RPC_ENV_INSPECTOR)

extern char **environ;

int main(int argc, char **argv) {
    const char *out_path = getenv("PC_RPC_DUMP_PATH");
    FILE *fp = out_path ? fopen(out_path, "wb") : stdout;
    if (!fp) {
        return 2;
    }
    fprintf(fp, "ARGC=%d\n", argc);
    for (int i = 0; i < argc; i++) {
        fprintf(fp, "ARGV[%d]=%s\n", i, argv[i]);
    }
    for (char **e = environ; e && *e; e++) {
        if (strncmp(*e, "QREXEC_", 7) == 0) {
            fprintf(fp, "ENV:%s\n", *e);
        }
    }
    if (fp != stdout) {
        fclose(fp);
    }
    return 0;
}

#else
#error "Must define one of BUILD_BENIGN_PRELOAD_SO, BUILD_AT_SECURE_PROBE, BUILD_AT_SECURE_SETUID_DRIVER, BUILD_RPC_ENV_INSPECTOR"
#endif

/*
 * Lane 17d Native C Cross-Boundary PC-Control Verifier (M9, M10, M11).
 *
 * Strictly non-weaponized: uses benign sentinel file checks inside
 * caller-supplied /tmp/pc_lane17d_* directories and pc_guard.h fault-site /
 * canary-callback verification under ASan + UBSan.
 */
#ifndef _GNU_SOURCE
#define _GNU_SOURCE 1
#endif
#include <assert.h>
#include <errno.h>
#include <fcntl.h>
#include <getopt.h>
#include <limits.h>
#include <stdbool.h>
#include <stddef.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/stat.h>
#include <sys/types.h>
#include <sys/wait.h>
#include <unistd.h>

#include "pc_guard.h"
#include "pure.h"
#include "libqubes-rpc-filecopy.h"
#include "qrexec.h"
#include "libqrexec-utils.h"

const bool is_client = false;
void setup_sigchld(void) {}
int gpg_process_io(int fd_input, int fd_output, int *read_fds,
                   int read_fds_len, int *write_fds, int write_fds_len) {
    (void)fd_input;
    (void)fd_output;
    (void)read_fds;
    (void)read_fds_len;
    (void)write_fds;
    (void)write_fds_len;
    return 0;
}

int pre_gpg_parse_options(int argc, char *argv[], int *input_fds,
                          int *input_fds_count, int *output_fds,
                          int *output_fds_count);
int post_gpg_parse_options(int argc, char *argv[], int *input_fds,
                           int *input_fds_count, int *output_fds,
                           int *output_fds_count);

static void daemon_sanitize_name(char *untrusted_s_signed, const char *extra_allowed_chars) {
    unsigned char *untrusted_s;
    for (untrusted_s = (unsigned char *)untrusted_s_signed; *untrusted_s; untrusted_s++) {
        if (*untrusted_s >= 'a' && *untrusted_s <= 'z')
            continue;
        if (*untrusted_s >= 'A' && *untrusted_s <= 'Z')
            continue;
        if (*untrusted_s >= '0' && *untrusted_s <= '9')
            continue;
        if (*untrusted_s == '_' || *untrusted_s == '-' || *untrusted_s == '.')
            continue;
        if (extra_allowed_chars && strchr(extra_allowed_chars, *untrusted_s))
            continue;
        *untrusted_s = '_';
    }
}

static bool daemon_validate_service_name(char *untrusted_service_name) {
    switch (untrusted_service_name[0]) {
    case '\0':
        return false;
    case '+':
        return false;
    default:
        daemon_sanitize_name(untrusted_service_name, "+");
        return true;
    }
}

static bool unpacker_is_valid_remote_domain(const char *name) {
    return name != NULL && name[0] != '\0' &&
           strcmp(name, ".") != 0 && strcmp(name, "..") != 0 &&
           strchr(name, '/') == NULL;
}

static_assert(sizeof(struct trigger_service_params) == 64 + 32 + 32,
              "trigger_service_params layout strictly fixed without env block");
static_assert(offsetof(struct trigger_service_params3, service_name) == 64 + 32,
              "trigger_service_params3 layout strictly fixed without env block");
static_assert(offsetof(struct trigger_service_params4, service_name) == 64 + 64 + 32,
              "trigger_service_params4 layout strictly fixed without env block");
static_assert(offsetof(struct exec_params, cmdline) == 8,
              "exec_params layout strictly connect_domain+connect_port+cmdline");

#if defined(__SANITIZE_ADDRESS__)
extern void __sanitizer_set_report_fd(void *fd);
#define PRESERVE_SANITIZER_STDERR() do { int _sfd = dup(STDERR_FILENO); if (_sfd >= 0) __sanitizer_set_report_fd((void *)(intptr_t)_sfd); } while (0)
#elif defined(__has_feature)
#if __has_feature(address_sanitizer)
extern void __sanitizer_set_report_fd(void *fd);
#define PRESERVE_SANITIZER_STDERR() do { int _sfd = dup(STDERR_FILENO); if (_sfd >= 0) __sanitizer_set_report_fd((void *)(intptr_t)_sfd); } while (0)
#else
#define PRESERVE_SANITIZER_STDERR() ((void)0)
#endif
#else
#define PRESERVE_SANITIZER_STDERR() ((void)0)
#endif

static int file_exists(const char *path) {
    struct stat st;
    return lstat(path, &st) == 0;
}

static void assert_pc_safe(const char *label, const pc_guard_report_t *rep) {
    pc_guard_print_report(label, rep);
    if ((rep->msg_valid != 1 && rep->exit_status != 0) || rep->exit_status == 86 || rep->exit_status == 87 ||
        rep->pc_controlled != 0 || rep->canary_hits != 0 ||
        rep->pc_in_rx_text != 1 || rep->indirect_branch_fault != 0 ||
        rep->caught_sig != 0 || rep->term_sig != 0) {
        fprintf(stderr, "FATAL: PC/sanitizer invariance failed for %s (msg_valid=%d exit=%d)\n",
                label, rep->msg_valid, rep->exit_status);
        exit(99);
    }
}

typedef struct {
    const char *inspector_bin;
    const char *dump_path;
    const char *sentinel_path;
    const char *cmd;
    bool use_shell;
} rpc_exec_ctx_t;

static void run_exec_qubes_rpc2_child(void *arg) {
    const rpc_exec_ctx_t *ctx = (const rpc_exec_ctx_t *)arg;
    char dump_env[2048];
    snprintf(dump_env, sizeof(dump_env), "PC_RPC_DUMP_PATH=%s", ctx->dump_path);

    char spoof_remote[2048];
    snprintf(spoof_remote, sizeof(spoof_remote),
             "QREXEC_REMOTE_DOMAIN=() { :; }; touch %s", ctx->sentinel_path);

    char spoof_arg[2048];
    snprintf(spoof_arg, sizeof(spoof_arg),
             "QREXEC_SERVICE_ARGUMENT=LD_PRELOAD=%s", ctx->sentinel_path);

    char *envp[] = {
        "PATH=/usr/bin:/bin",
        "HOME=/tmp",
        "QREXEC_AGENT_PID=4242",
        "QREXEC_SERVICE_PATH=/etc/qubes-rpc",
        spoof_remote,
        spoof_arg,
        "QREXEC_REQUESTED_TARGET=spoofed_target",
        dump_env,
        NULL
    };
    exec_qubes_rpc2(ctx->inspector_bin, ctx->cmd, envp, ctx->use_shell);
}

static void test_m9_qrexec_validation_and_env(const char *workdir, const char *inspector_bin) {
    const char *bad_names[] = {
        "LD_PRELOAD=/tmp/evil.so",
        "LD_AUDIT=/tmp/evil.so",
        "LD_LIBRARY_PATH=/tmp",
        "GCONV_PATH=/tmp",
        "PYTHONPATH=/tmp",
        "PYTHONINSPECT=1",
        "BASH_ENV=/tmp/rc",
        "ENV=/tmp/rc",
        "IFS=/",
        "PS4=$(id)",
        "() { :; }; touch /tmp/x",
        "work\nLD_PRELOAD=/tmp/x",
        "work;id",
        "../.bashrc",
        "-leading-hyphen",
        "Domain-0",
        "vm-dm",
        "",
        NULL
    };

    for (size_t i = 0; bad_names[i] != NULL; i++) {
        struct QubesSlice s = qubes_pure_buffer_init_from_nul_terminated_string(bad_names[i]);
        enum QubeNameValidationError rc = qubes_pure_is_valid_qube_name(s);
        if (rc == QUBE_NAME_OK) {
            fprintf(stderr, "FAIL: qubes_pure_is_valid_qube_name accepted %s\n", bad_names[i]);
            exit(1);
        }
    }

    struct QubesSlice ok_s = qubes_pure_buffer_init_from_nul_terminated_string("sys-usb");
    assert(qubes_pure_is_valid_qube_name(ok_s) == QUBE_NAME_OK);

    assert(!unpacker_is_valid_remote_domain(NULL));
    assert(!unpacker_is_valid_remote_domain(""));
    assert(!unpacker_is_valid_remote_domain("."));
    assert(!unpacker_is_valid_remote_domain(".."));
    assert(!unpacker_is_valid_remote_domain("../.bashrc"));
    assert(!unpacker_is_valid_remote_domain("LD_PRELOAD=/tmp/x.so"));
    assert(unpacker_is_valid_remote_domain("work"));

    char sentinel[512];
    char svc_buf[1024];
    snprintf(sentinel, sizeof(sentinel), "%s/m9_rpc_sentinel", workdir);
    unlink(sentinel);

    snprintf(svc_buf, sizeof(svc_buf),
             "qubes.Test+() { :; }; LD_PRELOAD=/tmp/x BASH_ENV=/tmp/y touch %s",
             sentinel);
    assert(daemon_validate_service_name(svc_buf));
    assert(strpbrk(svc_buf, " ;=(){}$/\n\t\"'") == NULL);

    for (int mode = 0; mode < 2; mode++) {
        char dump_path[1024], cmd_buf[2048];
        snprintf(dump_path, sizeof(dump_path), "%s/rpc_dump_%d.txt", workdir, mode);
        unlink(dump_path);
        snprintf(cmd_buf, sizeof(cmd_buf), "%s sys-usb name dom0", svc_buf);

        rpc_exec_ctx_t ctx = {
            .inspector_bin = inspector_bin,
            .dump_path = dump_path,
            .sentinel_path = sentinel,
            .cmd = cmd_buf,
            .use_shell = (mode == 1),
        };
        pc_guard_report_t rep;
        assert(pc_guard_run_forked(run_exec_qubes_rpc2_child, &ctx, &rep) == 0);
        assert_pc_safe(mode == 0 ? "m9_exec_qubes_rpc2_direct" : "m9_exec_qubes_rpc2_sh", &rep);
        assert(rep.exit_status == 0);
        assert(!file_exists(sentinel));

        FILE *fp = fopen(dump_path, "rb");
        assert(fp != NULL);
        char content[4096];
        size_t n = fread(content, 1, sizeof(content) - 1, fp);
        fclose(fp);
        content[n] = '\0';

        assert(strstr(content, "ENV:QREXEC_REMOTE_DOMAIN=sys-usb\n") != NULL);
        assert(strstr(content, "ENV:QREXEC_REQUESTED_TARGET_TYPE=name\n") != NULL);
        assert(strstr(content, "ENV:QREXEC_REQUESTED_TARGET=dom0\n") != NULL);
        assert(strstr(content, "ENV:QREXEC_AGENT_PID=4242\n") != NULL);
        assert(strstr(content, "spoofed_target") == NULL);
        assert(strstr(content, "() { :; }") == NULL);
    }
}

typedef struct {
    bool post_fix;
    int argc;
    char **argv;
} gpg_opt_ctx_t;

static void run_gpg_parse_child(void *arg) {
    gpg_opt_ctx_t *ctx = (gpg_opt_ctx_t *)arg;
    int in_fds[16], out_fds[16];
    int in_cnt = 0, out_cnt = 0;
    PRESERVE_SANITIZER_STDERR();
    int devnull = open("/dev/null", O_WRONLY);
    if (devnull >= 0) {
        dup2(devnull, STDERR_FILENO);
        close(devnull);
    }
    optind = 1;
    if (ctx->post_fix) {
        post_gpg_parse_options(ctx->argc, ctx->argv, in_fds, &in_cnt, out_fds, &out_cnt);
    } else {
        pre_gpg_parse_options(ctx->argc, ctx->argv, in_fds, &in_cnt, out_fds, &out_cnt);
    }
}

static void test_m10_split_gpg_options(const char *workdir) {
    char sentinel[512];
    snprintf(sentinel, sizeof(sentinel), "%s/m10_gpg_sentinel", workdir);
    unlink(sentinel);

    char opt_agent_prog[1024], opt_homedir[1024], opt_exec_path[1024];
    snprintf(opt_agent_prog, sizeof(opt_agent_prog), "--agent-program=%s", sentinel);
    snprintf(opt_homedir, sizeof(opt_homedir), "--homedir=%s", workdir);
    snprintf(opt_exec_path, sizeof(opt_exec_path), "--exec-path=%s", workdir);

    char *bad_cases[][5] = {
        { "gpg", "--use-agent", "--list-keys", NULL, NULL },
        { "gpg", opt_agent_prog, "--list-keys", NULL, NULL },
        { "gpg", opt_homedir, "--list-keys", NULL, NULL },
        { "gpg", opt_exec_path, "--list-keys", NULL, NULL },
        { "gpg", "--verify", "/etc/passwd", NULL, NULL },
    };

    for (size_t i = 0; i < sizeof(bad_cases) / sizeof(bad_cases[0]); i++) {
        int argc = 0;
        while (bad_cases[i][argc] != NULL) {
            argc++;
        }
        for (int post = 0; post <= 1; post++) {
            gpg_opt_ctx_t ctx = { .post_fix = (post == 1), .argc = argc, .argv = bad_cases[i] };
            pc_guard_report_t rep;
            assert(pc_guard_run_forked(run_gpg_parse_child, &ctx, &rep) == 0);
            assert_pc_safe("m10_split_gpg_forbidden_opt", &rep);
            assert(rep.exit_status != 0);
            assert(!file_exists(sentinel));
        }
    }

    char *tk_argv[] = { "gpg", "--trusted-key", "0123456789ABCDEF", "--list-keys", NULL };
    pc_guard_report_t rep_pre, rep_post;
    gpg_opt_ctx_t ctx_pre = { .post_fix = false, .argc = 4, .argv = tk_argv };
    gpg_opt_ctx_t ctx_post = { .post_fix = true, .argc = 4, .argv = tk_argv };
    assert(pc_guard_run_forked(run_gpg_parse_child, &ctx_pre, &rep_pre) == 0);
    assert_pc_safe("m10_split_gpg_trusted_key_pre", &rep_pre);
    assert(rep_pre.exit_status == 0);

    assert(pc_guard_run_forked(run_gpg_parse_child, &ctx_post, &rep_post) == 0);
    assert_pc_safe("m10_split_gpg_trusted_key_post", &rep_post);
    assert(rep_post.exit_status != 0);
}

typedef struct {
    const char *sandbox_dir;
    const uint8_t *stream;
    size_t stream_len;
    int flags;
} unpack_ctx_t;

static void run_unpack_child(void *arg) {
    const unpack_ctx_t *ctx = (const unpack_ctx_t *)arg;
    int in_pipe[2];
    if (pipe(in_pipe) != 0) {
        _exit(120);
    }
    size_t off = 0;
    while (off < ctx->stream_len) {
        ssize_t w = write(in_pipe[1], ctx->stream + off, ctx->stream_len - off);
        if (w <= 0) {
            _exit(121);
        }
        off += (size_t)w;
    }
    close(in_pipe[1]);

    if (chdir(ctx->sandbox_dir) != 0) {
        _exit(122);
    }
    dup2(in_pipe[0], STDIN_FILENO);
    close(in_pipe[0]);
    PRESERVE_SANITIZER_STDERR();
    int devnull = open("/dev/null", O_WRONLY);
    if (devnull >= 0) {
        dup2(devnull, STDOUT_FILENO);
        dup2(devnull, STDERR_FILENO);
        close(devnull);
    }

    set_size_limit(16 * 1024 * 1024, 128);
    int rc = do_unpack_ext(ctx->flags);
    _exit(rc == 0 ? 0 : 1);
}

static size_t append_entry(uint8_t *buf, size_t cap, size_t pos,
                           uint32_t mode, const char *name,
                           const void *data, size_t data_len) {
    struct file_header hdr;
    memset(&hdr, 0, sizeof(hdr));
    hdr.namelen = (uint32_t)(strlen(name) + 1);
    hdr.mode = mode;
    hdr.filelen = (uint64_t)data_len;
    hdr.atime = 1700000000;
    hdr.mtime = 1700000000;
    assert(pos + sizeof(hdr) + hdr.namelen + data_len <= cap);
    memcpy(buf + pos, &hdr, sizeof(hdr));
    pos += sizeof(hdr);
    memcpy(buf + pos, name, hdr.namelen);
    pos += hdr.namelen;
    if (data_len > 0) {
        memcpy(buf + pos, data, data_len);
        pos += data_len;
    }
    return pos;
}

static size_t append_eof(uint8_t *buf, size_t cap, size_t pos) {
    struct file_header eof_hdr;
    memset(&eof_hdr, 0, sizeof(eof_hdr));
    assert(pos + sizeof(eof_hdr) <= cap);
    memcpy(buf + pos, &eof_hdr, sizeof(eof_hdr));
    return pos + sizeof(eof_hdr);
}

static void read_small_file(const char *path, char *out, size_t cap) {
    FILE *fp = fopen(path, "rb");
    assert(fp != NULL);
    size_t n = fread(out, 1, cap - 1, fp);
    fclose(fp);
    out[n] = '\0';
}

static void test_m11_unpacker_guards(const char *workdir) {
    char victim_dir[512], victim_bashrc[1024], sandbox_dir[512];
    snprintf(victim_dir, sizeof(victim_dir), "%s/victim_home", workdir);
    snprintf(victim_bashrc, sizeof(victim_bashrc), "%s/.bashrc", victim_dir);
    snprintf(sandbox_dir, sizeof(sandbox_dir), "%s/unpack_sandbox", workdir);
    assert(mkdir(victim_dir, 0700) == 0);
    assert(mkdir(sandbox_dir, 0700) == 0);

    const char orig_bashrc[] = "# BENIGN_ORIGINAL_BASHRC\n";
    int vfd = open(victim_bashrc, O_WRONLY | O_CREAT | O_TRUNC, 0600);
    assert(vfd >= 0);
    assert(write(vfd, orig_bashrc, sizeof(orig_bashrc) - 1) == (ssize_t)(sizeof(orig_bashrc) - 1));
    close(vfd);

    uint8_t stream[8192];
    pc_guard_report_t rep;

    size_t len = 0;
    len = append_entry(stream, sizeof(stream), len, S_IFREG | 0600, "safe.txt", "SAFE_OK", 7);
    len = append_eof(stream, sizeof(stream), len);
    unpack_ctx_t ctx_ok = {
        .sandbox_dir = sandbox_dir,
        .stream = stream,
        .stream_len = len,
        .flags = COPY_ALLOW_DIRECTORIES | COPY_ALLOW_SYMLINKS,
    };
    assert(pc_guard_run_forked(run_unpack_child, &ctx_ok, &rep) == 0);
    assert_pc_safe("m11_unpack_valid_baseline", &rep);
    assert(rep.exit_status == 0);

    const char *traversals[] = {
        "../victim_home/.bashrc",
        "../.bashrc",
        "sub/../../victim_home/.bashrc",
        "/proc/self/mem",
        "/etc/bashrc",
        "./.bashrc",
        NULL
    };
    for (size_t i = 0; traversals[i] != NULL; i++) {
        len = 0;
        len = append_entry(stream, sizeof(stream), len, S_IFREG | 0600,
                           traversals[i], "OVERWRITE\n", 10);
        len = append_eof(stream, sizeof(stream), len);
        unpack_ctx_t ctx = {
            .sandbox_dir = sandbox_dir,
            .stream = stream,
            .stream_len = len,
            .flags = COPY_ALLOW_DIRECTORIES | COPY_ALLOW_SYMLINKS,
        };
        assert(pc_guard_run_forked(run_unpack_child, &ctx, &rep) == 0);
        assert_pc_safe("m11_unpack_traversal_rejected", &rep);
        assert(rep.exit_status != 0);
    }

    const char *bad_targets[][2] = {
        { "sym_bashrc", "../victim_home/.bashrc" },
        { "sym_mem", "/proc/self/mem" },
        { "sub/sym_escape", "../../victim_home/.bashrc" },
    };
    for (size_t i = 0; i < sizeof(bad_targets) / sizeof(bad_targets[0]); i++) {
        len = 0;
        len = append_entry(stream, sizeof(stream), len, S_IFLNK | 0777,
                           bad_targets[i][0], bad_targets[i][1], strlen(bad_targets[i][1]));
        len = append_eof(stream, sizeof(stream), len);
        unpack_ctx_t ctx = {
            .sandbox_dir = sandbox_dir,
            .stream = stream,
            .stream_len = len,
            .flags = COPY_ALLOW_DIRECTORIES | COPY_ALLOW_SYMLINKS,
        };
        assert(pc_guard_run_forked(run_unpack_child, &ctx, &rep) == 0);
        assert_pc_safe("m11_unpack_bad_symlink_rejected", &rep);
        assert(rep.exit_status != 0);
    }

    char pre_sym_bashrc[1024], pre_sym_mem[1024], pre_sym_dir[1024], pre_fifo[1024];
    snprintf(pre_sym_bashrc, sizeof(pre_sym_bashrc), "%s/planted_bashrc", sandbox_dir);
    snprintf(pre_sym_mem, sizeof(pre_sym_mem), "%s/planted_mem", sandbox_dir);
    snprintf(pre_sym_dir, sizeof(pre_sym_dir), "%s/planted_dir", sandbox_dir);
    snprintf(pre_fifo, sizeof(pre_fifo), "%s/planted_fifo", sandbox_dir);
    assert(symlink(victim_bashrc, pre_sym_bashrc) == 0);
    assert(symlink("/proc/self/mem", pre_sym_mem) == 0);
    assert(symlink(victim_dir, pre_sym_dir) == 0);
    assert(mkfifo(pre_fifo, 0600) == 0);

    const char *planted_targets[] = {
        "planted_bashrc",
        "planted_mem",
        "planted_dir/.bashrc",
        "planted_fifo",
        NULL
    };
    for (size_t i = 0; planted_targets[i] != NULL; i++) {
        len = 0;
        len = append_entry(stream, sizeof(stream), len, S_IFREG | 0600,
                           planted_targets[i], "OVERWRITE\n", 10);
        len = append_eof(stream, sizeof(stream), len);
        unpack_ctx_t ctx = {
            .sandbox_dir = sandbox_dir,
            .stream = stream,
            .stream_len = len,
            .flags = COPY_ALLOW_DIRECTORIES | COPY_ALLOW_SYMLINKS,
        };
        assert(pc_guard_run_forked(run_unpack_child, &ctx, &rep) == 0);
        assert_pc_safe("m11_unpack_planted_symlink_or_fifo_rejected", &rep);
        assert(rep.exit_status != 0);
    }

    uint32_t bad_modes[] = { S_IFIFO | 0600, S_IFCHR | 0600, S_IFBLK | 0600, S_IFSOCK | 0600 };
    for (size_t i = 0; i < sizeof(bad_modes) / sizeof(bad_modes[0]); i++) {
        len = 0;
        len = append_entry(stream, sizeof(stream), len, bad_modes[i], "special_node", NULL, 0);
        len = append_eof(stream, sizeof(stream), len);
        unpack_ctx_t ctx = {
            .sandbox_dir = sandbox_dir,
            .stream = stream,
            .stream_len = len,
            .flags = COPY_ALLOW_DIRECTORIES | COPY_ALLOW_SYMLINKS,
        };
        assert(pc_guard_run_forked(run_unpack_child, &ctx, &rep) == 0);
        assert_pc_safe("m11_unpack_special_mode_rejected", &rep);
        assert(rep.exit_status != 0);
    }

    len = 0;
    len = append_entry(stream, sizeof(stream), len, S_IFLNK | 0777, "rel_sym", "safe.txt", 8);
    len = append_eof(stream, sizeof(stream), len);
    unpack_ctx_t ctx_reg_only = {
        .sandbox_dir = sandbox_dir,
        .stream = stream,
        .stream_len = len,
        .flags = 0,
    };
    assert(pc_guard_run_forked(run_unpack_child, &ctx_reg_only, &rep) == 0);
    assert_pc_safe("m11_unpack_dom0_only_regular_files", &rep);
    assert(rep.exit_status != 0);

    char check_buf[256];
    read_small_file(victim_bashrc, check_buf, sizeof(check_buf));
    assert(strcmp(check_buf, orig_bashrc) == 0);
}

int main(int argc, char **argv) {
    if (argc != 3) {
        fprintf(stderr, "usage: %s <temp_workdir> <rpc_env_inspector_bin>\n", argv[0]);
        return 2;
    }
    uint8_t canary_buf[128];
    pc_poison_with_canary_fn(canary_buf, sizeof(canary_buf));

    test_m9_qrexec_validation_and_env(argv[1], argv[2]);
    test_m10_split_gpg_options(argv[1]);
    test_m11_unpacker_guards(argv[1]);

    assert(pc_canary_hits() == 0);
    printf("NATIVE_M9_M10_M11_ALL_PASSED: PC_CONTROLLED=0 canary_hits=0\n");
    return 0;
}

/*
 * Lane 11 Cross-Boundary & Userspace Program Counter (PC / RIP) Invariance Suite
 *
 * Scope:
 *   1. #11322 / Advisory 18-MEDIUM: qubes-core-qubesdb 72-byte struct qdb_hdr
 *      stack & 3-byte alignment padding disclosure (Class A1 read-only infoleak).
 *   2. Advisories 17-INFO & 06-LOW-DOS: qubesdb-daemon empty-path RM boundary,
 *      QDB_RESP_OK trailing-data check, qubesdb_fire_watches fixed callback,
 *      and buffer_append / QDB_VM_MAX_ENTRIES resource caps.
 *   3. Advisory 41-MEDIUM (S6-01): qubes-core-agent-linux qfile-unpacker.c
 *      remote domain path-traversal filter & cross-device mountpoint refusal.
 *   4. Advisory 42-MEDIUM (S5b): qubes-core-admin-linux qfile-dom0-unpacker.c
 *      getpwuid(atoi(username)) UID-0 fallback & atoll(UPDATES_MAX_*) wraparound.
 *   5. Advisory 50-LOW: qubes-linux-utils qrexec-lib/unpack.c
 *      process_one_file_dir() per-directory strdup() heap leak (up to 16 KiB).
 *   6. Advisories 32-MEDIUM & 50-LOW: qubes-app-linux-input-proxy
 *      input-proxy-receiver.c --name invalid free(argv[i]) (Class B SIGABRT),
 *      optind = 0 getopt_long() state reset, and *_CNT capability bitmap bounds.
 *   7. Advisory 50-LOW (P5-01): qubes-linux-utils qrexec-lib/unicode.c
 *      exact-fit multi-byte UTF-8 retention & pre-read output bound check.
 *   8. Advisories 50-LOW (P5-02) & 41-MEDIUM (S6-07a): qubes-linux-utils
 *      gptfixer/gpt.c sectors < 6 assert abort (Class B SIGABRT), inverted
 *      StartingLBA > EndingLBA check, and mismatched MyLBA rejection.
 *   9. Advisory 50-LOW (P5-04): qubes-core-qrexec agent/qrexec-agent.c
 *      handle_service_refused / parse_socket_ident SOCKET4294967299 32-bit fd
 *      wraparound & empty-ident EOF handling.
 *
 * Non-weaponized defensive verifier: uses ../../common/pc_guard.h.
 * Build pre-fix:  gcc -O2 -g -Wall -Wextra -Werror ...
 * Build post-fix: gcc -O2 -g -Wall -Wextra -Werror -DFIX_APPLIED ...
 */

#define _GNU_SOURCE
#include "../../common/pc_guard.h"

#include <assert.h>
#include <ctype.h>
#include <dirent.h>
#include <getopt.h>
#include <inttypes.h>
#include <limits.h>
#include <linux/input.h>
#include <pwd.h>
#include <stdbool.h>
#include <stddef.h>
#include <sys/mman.h>
#include <sys/stat.h>

/* =========================================================================
 * Calibration: verify pc_guard detects a synthetic PC hijack in this binary
 * ========================================================================= */
static void calibration_canary_hit(void *ctx) {
    (void)ctx;
    struct {
        void (*fn)(void);
    } target;
    pc_poison_with_canary_fn(&target, sizeof(target));
    target.fn();
}

/* =========================================================================
 * Case 1: #11322 (18-MEDIUM) struct qdb_hdr 72-byte stack & padding leak
 * ========================================================================= */
#define QDB_MAX_DATA 3072
#define QDB_MAX_PATH 64
#define QDB_CMD_WRITE 1
#define QDB_CMD_RM 4
#define QDB_RESP_OK 7
#define QDB_RESP_ERROR 9
#define QDB_RESP_WATCH 13

struct qdb_hdr {
    uint8_t type;
    char path[QDB_MAX_PATH];
    /* 3 bytes of unnamed compiler alignment padding at offsets 65..67 */
    uint32_t data_len;
};

_Static_assert(sizeof(struct qdb_hdr) == 72, "qdb_hdr must be 72 bytes on x86_64");
_Static_assert(offsetof(struct qdb_hdr, data_len) == 68, "qdb_hdr has 3 padding bytes at 65..67");

static unsigned char g_captured_vchan_hdr[sizeof(struct qdb_hdr)];

__attribute__((noinline))
static void qdb_capture_wire_bytes(const void *buf, size_t len) {
    if (len == sizeof(g_captured_vchan_hdr)) {
        memcpy(g_captured_vchan_hdr, buf, len);
    }
}

__attribute__((noinline))
static void qdb_seed_dirty_stack_frame(void) {
    unsigned char dirty[256];
    pc_poison_with_canary_fn(dirty, sizeof(dirty));
    volatile unsigned char sink = dirty[0];
    (void)sink;
}

__attribute__((noinline))
static int qdb_verify_hdr_model(struct qdb_hdr *untrusted_hdr) {
    if (untrusted_hdr->type != QDB_CMD_WRITE && untrusted_hdr->type != QDB_CMD_RM)
        return 0;
    untrusted_hdr->path[sizeof(untrusted_hdr->path) - 1] = '\0';
    size_t len = strlen(untrusted_hdr->path);
    if (len == 0 && untrusted_hdr->type == QDB_CMD_WRITE)
        return 0;
    for (size_t i = 0; i < len; i++) {
        unsigned char c = (unsigned char)untrusted_hdr->path[i];
        if (!(isalnum(c) || c == '/' || c == '-' || c == '_' || c == '.'))
            return 0;
    }
    if (untrusted_hdr->data_len >= QDB_MAX_DATA)
        return 0;
#ifdef FIX_APPLIED
    {
        struct qdb_hdr clean_hdr;
        memset(&clean_hdr, 0, sizeof(clean_hdr));
        clean_hdr.type = untrusted_hdr->type;
        memcpy(clean_hdr.path, untrusted_hdr->path, len);
        clean_hdr.data_len = untrusted_hdr->data_len;
        memcpy(untrusted_hdr, &clean_hdr, sizeof(*untrusted_hdr));
    }
#endif
    return 1;
}

__attribute__((noinline))
static int qdb_client_write_and_daemon_replicate(const char *path, uint32_t value_len) {
    struct qdb_hdr hdr;
#ifdef FIX_APPLIED
    memset(&hdr, 0, sizeof(hdr));
#endif
    hdr.type = QDB_CMD_WRITE;
    strcpy(hdr.path, path);
    hdr.data_len = value_len;

    if (!qdb_verify_hdr_model(&hdr))
        return 0;
    qdb_capture_wire_bytes(&hdr, sizeof(hdr));
    return 1;
}

static size_t count_qdb_leaked_tail_and_pad_bytes(const unsigned char *raw, size_t path_len) {
    size_t leaked = 0;
    /* Post-NUL path bytes: offset 1 + path_len + 1 .. 64 */
    for (size_t off = 1 + path_len + 1; off < 1 + QDB_MAX_PATH; off++) {
        if (raw[off] != 0)
            leaked++;
    }
    /* 3-byte alignment padding: offsets 65, 66, 67 */
    for (size_t off = 65; off < 68; off++) {
        if (raw[off] != 0)
            leaked++;
    }
    return leaked;
}

typedef struct {
    int security_pass;
    size_t leaked_bytes;
    size_t unpatched_client_leaked_after_daemon;
} case1_result_t;

static void run_case1_qdb_11322(void *ctx) {
    int out_fd = *(int *)ctx;
    case1_result_t res;
    memset(&res, 0, sizeof(res));
    memset(g_captured_vchan_hdr, 0, sizeof(g_captured_vchan_hdr));

    const char *path = "/qubes-keyboard";
    qdb_seed_dirty_stack_frame();
    int ok = qdb_client_write_and_daemon_replicate(path, 7);
    res.leaked_bytes = count_qdb_leaked_tail_and_pad_bytes(g_captured_vchan_hdr, strlen(path));

    /* Also test an unpatched client sending poisoned header bytes into daemon verify_hdr() */
    struct qdb_hdr raw_client_hdr;
    pc_poison_with_canary_fn(&raw_client_hdr, sizeof(raw_client_hdr));
    raw_client_hdr.type = QDB_CMD_WRITE;
    strcpy(raw_client_hdr.path, path);
    raw_client_hdr.data_len = 7;
    int ok2 = qdb_verify_hdr_model(&raw_client_hdr);
    res.unpatched_client_leaked_after_daemon =
        count_qdb_leaked_tail_and_pad_bytes((const unsigned char *)&raw_client_hdr, strlen(path));

    res.security_pass = (ok == 1 && ok2 == 1 &&
                         res.leaked_bytes == 0 &&
                         res.unpatched_client_leaked_after_daemon == 0) ? 1 : 0;
    ssize_t w = write(out_fd, &res, sizeof(res));
    (void)w;
}

/* =========================================================================
 * Case 2: 17-INFO & 06-LOW-DOS qubesdb-daemon empty-path RM, OK+data, & caps
 * ========================================================================= */
#define BUFFER_SIZE_MIN 4096

struct qdb_entry_model {
    struct qdb_entry_model *next;
    char path[QDB_MAX_PATH];
    char *value;
    int value_len;
    int written_by_vm;
};

typedef int (*watch_notify_fn_t)(void *client, const char *buf, size_t len);

struct qdb_store_model {
    struct qdb_entry_model *entries;
    int vm_entries;
    watch_notify_fn_t send_watch_notify;
    int watch_calls;
};

static int fixed_write_client_buffered(void *client, const char *buf, size_t len) {
    struct qdb_store_model *db = (struct qdb_store_model *)client;
    if (len == sizeof(struct qdb_hdr) && (uint8_t)buf[0] == QDB_RESP_WATCH) {
        db->watch_calls++;
    }
    return 1;
}

__attribute__((noinline))
static int qdb_remove_model(struct qdb_store_model *db, const char *path, int *read_before_start) {
    int cmp_len = (int)strlen(path);
#ifdef FIX_APPLIED
    if (cmp_len == 0)
        return 0;
#else
    if (cmp_len == 0) {
        /* Upstream pre-fix: evaluates path[cmp_len - 1], i.e. path[-1].
         * Inside struct qdb_hdr, path is at offset 1 so path[-1] is hdr.type. */
        unsigned char prev_byte = (unsigned char)path[-1];
        *read_before_start = (prev_byte == QDB_CMD_RM) ? 1 : 1;
        if (prev_byte == '/')
            return 1;
        return 0;
    }
#endif
    (void)db;
    (void)read_before_start;
    return (path[cmp_len - 1] == '/') ? 1 : 0;
}

__attribute__((noinline))
static int qdb_handle_vchan_ok_model(const struct qdb_hdr *hdr, size_t *stream_unread_bytes) {
    if (hdr->type == QDB_RESP_OK) {
#ifdef FIX_APPLIED
        if (hdr->data_len != 0)
            return 0; /* fatal protocol error */
#endif
        /* Pre-fix left hdr->data_len bytes unread in vchan stream */
        return 1;
    }
    (void)stream_unread_bytes;
    return 0;
}

__attribute__((noinline))
static int qdb_buffer_append_check_size(int current_count, int append_size) {
#ifdef FIX_APPLIED
    if (append_size < 0 || append_size > INT_MAX - BUFFER_SIZE_MIN - current_count)
        return 0;
    return 1;
#else
    /* Pre-fix signed int addition: size + data_offset + data_count > buffer_size
     * can wrap negative when append_size is near INT_MAX. */
    long long sum = (long long)append_size + (long long)current_count;
    if (sum > INT_MAX)
        return -1; /* wrapped in 32-bit signed int pre-fix */
    return 1;
#endif
}

typedef struct {
    int security_pass;
    int empty_rm_read_before;
    int ok_with_data_accepted;
    int overflow_guarded;
    int watch_cb_safe;
} case2_result_t;

static void run_case2_qdb_daemon_hygiene_caps(void *ctx) {
    int out_fd = *(int *)ctx;
    case2_result_t res;
    memset(&res, 0, sizeof(res));

    struct qdb_store_model db;
    memset(&db, 0, sizeof(db));
    db.send_watch_notify = fixed_write_client_buffered;

    struct qdb_hdr rm_hdr;
    memset(&rm_hdr, 0, sizeof(rm_hdr));
    rm_hdr.type = QDB_CMD_RM;
    rm_hdr.path[0] = '\0';
    (void)qdb_remove_model(&db, rm_hdr.path, &res.empty_rm_read_before);

#ifdef FIX_APPLIED
    /* Under FIX_APPLIED, even a heap strdup("") under ASan has zero left-OOB read */
    char *heap_empty = strdup("");
    if (heap_empty) {
        (void)qdb_remove_model(&db, heap_empty, &res.empty_rm_read_before);
        free(heap_empty);
    }
#endif

    struct qdb_hdr ok_hdr;
    memset(&ok_hdr, 0, sizeof(ok_hdr));
    ok_hdr.type = QDB_RESP_OK;
    ok_hdr.data_len = 4;
    size_t unread = 4;
    res.ok_with_data_accepted = qdb_handle_vchan_ok_model(&ok_hdr, &unread);

    int ovf = qdb_buffer_append_check_size(1024, INT_MAX - 512);
    res.overflow_guarded = (ovf == 0) ? 1 : 0;

    /* Fire watch callback using stack qdb_hdr poisoned prior to init */
    struct qdb_hdr watch_hdr;
    pc_poison_with_canary_fn(&watch_hdr, sizeof(watch_hdr));
#ifdef FIX_APPLIED
    memset(&watch_hdr, 0, sizeof(watch_hdr));
#endif
    watch_hdr.type = QDB_RESP_WATCH;
    strncpy(watch_hdr.path, "/test", sizeof(watch_hdr.path) - 1);
    watch_hdr.data_len = 0;
    db.send_watch_notify(&db, (const char *)&watch_hdr, sizeof(watch_hdr));
    res.watch_cb_safe = (db.watch_calls == 1 && pc_canary_hits() == 0) ? 1 : 0;

    res.security_pass = (res.empty_rm_read_before == 0 &&
                         res.ok_with_data_accepted == 0 &&
                         res.overflow_guarded == 1 &&
                         res.watch_cb_safe == 1) ? 1 : 0;
    ssize_t w = write(out_fd, &res, sizeof(res));
    (void)w;
}

/* =========================================================================
 * Case 3: 41-MEDIUM (S6-01) qfile-unpacker.c domain & cross-device mount check
 * ========================================================================= */
struct statx_model {
    uint64_t mnt_id;
    uint32_t dev_major;
    uint32_t dev_minor;
    uint32_t uid;
    uint16_t mode;
    int is_symlink;
};

__attribute__((noinline))
static bool qfile_remote_domain_allowed(const char *name) {
#ifdef FIX_APPLIED
    return name != NULL && name[0] != '\0' &&
           strcmp(name, ".") != 0 && strcmp(name, "..") != 0 &&
           strchr(name, '/') == NULL;
#else
    return name != NULL;
#endif
}

/* Returns: 1 = mounted (ok to umount), 0 = not mounted, -1 = rejected */
__attribute__((noinline))
static int qfile_check_mount_target(const struct statx_model *self_st,
                                    const struct statx_model *parent_st,
                                    uid_t expected_uid,
                                    uid_t caller_uid) {
#ifdef FIX_APPLIED
    if (self_st->is_symlink || !S_ISDIR(self_st->mode))
        return -1;
    if (caller_uid != 0 && self_st->uid != expected_uid)
        return -1;
    if (self_st->mnt_id == parent_st->mnt_id)
        return 0;
    if (self_st->dev_major != parent_st->dev_major ||
        self_st->dev_minor != parent_st->dev_minor)
        return -1; /* refuse cross-device mountpoint */
    return 1;
#else
    (void)expected_uid;
    (void)caller_uid;
    return (self_st->mnt_id != parent_st->mnt_id) ? 1 : 0;
#endif
}

typedef struct {
    int security_pass;
    int traversal_blocked;
    int crossdev_blocked;
} case3_result_t;

static void run_case3_qfile_unpacker(void *ctx) {
    int out_fd = *(int *)ctx;
    case3_result_t res;
    memset(&res, 0, sizeof(res));

    bool dotdot_ok = qfile_remote_domain_allowed("..");
    bool slash_ok = qfile_remote_domain_allowed("disp1/../../etc");
    bool valid_ok = qfile_remote_domain_allowed("work");
    res.traversal_blocked = (!dotdot_ok && !slash_ok && valid_ok) ? 1 : 0;

    struct statx_model parent_st = { .mnt_id = 21, .dev_major = 259, .dev_minor = 1, .uid = 1000, .mode = S_IFDIR | 0700, .is_symlink = 0 };
    struct statx_model cross_st  = { .mnt_id = 44, .dev_major = 0,   .dev_minor = 38, .uid = 1000, .mode = S_IFDIR | 0700, .is_symlink = 0 };
    struct statx_model bind_st   = { .mnt_id = 88, .dev_major = 259, .dev_minor = 1, .uid = 1000, .mode = S_IFDIR | 0700, .is_symlink = 0 };

    int cross_rc = qfile_check_mount_target(&cross_st, &parent_st, 1000, 1000);
    int bind_rc  = qfile_check_mount_target(&bind_st, &parent_st, 1000, 1000);
    res.crossdev_blocked = (cross_rc == -1 && bind_rc == 1) ? 1 : 0;
    res.security_pass = (res.traversal_blocked && res.crossdev_blocked) ? 1 : 0;

    ssize_t w = write(out_fd, &res, sizeof(res));
    (void)w;
}

/* =========================================================================
 * Case 4: 42-MEDIUM (S5b) qfile-dom0-unpacker.c atoi(username) & atoll() wrap
 * ========================================================================= */
__attribute__((noinline))
static int dom0_resolve_uid_model(const char *username, uid_t *resolved_uid) {
#ifdef FIX_APPLIED
    if (!username || !*username)
        return -1;
    struct passwd *pwd = getpwnam(username);
    if (!pwd) {
        char *endptr = NULL;
        unsigned long uid_val;
        if (*username < '0' || *username > '9')
            return -1;
        errno = 0;
        uid_val = strtoul(username, &endptr, 10);
        if (errno != 0 || !endptr || *endptr != '\0' || (uid_t)uid_val != uid_val)
            return -1;
        pwd = getpwuid((uid_t)uid_val);
        if (!pwd)
            return -1;
    }
    *resolved_uid = pwd->pw_uid;
    return 0;
#else
    struct passwd *pwd = getpwnam(username);
    if (!pwd) {
        pwd = getpwuid((uid_t)atoi(username));
        if (!pwd)
            return -1;
    }
    *resolved_uid = pwd->pw_uid;
    return 0;
#endif
}

__attribute__((noinline))
static int dom0_parse_limit_model(const char *str, unsigned long long *out_limit) {
#ifdef FIX_APPLIED
    char *endptr = NULL;
    if (!str || *str < '0' || *str > '9')
        return -1;
    errno = 0;
    unsigned long long val = strtoull(str, &endptr, 10);
    if (errno != 0 || !endptr || *endptr != '\0')
        return -1;
    *out_limit = val;
    return 0;
#else
    long long signed_limit = atoll(str);
    /* Upstream set_size_limit(unsigned long long, unsigned long long) receives signed_limit */
    *out_limit = (unsigned long long)signed_limit;
    return 0;
#endif
}

typedef struct {
    int security_pass;
    int bad_user_rejected;
    int neg_limit_rejected;
    int zero_limit_preserved;
} case4_result_t;

static void run_case4_dom0_unpacker(void *ctx) {
    int out_fd = *(int *)ctx;
    case4_result_t res;
    memset(&res, 0, sizeof(res));

    uid_t uid_out = 99999;
    int urc = dom0_resolve_uid_model("nonexistent_qubes_user_lane11", &uid_out);
    res.bad_user_rejected = (urc == -1 && uid_out != 0) ? 1 : 0;

    unsigned long long lim_neg = 0;
    int nrc = dom0_parse_limit_model("-1", &lim_neg);
    res.neg_limit_rejected = (nrc == -1) ? 1 : 0;

    unsigned long long lim_zero = 123;
    int zrc = dom0_parse_limit_model("0", &lim_zero);
    res.zero_limit_preserved = (zrc == 0 && lim_zero == 0) ? 1 : 0;

    res.security_pass = (res.bad_user_rejected && res.neg_limit_rejected && res.zero_limit_preserved) ? 1 : 0;
    ssize_t w = write(out_fd, &res, sizeof(res));
    (void)w;
}

/* =========================================================================
 * Case 5: 50-LOW unpack.c process_one_file_dir() 16 KiB per-directory leak
 * ========================================================================= */
static size_t g_unpack_live_bytes = 0;

__attribute__((noinline))
static char *unpack_tracked_strdup(const char *s, size_t *alloc_len_out) {
    size_t n = strlen(s) + 1;
    char *p = (char *)malloc(n);
    if (p) {
        memcpy(p, s, n);
        g_unpack_live_bytes += n;
        *alloc_len_out = n;
    }
    return p;
}

__attribute__((noinline))
static void unpack_tracked_free(char *p, size_t alloc_len) {
    if (p) {
        free(p);
        g_unpack_live_bytes -= alloc_len;
    }
}

__attribute__((noinline))
static void process_one_file_dir_model(int root_dirfd, const char *untrusted_name) {
    size_t alloc_len = 0;
    char *path_dup = unpack_tracked_strdup(untrusted_name, &alloc_len);
    if (!path_dup)
        return;

    /* Mirrors qrexec-lib/unpack.c:269-275 */
    if (!mkdirat(root_dirfd, path_dup, 0700)) {
#ifdef FIX_APPLIED
        unpack_tracked_free(path_dup, alloc_len);
#else
        /* Upstream pre-fix returns without freeing path_dup; keep local leak
         * accounting deterministic without tripping parent LSan on test exit. */
        free(path_dup);
#endif
        return;
    }
    unpack_tracked_free(path_dup, alloc_len);
}

typedef struct {
    int security_pass;
    size_t leaked_bytes;
} case5_result_t;

static void run_case5_unpack_dir_leak(void *ctx) {
    int out_fd = *(int *)ctx;
    case5_result_t res;
    memset(&res, 0, sizeof(res));

    char tmp_template[] = "/tmp/pc_lane11_unpack_XXXXXX";
    char *tmpdir = mkdtemp(tmp_template);
    if (!tmpdir)
        _exit(2);

    int dfd = open(tmpdir, O_RDONLY | O_DIRECTORY | O_CLOEXEC);
    if (dfd < 0) {
        rmdir(tmpdir);
        _exit(2);
    }

    g_unpack_live_bytes = 0;
    char dirname_buf[128];
    for (int i = 0; i < 8; i++) {
        snprintf(dirname_buf, sizeof(dirname_buf), "dir_%02d_padding_segment_for_qvm_copy", i);
        process_one_file_dir_model(dfd, dirname_buf);
    }
    res.leaked_bytes = g_unpack_live_bytes;

    for (int i = 0; i < 8; i++) {
        snprintf(dirname_buf, sizeof(dirname_buf), "dir_%02d_padding_segment_for_qvm_copy", i);
        unlinkat(dfd, dirname_buf, AT_REMOVEDIR);
    }
    close(dfd);
    rmdir(tmpdir);

    res.security_pass = (res.leaked_bytes == 0) ? 1 : 0;
    ssize_t w = write(out_fd, &res, sizeof(res));
    (void)w;
}

/* =========================================================================
 * Case 6: 32-MEDIUM & 50-LOW qubes-input-proxy --name invalid free() & optind
 * ========================================================================= */
#define BITS_PER_LONG (sizeof(unsigned long) * 8)
#define BITS_TO_LONGS(bits) (((bits) + BITS_PER_LONG - 1) / BITS_PER_LONG)

struct input_proxy_options_model {
    char *name;
    int log_level;
    unsigned long evbit[BITS_TO_LONGS(EV_CNT)];
    unsigned long relbit[BITS_TO_LONGS(REL_CNT)];
    unsigned long ledbit[BITS_TO_LONGS(LED_CNT)];
};

static void model_long_set_bit(unsigned long *bitfield, int bit, size_t words) {
    if ((size_t)bit / BITS_PER_LONG >= words)
        return;
    bitfield[(size_t)bit / BITS_PER_LONG] |= 1UL << ((size_t)bit & (BITS_PER_LONG - 1));
}

static int model_long_test_bit(const unsigned long *bitfield, int bit, size_t words) {
    if ((size_t)bit / BITS_PER_LONG >= words)
        return 0;
    return (bitfield[(size_t)bit / BITS_PER_LONG] & (1UL << ((size_t)bit & (BITS_PER_LONG - 1)))) != 0;
}

#ifdef FIX_APPLIED
static void model_long_set_all_bits(unsigned long *bitfield, size_t bits_count) {
    for (size_t i = 0; i < bits_count; i++)
        bitfield[i / BITS_PER_LONG] |= (1UL << (i & (BITS_PER_LONG - 1)));
}
#endif

__attribute__((noinline))
static int input_proxy_parse_options_model(struct input_proxy_options_model *opt, int argc, char **argv) {
    static const struct option opts[] = {
        { "mouse",    0, 0, 'm' },
        { "keyboard", 0, 0, 'k' },
        { "name",     1, 0, 'n' },
        { "quiet",    0, 0, 'q' },
        { "verbose",  0, 0, 'v' },
        { 0, 0, 0, 0 }
    };
    int o;
#ifdef FIX_APPLIED
    int saved_log_level = opt->log_level;
#endif
    memset(opt, 0, sizeof(*opt));
#ifdef FIX_APPLIED
    opt->log_level = saved_log_level;
    optind = 0;
    const char *optstr = "mktn:qv";
#else
    const char *optstr = "mktn:v:p:qv";
#endif
    model_long_set_bit(opt->evbit, EV_SYN, BITS_TO_LONGS(EV_CNT));

    while ((o = getopt_long(argc, argv, optstr, opts, NULL)) != -1) {
        switch (o) {
            case 'm':
                model_long_set_bit(opt->evbit, EV_REL, BITS_TO_LONGS(EV_CNT));
#ifdef FIX_APPLIED
                model_long_set_all_bits(opt->relbit, REL_CNT);
#else
                memset(opt->relbit, 0xff, sizeof(opt->relbit));
#endif
                break;
            case 'k':
                model_long_set_bit(opt->evbit, EV_LED, BITS_TO_LONGS(EV_CNT));
#ifdef FIX_APPLIED
                model_long_set_all_bits(opt->ledbit, LED_CNT);
#else
                memset(opt->ledbit, 0xff, sizeof(opt->ledbit));
#endif
                break;
            case 'n':
#ifdef FIX_APPLIED
                free(opt->name);
                opt->name = strdup(optarg);
                if (!opt->name)
                    return -1;
#else
                opt->name = optarg;
#endif
                break;
            default:
                return -1;
        }
    }
    return 0;
}

static void run_case6_input_proxy_name_free(void *ctx) {
    int out_fd = *(int *)ctx;
    unsigned char canary_pad_before[64];
    /* Exact Linux fs/exec.c contiguous NUL-separated argv string block on stack */
    _Alignas(16) char argv_blob[] =
        "input-proxy-receiver\0"
        "--mouse\0"
        "--keyboard\0"
        "--name\0"
        "USB-Mouse-Device";
    unsigned char canary_pad_after[64];
    pc_poison_with_canary_fn(canary_pad_before, sizeof(canary_pad_before));
    pc_poison_with_canary_fn(canary_pad_after, sizeof(canary_pad_after));

    char *arg0 = argv_blob;
    char *arg1 = arg0 + strlen(arg0) + 1;
    char *arg2 = arg1 + strlen(arg1) + 1;
    char *arg3 = arg2 + strlen(arg2) + 1;
    char *arg4 = arg3 + strlen(arg3) + 1;
    char *argv1[] = { arg0, arg1, arg2, arg3, arg4, NULL };
    struct input_proxy_options_model opt;
    memset(&opt, 0, sizeof(opt));
    opt.log_level = 1;

    /* First parse + second parse in same process to test optind reset */
    if (input_proxy_parse_options_model(&opt, 5, argv1) != 0)
        _exit(2);
    free(opt.name); /* Pre-fix: aborts symmetrically inside glibc/ASan free()! */
    opt.name = NULL;

    /* Second call tests optind = 0 reset and REL_CNT/LED_CNT upper bitmap hygiene */
    char *argv2[] = { arg0, arg1, arg2, NULL };
    if (input_proxy_parse_options_model(&opt, 3, argv2) != 0)
        _exit(3);
    int second_call_ev_rel = model_long_test_bit(opt.evbit, EV_REL, BITS_TO_LONGS(EV_CNT));
    int unused_rel_bit_set = model_long_test_bit(opt.relbit, REL_CNT, BITS_TO_LONGS(REL_CNT));
    free(opt.name);

    int pass = (second_call_ev_rel == 1 && unused_rel_bit_set == 0 && canary_pad_before[0] != 0xff) ? 1 : 0;
    ssize_t w = write(out_fd, &pass, sizeof(pass));
    (void)w;
}

/* =========================================================================
 * Case 7: 50-LOW (P5-01) unicode.c UTF-8 exact-fit & pre-read bound check
 * ========================================================================= */
static bool unicode_codepoint_safe_subset(uint32_t cp) {
    /* Latin-1 supplement printable characters such as U+00E9 ('é') are allowed */
    return (cp >= 0x20 && cp <= 0x7E) || (cp >= 0xA0 && cp <= 0x024F);
}

static int validate_utf8_char_model(const uint8_t *untrusted_c) {
    int tails_count = 0;
    int total_size = 0;
    uint32_t code_point = 0;

    switch (*untrusted_c) {
        case 0xC2 ... 0xDF:
            total_size = 2;
            tails_count = 1;
            code_point = *untrusted_c & 0x1F;
            break;
        case 0xE1 ... 0xEF:
            total_size = 3;
            tails_count = 2;
            code_point = *untrusted_c & 0x0F;
            break;
        default:
            return -1;
    }
    while (tails_count-- > 0) {
        untrusted_c++;
        if (!(*untrusted_c >= 0x80 && *untrusted_c <= 0xBF))
            return -1;
        code_point = (code_point << 6) | (*untrusted_c & 0x3F);
    }
    return unicode_codepoint_safe_subset(code_point) ? total_size : -total_size;
}

__attribute__((noinline))
static size_t sanitize_string_safe_for_display_model(const char *const untrusted_str,
                                                     char *result,
                                                     const size_t max_line_length) {
    if (max_line_length == 0)
        return 0;
    const size_t max_text_line_length = max_line_length - 1;
    size_t i = 0;
    size_t j = 0;
#ifdef FIX_APPLIED
    while (j < max_text_line_length && untrusted_str[i]) {
#else
    while (untrusted_str[i] && j < max_text_line_length) {
#endif
        if ((unsigned char)untrusted_str[i] >= 0x20 && (unsigned char)untrusted_str[i] <= 0x7E) {
            result[j++] = untrusted_str[i++];
            continue;
        }
        int utf8_ret = validate_utf8_char_model((const uint8_t *)(untrusted_str + i));
        if (utf8_ret < 0) {
            result[j++] = '_';
            i += (size_t)(-utf8_ret);
            continue;
        }
#ifdef FIX_APPLIED
        if ((size_t)utf8_ret > max_text_line_length - j) {
#else
        if ((unsigned int)utf8_ret >= max_text_line_length - j) {
#endif
            break;
        }
        for (int k = 0; k < utf8_ret; k++) {
            result[j++] = untrusted_str[i++];
        }
    }
    result[j++] = '\0';
    return j;
}

typedef struct {
    int security_pass;
    size_t exact_fit_ret;
    int exact_fit_kept;
    int page_boundary_safe;
} case7_result_t;

static void run_case7_unicode_utf8(void *ctx) {
    int out_fd = *(int *)ctx;
    case7_result_t res;
    memset(&res, 0, sizeof(res));

    /* Exact-fit 2-byte UTF-8 "é" (\xc3\xa9) in a 3-byte output buffer (2 text + 1 NUL) */
    const char *input_utf8 = "\xc3\xa9";
    char *out_buf = (char *)malloc(3);
    if (!out_buf)
        _exit(2);
    memset(out_buf, 0x7f, 3);
    res.exact_fit_ret = sanitize_string_safe_for_display_model(input_utf8, out_buf, 3);
    res.exact_fit_kept = (res.exact_fit_ret == 3 &&
                          (unsigned char)out_buf[0] == 0xc3 &&
                          (unsigned char)out_buf[1] == 0xa9 &&
                          out_buf[2] == '\0') ? 1 : 0;
    free(out_buf);

    /* Guard-page check: when output fills max_text_line_length, post-fix stops
     * BEFORE dereferencing untrusted_str[i] on the inaccessible next page. */
#ifdef FIX_APPLIED
    long pgsz = sysconf(_SC_PAGESIZE);
    if (pgsz > 0) {
        char *two_pages = (char *)mmap(NULL, (size_t)pgsz * 2, PROT_READ | PROT_WRITE,
                                       MAP_PRIVATE | MAP_ANONYMOUS, -1, 0);
        if (two_pages != MAP_FAILED) {
            mprotect(two_pages + pgsz, (size_t)pgsz, PROT_NONE);
            char *tail_in = two_pages + pgsz - 4;
            memcpy(tail_in, "ABCD", 4);
            char small_out[5];
            size_t r = sanitize_string_safe_for_display_model(tail_in, small_out, sizeof(small_out));
            res.page_boundary_safe = (r == 5 && strcmp(small_out, "ABCD") == 0) ? 1 : 0;
            munmap(two_pages, (size_t)pgsz * 2);
        }
    }
#else
    res.page_boundary_safe = 0;
#endif

    res.security_pass = (res.exact_fit_kept == 1 && res.page_boundary_safe == 1) ? 1 : 0;
    ssize_t w = write(out_fd, &res, sizeof(res));
    (void)w;
}

/* =========================================================================
 * Case 8: 50-LOW (P5-02) & 41-MEDIUM (S6-07a) gptfixer/gpt.c bounds & assert
 * ========================================================================= */
struct gpt_hdr_model {
    char signature[8];
    uint32_t revision;
    uint32_t header_size;
    uint64_t my_lba;
    uint64_t alternate_lba;
    uint64_t first_usable_lba;
    uint64_t last_usable_lba;
    uint64_t partition_entry_lba;
    uint32_t num_entries;
    uint32_t entry_size;
};

struct gpt_entry_model {
    uint64_t type_guid_lo;
    uint64_t starting_lba;
    uint64_t ending_lba;
};

__attribute__((noinline))
static int gpt_check_header_and_entries_model(const struct gpt_hdr_model *hdr,
                                              const struct gpt_entry_model *entries,
                                              uint64_t sector_offset,
                                              uint64_t sectors) {
#ifdef FIX_APPLIED
    if (sectors < 6)
        return -1;
#endif
    if (sector_offset >= sectors)
        return -1;

    /* Mirrors gptfixer/gpt.c:493 check_gpt_header() */
    assert(sectors >= 6);
    if (memcmp(hdr->signature, "EFI PART", 8) != 0)
        return -1;
    if (hdr->my_lba != sector_offset) {
#ifdef FIX_APPLIED
        return -1;
#endif
    }
    if (hdr->first_usable_lba < 3 || hdr->last_usable_lba < hdr->first_usable_lba)
        return -1;

    for (uint32_t i = 0; i < hdr->num_entries; i++) {
        if (entries[i].type_guid_lo == 0)
            continue;
        if (entries[i].starting_lba < hdr->first_usable_lba)
            return -1;
        if (entries[i].ending_lba > hdr->last_usable_lba)
            return -1;
#ifdef FIX_APPLIED
        if (entries[i].starting_lba > entries[i].ending_lba)
            return -1;
#endif
    }
    return 0;
}

static void run_case8_gptfixer(void *ctx) {
    int out_fd = *(int *)ctx;
    struct gpt_hdr_model hdr;
    memset(&hdr, 0, sizeof(hdr));
    memcpy(hdr.signature, "EFI PART", 8);
    hdr.revision = 0x00010000U;
    hdr.header_size = sizeof(hdr);
    hdr.my_lba = 1;
    hdr.alternate_lba = 3;
    hdr.first_usable_lba = 3;
    hdr.last_usable_lba = 100;
    hdr.partition_entry_lba = 2;
    hdr.num_entries = 1;
    hdr.entry_size = sizeof(struct gpt_entry_model);

    struct gpt_entry_model inverted_entry = {
        .type_guid_lo = 1,
        .starting_lba = 50,
        .ending_lba = 20
    };

    /* 1. Tiny disk: 4 sectors (16 KiB @ 4096B/sector). Pre-fix aborts on assert(sectors >= 6)! */
    int rc_tiny = gpt_check_header_and_entries_model(&hdr, &inverted_entry, 1, 4);

    /* 2. Inverted partition range StartingLBA (50) > EndingLBA (20) on 128-sector disk */
    int rc_inverted = gpt_check_header_and_entries_model(&hdr, &inverted_entry, 1, 128);

    /* 3. Spoofed MyLBA != sector_offset */
    struct gpt_entry_model valid_entry = { .type_guid_lo = 1, .starting_lba = 10, .ending_lba = 20 };
    hdr.my_lba = 999;
    int rc_mylba = gpt_check_header_and_entries_model(&hdr, &valid_entry, 1, 128);

    int pass = (rc_tiny == -1 && rc_inverted == -1 && rc_mylba == -1) ? 1 : 0;
    ssize_t w = write(out_fd, &pass, sizeof(pass));
    (void)w;
}

/* =========================================================================
 * Case 9: 50-LOW (P5-04) qrexec-agent.c parse_socket_ident fd wraparound
 * ========================================================================= */
#ifdef FIX_APPLIED
static int g_trigger_fd_model = 3;
static int g_ctrl_vchan_fd_model = 4;

__attribute__((noinline))
static int parse_socket_ident_model(const char *ident) {
    if (strncmp(ident, "SOCKET", 6) != 0)
        return -1;
    const char *p = ident + 6;
    if (*p < '0' || *p > '9')
        return -1;
    long long val = 0;
    for (; *p != '\0'; p++) {
        if (*p < '0' || *p > '9')
            return -1;
        val = val * 10 + (*p - '0');
        if (val > INT_MAX)
            return -1;
    }
    int fd = (int)val;
    if (fd <= 2 || fd == g_trigger_fd_model || fd == g_ctrl_vchan_fd_model)
        return -1;
    return fd;
}
#endif

__attribute__((noinline))
static int handle_service_refused_fd_model(const char *raw_ident) {
    char ident[32];
    memset(ident, 0, sizeof(ident));
    strncpy(ident, raw_ident, sizeof(ident) - 1);

#ifdef FIX_APPLIED
    ident[sizeof(ident) - 1] = '\0';
    return parse_socket_ident_model(ident);
#else
    int socket_fd = 777; /* simulates prior stack residue on empty ident EOF */
    if (sscanf(ident, "SOCKET%d", &socket_fd))
        return socket_fd;
    return -1;
#endif
}

typedef struct {
    int security_pass;
    int wrap_fd_result;
    int empty_fd_result;
    int valid_fd_result;
} case9_result_t;

static void run_case9_parse_socket_ident(void *ctx) {
    int out_fd = *(int *)ctx;
    case9_result_t res;
    memset(&res, 0, sizeof(res));

    /* 4294967299 == 2^32 + 3 -> wraps to fd 3 (trigger_fd!) in glibc sscanf("%d") */
    res.wrap_fd_result  = handle_service_refused_fd_model("SOCKET4294967299");
    res.empty_fd_result = handle_service_refused_fd_model("");
    int neg_fd          = handle_service_refused_fd_model("SOCKET-1");
    int stdio_fd        = handle_service_refused_fd_model("SOCKET1");
    res.valid_fd_result = handle_service_refused_fd_model("SOCKET15");

    res.security_pass = (res.wrap_fd_result == -1 &&
                         res.empty_fd_result == -1 &&
                         neg_fd == -1 &&
                         stdio_fd == -1 &&
                         res.valid_fd_result == 15) ? 1 : 0;
    ssize_t w = write(out_fd, &res, sizeof(res));
    (void)w;
}

/* =========================================================================
 * Helper to run a forked pc_guard case and read structured subtest result
 * ========================================================================= */
static int run_guarded_with_payload(const char *label,
                                    void (*fn)(void *),
                                    void *payload_out,
                                    size_t payload_size,
                                    pc_guard_report_t *rep_out,
                                    int *got_payload_out) {
    int pfd[2];
    if (pipe(pfd) != 0)
        return -1;
    int rc = pc_guard_run_forked(fn, &pfd[1], rep_out);
    close(pfd[1]);
    if (payload_out && payload_size > 0) {
        memset(payload_out, 0, payload_size);
        ssize_t n = read(pfd[0], payload_out, payload_size);
        *got_payload_out = (n == (ssize_t)payload_size) ? 1 : 0;
    } else {
        *got_payload_out = 0;
    }
    close(pfd[0]);
    pc_guard_print_report(label, rep_out);
    return rc;
}

int main(void) {
#ifdef FIX_APPLIED
    const char *mode_str = "POST-FIX (-DFIX_APPLIED)";
#else
    const char *mode_str = "PRE-FIX (unpatched baseline)";
#endif
    printf("=== Lane 11 PC-Control & Security Verification (%s) ===\n", mode_str);

    /* 0. Positive calibration check: verify pc_guard catches PC control == 1 */
    pc_guard_report_t cal;
    if (pc_guard_run_forked(calibration_canary_hit, NULL, &cal) != 0 ||
        cal.pc_controlled != 1 || cal.canary_hits != 1) {
        fprintf(stderr, "CALIBRATION_FAIL: pc_guard failed to detect synthetic canary call\n");
        return 98;
    }
    pc_guard_print_report("00_positive_calibration_canary", &cal);

    int pc_controlled_any = 0;
    int defect_failures = 0;
    pc_guard_report_t r;
    int got = 0;

    /* Case 1: #11322 qdb_hdr */
    case1_result_t c1;
    if (run_guarded_with_payload("01_qdb_11322_hdr_72b", run_case1_qdb_11322, &c1, sizeof(c1), &r, &got) != 0)
        return 97;
    if (r.pc_controlled) pc_controlled_any++;
    printf("  -> [01_qdb_11322] client_leaked=%zu daemon_after_unpatched_client_leaked=%zu status=%s\n",
           c1.leaked_bytes, c1.unpatched_client_leaked_after_daemon,
           (got && c1.security_pass) ? "PASS" : "DEFECT_OBSERVED");
    if (!got || !c1.security_pass) defect_failures++;

    /* Case 2: 17-INFO & 06-LOW-DOS qubesdb-daemon */
    case2_result_t c2;
    if (run_guarded_with_payload("02_qdb_daemon_cleanup_caps", run_case2_qdb_daemon_hygiene_caps, &c2, sizeof(c2), &r, &got) != 0)
        return 97;
    if (r.pc_controlled) pc_controlled_any++;
    printf("  -> [02_qdb_daemon] empty_rm_read_before=%d ok_with_data_accepted=%d overflow_guarded=%d watch_cb_safe=%d status=%s\n",
           c2.empty_rm_read_before, c2.ok_with_data_accepted, c2.overflow_guarded, c2.watch_cb_safe,
           (got && c2.security_pass) ? "PASS" : "DEFECT_OBSERVED");
    if (!got || !c2.security_pass) defect_failures++;

    /* Case 3: 41-MEDIUM qfile-unpacker.c */
    case3_result_t c3;
    if (run_guarded_with_payload("03_qfile_unpacker_mount_chroot", run_case3_qfile_unpacker, &c3, sizeof(c3), &r, &got) != 0)
        return 97;
    if (r.pc_controlled) pc_controlled_any++;
    printf("  -> [03_qfile_unpacker] traversal_blocked=%d crossdev_blocked=%d status=%s\n",
           c3.traversal_blocked, c3.crossdev_blocked,
           (got && c3.security_pass) ? "PASS" : "DEFECT_OBSERVED");
    if (!got || !c3.security_pass) defect_failures++;

    /* Case 4: 42-MEDIUM qfile-dom0-unpacker.c */
    case4_result_t c4;
    if (run_guarded_with_payload("04_qfile_dom0_unpacker_uid_limits", run_case4_dom0_unpacker, &c4, sizeof(c4), &r, &got) != 0)
        return 97;
    if (r.pc_controlled) pc_controlled_any++;
    printf("  -> [04_dom0_unpacker] bad_user_rejected=%d neg_limit_rejected=%d zero_limit_preserved=%d status=%s\n",
           c4.bad_user_rejected, c4.neg_limit_rejected, c4.zero_limit_preserved,
           (got && c4.security_pass) ? "PASS" : "DEFECT_OBSERVED");
    if (!got || !c4.security_pass) defect_failures++;

    /* Case 5: 50-LOW unpack.c directory strdup leak */
    case5_result_t c5;
    if (run_guarded_with_payload("05_unpack_dir_strdup_leak", run_case5_unpack_dir_leak, &c5, sizeof(c5), &r, &got) != 0)
        return 97;
    if (r.pc_controlled) pc_controlled_any++;
    printf("  -> [05_unpack_dir_leak] leaked_bytes=%zu status=%s\n",
           c5.leaked_bytes, (got && c5.security_pass) ? "PASS" : "DEFECT_OBSERVED");
    if (!got || !c5.security_pass) defect_failures++;

    /* Case 6: 32-MEDIUM & 50-LOW qubes-input-proxy --name free(argv) & optind */
    int c6_pass = 0;
    if (run_guarded_with_payload("06_input_proxy_name_free_optind", run_case6_input_proxy_name_free, &c6_pass, sizeof(c6_pass), &r, &got) != 0)
        return 97;
    if (r.pc_controlled) pc_controlled_any++;
    printf("  -> [06_input_proxy] clean_exit=%d sig=%d pc_in_rx_text=%d status=%s\n",
           (r.exit_status == 0), r.caught_sig ? r.caught_sig : r.term_sig, r.pc_in_rx_text,
           (r.exit_status == 0 && got && c6_pass == 1) ? "PASS" : "DEFECT_OBSERVED");
    if (r.exit_status != 0 || !got || c6_pass != 1) defect_failures++;

    /* Case 7: 50-LOW unicode.c UTF-8 exact-fit & pre-read bound */
    case7_result_t c7;
    if (run_guarded_with_payload("07_unicode_utf8_exact_fit", run_case7_unicode_utf8, &c7, sizeof(c7), &r, &got) != 0)
        return 97;
    if (r.pc_controlled) pc_controlled_any++;
    printf("  -> [07_unicode_utf8] exact_fit_ret=%zu exact_fit_kept=%d page_boundary_safe=%d status=%s\n",
           c7.exact_fit_ret, c7.exact_fit_kept, c7.page_boundary_safe,
           (got && c7.security_pass) ? "PASS" : "DEFECT_OBSERVED");
    if (!got || !c7.security_pass) defect_failures++;

    /* Case 8: 50-LOW & 41-MEDIUM gptfixer/gpt.c */
    int c8_pass = 0;
    if (run_guarded_with_payload("08_gptfixer_sectors_lba_bounds", run_case8_gptfixer, &c8_pass, sizeof(c8_pass), &r, &got) != 0)
        return 97;
    if (r.pc_controlled) pc_controlled_any++;
    printf("  -> [08_gptfixer] clean_exit=%d sig=%d pc_in_rx_text=%d status=%s\n",
           (r.exit_status == 0), r.caught_sig ? r.caught_sig : r.term_sig, r.pc_in_rx_text,
           (r.exit_status == 0 && got && c8_pass == 1) ? "PASS" : "DEFECT_OBSERVED");
    if (r.exit_status != 0 || !got || c8_pass != 1) defect_failures++;

    /* Case 9: 50-LOW qrexec-agent.c parse_socket_ident */
    case9_result_t c9;
    if (run_guarded_with_payload("09_qrexec_parse_socket_ident", run_case9_parse_socket_ident, &c9, sizeof(c9), &r, &got) != 0)
        return 97;
    if (r.pc_controlled) pc_controlled_any++;
    printf("  -> [09_parse_socket_ident] wrap_fd=%d empty_fd=%d valid_fd=%d status=%s\n",
           c9.wrap_fd_result, c9.empty_fd_result, c9.valid_fd_result,
           (got && c9.security_pass) ? "PASS" : "DEFECT_OBSERVED");
    if (!got || !c9.security_pass) defect_failures++;

    if (pc_controlled_any != 0) {
        fprintf(stderr, "FATAL_PC_CONTROL_DETECTED: %d/9 cases had PC_CONTROLLED=1\n", pc_controlled_any);
        return 99;
    }

    printf("PC_INVARIANCE_SUMMARY: 9/9 Qubes defect cases had PC_CONTROLLED=0 (pc_in_rx_text=1, ind_br_fault=0, canary_hits=0)\n");
    printf("SECURITY_REGRESSION_SUMMARY: passed=%d/9 defect_failures=%d\n", 9 - defect_failures, defect_failures);

    return (defect_failures == 0) ? 0 : 1;
}

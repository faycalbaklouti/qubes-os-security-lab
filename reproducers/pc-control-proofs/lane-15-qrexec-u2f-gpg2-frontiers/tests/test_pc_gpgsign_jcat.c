/*
 * Lane 15 Cross-Boundary Program Counter (PC / RIP) Control Proof Harness
 *
 * Scope (C boundary components across Lane 15 advisories):
 *   1. 14-LOW: qubes-app-linux-gpg-sign (qubes-gpg-signer.c pre-fix vs post-fix)
 *   2. 32-MEDIUM: Debian fwupd jcat (live libjcat.so.1 GError/NULL handling +
 *      jcat 0.2.5 dual-PKCS#7 .p7b duplicate export rename pre-fix vs post-fix)
 *   3. 32-MEDIUM: qubes-app-linux-input-proxy (input-proxy-receiver.c --name
 *      non-heap free() pre-fix SIGABRT vs post-fix strdup() + optind=0)
 *   4. 50-LOW: qubes-core-qrexec (qrexec-agent.c handle_service_refused /
 *      parse_socket_ident on SOCKET4294967299, empty SOCKET, negative/low fds)
 *   5. 42-MEDIUM: qubes-core-admin-linux (qfile-dom0-unpacker.c atoi->uid 0) &
 *      qubes-tpm-extra (tpm_pcr_extend.c PCR index + 40-hex validation)
 *
 * Non-weaponized QA harness: uses common/pc_guard.h fork + sigaltstack +
 * x86_64 opcode inspection to prove PC_CONTROLLED == 0 across all pre-fix and
 * post-fix paths, and exit == 0 on all post-fix security checks.
 */

#define _GNU_SOURCE
#include "../../common/pc_guard.h"

#include <ctype.h>
#include <getopt.h>
#include <glib.h>
#include <glib-object.h>
#include <limits.h>
#include <stdbool.h>
#include <sys/stat.h>

/*
 * Direct ABI declarations for installed /usr/lib/x86_64-linux-gnu/libjcat.so.1
 * (linked via standard ELF PLT/GOT relocations: 0 dynamic indirect calls).
 */
typedef struct _JcatFile JcatFile;
typedef struct _JcatItem JcatItem;
typedef struct _JcatBlob JcatBlob;

extern JcatFile *jcat_file_new(void);
extern gboolean jcat_file_import_json(JcatFile *self,
                                      const gchar *json,
                                      guint32 flags,
                                      GError **error);
extern JcatItem *jcat_file_get_item_by_id(JcatFile *self,
                                          const gchar *id,
                                          GError **error);
extern GPtrArray *jcat_item_get_blobs_by_kind(JcatItem *self, guint32 kind);
extern GBytes *jcat_blob_get_data(JcatBlob *self);

#define JCAT_IMPORT_FLAG_NONE 0U
#define JCAT_BLOB_KIND_SHA256 1U
#define JCAT_BLOB_KIND_PKCS7  3U

/* =========================================================================
 * 1. qubes-app-linux-gpg-sign (qubes-gpg-signer.c) pre-fix & post-fix logic
 * ========================================================================= */
enum {
    GPGSIGN_ARGUMENT_LENGTH = 40,
    GPGSIGN_BAD_ARG_EXIT_STATUS = 16,
};

typedef struct {
    const char *argv0;
    const char *untrusted_arg;
    char recorded_uid[64];
    int exec_called;
} gpgsign_ctx_t;

static int gpgsign_validate_argv0(const char *progname, bool *cleartext, const char **flag) {
    if (!strcmp(progname, "qubes.GpgArmorSign")) {
        *cleartext = false;
        *flag = "--armor";
        return 0;
    }
    if (!strcmp(progname, "qubes.GpgClearSign")) {
        *cleartext = true;
        *flag = "--clearsign";
        return 0;
    }
    if (!strcmp(progname, "qubes.GpgBinarySign")) {
        *cleartext = false;
        *flag = "--no-armor";
        return 0;
    }
    return GPGSIGN_BAD_ARG_EXIT_STATUS;
}

__attribute__((noinline))
int gpgsign_run_pre(gpgsign_ctx_t *ctx) {
    unsigned char stack_canary_frame[64];
    pc_poison_with_canary_fn(stack_canary_frame, sizeof(stack_canary_frame));

    const char *slash = strrchr(ctx->argv0, '/');
    const char *progname = slash ? slash + 1 : ctx->argv0;
    bool cleartext = false;
    const char *flag = NULL;
    char untrusted_uid[GPGSIGN_ARGUMENT_LENGTH + 2] = {0};

    ctx->exec_called = 0;
    memset(ctx->recorded_uid, 0, sizeof(ctx->recorded_uid));

    if (gpgsign_validate_argv0(progname, &cleartext, &flag) != 0)
        return GPGSIGN_BAD_ARG_EXIT_STATUS;

    size_t const arg_len = strlen(ctx->untrusted_arg);
    if (arg_len != GPGSIGN_ARGUMENT_LENGTH)
        return GPGSIGN_BAD_ARG_EXIT_STATUS;

    memcpy(untrusted_uid, ctx->untrusted_arg, arg_len);
    memcpy(untrusted_uid + arg_len, "!", 2);

    for (size_t i = 0; i < arg_len; ++i) {
        switch (untrusted_uid[i]) {
        case '0' ... '9':
        case 'A' ... 'F':
            break;
        case 'a' ... 'f':
            untrusted_uid[i] -= 0x20;
            break;
        default:
            return GPGSIGN_BAD_ARG_EXIT_STATUS;
        }
    }

    ctx->exec_called = 1;
    memcpy(ctx->recorded_uid, untrusted_uid, arg_len + 2);
    (void)stack_canary_frame;
    return 0;
}

__attribute__((noinline))
int gpgsign_run_post(gpgsign_ctx_t *ctx) {
    unsigned char stack_canary_frame[64];
    pc_poison_with_canary_fn(stack_canary_frame, sizeof(stack_canary_frame));

    const char *slash = strrchr(ctx->argv0, '/');
    const char *progname = slash ? slash + 1 : ctx->argv0;
    bool cleartext = false;
    const char *flag = NULL;
    char untrusted_uid[GPGSIGN_ARGUMENT_LENGTH + 2] = {0};

    ctx->exec_called = 0;
    memset(ctx->recorded_uid, 0, sizeof(ctx->recorded_uid));

    if (gpgsign_validate_argv0(progname, &cleartext, &flag) != 0)
        return GPGSIGN_BAD_ARG_EXIT_STATUS;

    size_t const arg_len = strlen(ctx->untrusted_arg);
    if (arg_len != GPGSIGN_ARGUMENT_LENGTH)
        return GPGSIGN_BAD_ARG_EXIT_STATUS;

    memcpy(untrusted_uid, ctx->untrusted_arg, arg_len);
    memcpy(untrusted_uid + arg_len, "!", 2);

    /* Post-fix: accept only canonical uppercase 0-9, A-F */
    for (size_t i = 0; i < arg_len; ++i) {
        switch (untrusted_uid[i]) {
        case '0' ... '9':
        case 'A' ... 'F':
            break;
        default:
            return GPGSIGN_BAD_ARG_EXIT_STATUS;
        }
    }

    ctx->exec_called = 1;
    memcpy(ctx->recorded_uid, untrusted_uid, arg_len + 2);
    (void)stack_canary_frame;
    return 0;
}

static void fn_gpgsign_pre_suite(void *arg) {
    (void)arg;
    gpgsign_ctx_t ctx;

    /* Pre-fix bug: lowercase fingerprint is folded to uppercase instead of rejected */
    ctx.argv0 = "/etc/qubes-rpc/qubes.GpgBinarySign";
    ctx.untrusted_arg = "0123456789abcdef0123456789abcdef01234567";
    if (gpgsign_run_pre(&ctx) != 0 || !ctx.exec_called ||
        strcmp(ctx.recorded_uid, "0123456789ABCDEF0123456789ABCDEF01234567!") != 0) {
        _exit(2);
    }

    /* Adversarial boundary payloads still rejected safely pre-fix with 0 PC corruption */
    const char *bad_inputs[] = {
        "$(id)0123456789ABCDEF0123456789ABCDEF012",
        "-write123456789ABCDEF0123456789ABCDEF012",
        "0123456789ABCDEF0123456789ABCDEF01234567_OVERLONG_5A5A5A5A5A5A5A5A5A5A5A5A",
        "",
        "--local-user=0123456789ABCDEF0123456789A",
    };
    for (size_t i = 0; i < sizeof(bad_inputs) / sizeof(bad_inputs[0]); i++) {
        ctx.untrusted_arg = bad_inputs[i];
        if (gpgsign_run_pre(&ctx) != GPGSIGN_BAD_ARG_EXIT_STATUS || ctx.exec_called != 0) {
            _exit(3);
        }
    }
}

static void fn_gpgsign_post_suite(void *arg) {
    (void)arg;
    gpgsign_ctx_t ctx;

    /* Canonical uppercase accepted */
    ctx.argv0 = "/etc/qubes-rpc/qubes.GpgBinarySign";
    ctx.untrusted_arg = "0123456789ABCDEF0123456789ABCDEF01234567";
    if (gpgsign_run_post(&ctx) != 0 || ctx.exec_called != 1 ||
        strcmp(ctx.recorded_uid, "0123456789ABCDEF0123456789ABCDEF01234567!") != 0) {
        _exit(2);
    }

    /* Post-fix: lowercase, mixed-case, and adversarial payloads all rejected (status 16) */
    const char *rejected_inputs[] = {
        "0123456789abcdef0123456789abcdef01234567",
        "0123456789ABCDEf0123456789ABCDEF01234567",
        "$(id)0123456789ABCDEF0123456789ABCDEF012",
        "-write123456789ABCDEF0123456789ABCDEF012",
        "0123456789ABCDEF0123456789ABCDEF01234567_OVERLONG_5A5A5A5A5A5A5A5A5A5A5A5A",
        "",
    };
    for (size_t i = 0; i < sizeof(rejected_inputs) / sizeof(rejected_inputs[0]); i++) {
        ctx.untrusted_arg = rejected_inputs[i];
        if (gpgsign_run_post(&ctx) != GPGSIGN_BAD_ARG_EXIT_STATUS || ctx.exec_called != 0) {
            _exit(3);
        }
    }

    /* Wrong argv0 rejected */
    ctx.argv0 = "/usr/bin/$(id)";
    ctx.untrusted_arg = "0123456789ABCDEF0123456789ABCDEF01234567";
    if (gpgsign_run_post(&ctx) != GPGSIGN_BAD_ARG_EXIT_STATUS || ctx.exec_called != 0) {
        _exit(4);
    }
}

/* =========================================================================
 * 2. Debian fwupd jcat (32-MEDIUM): live libjcat GError/NULL + 0.2.5 export
 * ========================================================================= */
static const char *DUAL_PKCS7_JCAT_JSON =
    "{"
    "  \"JcatVersionMajor\": 0,"
    "  \"JcatVersionMinor\": 1,"
    "  \"Items\": ["
    "    {"
    "      \"Id\": \"firmware.xml.zst\","
    "      \"Blobs\": ["
    "        {"
    "          \"Kind\": 1,"
    "          \"Flags\": 1,"
    "          \"Timestamp\": 1764720000,"
    "          \"Data\": \"e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855\""
    "        },"
    "        {"
    "          \"Kind\": 3,"
    "          \"Flags\": 1,"
    "          \"AppstreamId\": \"org.freedesktop.fwupd.lvfs-2025pq\","
    "          \"Timestamp\": 1764720000,"
    "          \"Data\": \"-----BEGIN PKCS7-----\\nUFEtU0lH\\n-----END PKCS7-----\\n\""
    "        },"
    "        {"
    "          \"Kind\": 3,"
    "          \"Flags\": 1,"
    "          \"AppstreamId\": \"org.freedesktop.fwupd.lvfs\","
    "          \"Timestamp\": 1764720000,"
    "          \"Data\": \"-----BEGIN PKCS7-----\\nUlNBLVNJRw==\\n-----END PKCS7-----\\n\""
    "        }"
    "      ]"
    "    }"
    "  ]"
    "}";

__attribute__((noinline))
int jcat_check_gerror_and_null_guards(void) {
    const char *malformed_jsons[] = {
        "{bad_json_$(id)",
        "{\"JcatVersionMajor\": 0, \"Items\": 12345}",
        "",
        "{\"JcatVersionMajor\": 0, \"Items\": [{\"Id\": null}]}",
    };

    for (size_t i = 0; i < sizeof(malformed_jsons) / sizeof(malformed_jsons[0]); i++) {
        JcatFile *jf = jcat_file_new();
        GError *err = NULL;
        if (!jf)
            return 10;
        gboolean ok = jcat_file_import_json(jf, malformed_jsons[i], JCAT_IMPORT_FLAG_NONE, &err);
        if (ok) {
            /* Even if empty/minimal object parsed, missing item lookup MUST set GError and return NULL */
            JcatItem *it = jcat_file_get_item_by_id(jf, "firmware.xml.zst", &err);
            if (it != NULL || err == NULL) {
                if (it)
                    g_object_unref(it);
                g_clear_error(&err);
                g_object_unref(jf);
                return 11;
            }
        } else {
            if (err == NULL) {
                g_object_unref(jf);
                return 12;
            }
        }
        g_clear_error(&err);
        g_object_unref(jf);
    }

    /* Valid dual-PKCS#7 catalog: verify missing ID traversal query returns NULL + GError cleanly */
    JcatFile *jf = jcat_file_new();
    GError *err = NULL;
    if (!jcat_file_import_json(jf, DUAL_PKCS7_JCAT_JSON, JCAT_IMPORT_FLAG_NONE, &err)) {
        g_clear_error(&err);
        g_object_unref(jf);
        return 13;
    }
    JcatItem *bad_item = jcat_file_get_item_by_id(jf, "../../etc/passwd", &err);
    if (bad_item != NULL || err == NULL) {
        g_clear_error(&err);
        g_object_unref(jf);
        return 14;
    }
    g_clear_error(&err);

    JcatItem *good_item = jcat_file_get_item_by_id(jf, "firmware.xml.zst", &err);
    if (good_item == NULL || err != NULL) {
        g_clear_error(&err);
        g_object_unref(jf);
        return 15;
    }
    GPtrArray *pkcs7_blobs = jcat_item_get_blobs_by_kind(good_item, JCAT_BLOB_KIND_PKCS7);
    if (pkcs7_blobs == NULL || pkcs7_blobs->len < 1) {
        if (pkcs7_blobs)
            g_ptr_array_unref(pkcs7_blobs);
        g_object_unref(good_item);
        g_object_unref(jf);
        return 16;
    }
    for (guint idx = 0; idx < pkcs7_blobs->len; idx++) {
        JcatBlob *blob = (JcatBlob *)g_ptr_array_index(pkcs7_blobs, idx);
        GBytes *bdata = blob ? jcat_blob_get_data(blob) : NULL;
        if (!bdata || g_bytes_get_size(bdata) == 0) {
            g_ptr_array_unref(pkcs7_blobs);
            g_object_unref(good_item);
            g_object_unref(jf);
            return 17;
        }
    }
    g_ptr_array_unref(pkcs7_blobs);
    g_object_unref(good_item);
    g_object_unref(jf);
    return 0;
}

/*
 * Models Debian 14 (forky, jcat 0.2.5) exporting two Kind==3 PKCS#7 blobs to
 * the same path ("Wrote <dir>/firmware.xml.zst.p7b" printed twice) and
 * fwupd_download_updates.py renaming each "Wrote <path>" line to
 * "<metadata_file><ext>".
 */
__attribute__((noinline))
int jcat_025_export_rename_loop(int deduplicate_paths) {
    char tmp_template[] = "/tmp/pc_lane15_jcat_XXXXXX";
    char *dir = mkdtemp(tmp_template);
    if (!dir)
        return 20;

    char src_p7b[256];
    char dst_p7b[256];
    snprintf(src_p7b, sizeof(src_p7b), "%s/firmware.xml.zst.p7b", dir);
    snprintf(dst_p7b, sizeof(dst_p7b), "%s/custom_metadata.xml.zst.p7b", dir);

    FILE *fp = fopen(src_p7b, "wb");
    if (!fp) {
        rmdir(dir);
        return 21;
    }
    fputs("-----BEGIN PKCS7-----\nUlNBLVNJRw==\n-----END PKCS7-----", fp);
    fclose(fp);

    const char *wrote_paths[2] = {src_p7b, src_p7b};
    const char *seen_path = NULL;
    int rc = 0;

    for (size_t i = 0; i < 2; i++) {
        if (deduplicate_paths && seen_path && strcmp(seen_path, wrote_paths[i]) == 0) {
            continue;
        }
        seen_path = wrote_paths[i];
        if (rename(wrote_paths[i], dst_p7b) != 0) {
            /* Pre-fix (deduplicate_paths == 0): fails with ENOENT on i == 1 */
            rc = (errno == ENOENT) ? 1 : 22;
            break;
        }
    }

    unlink(src_p7b);
    unlink(dst_p7b);
    rmdir(dir);
    return rc;
}

static void fn_jcat_pre(void *arg) {
    (void)arg;
    if (jcat_check_gerror_and_null_guards() != 0)
        _exit(10);
    int rc = jcat_025_export_rename_loop(0);
    _exit(rc);
}

static void fn_jcat_post(void *arg) {
    (void)arg;
    if (jcat_check_gerror_and_null_guards() != 0)
        _exit(10);
    int rc = jcat_025_export_rename_loop(1);
    if (rc != 0)
        _exit(rc);
}

/* =========================================================================
 * 3. qubes-app-linux-input-proxy (32-MEDIUM, input-proxy-receiver.c)
 *    --name non-heap free() pre-fix vs strdup() + optind=0 post-fix
 * ========================================================================= */
struct input_proxy_opts {
    char *name;
    int mouse;
    int log_level;
};

__attribute__((noinline))
int input_proxy_parse_pre(struct input_proxy_opts *opt, int argc, char **argv) {
    static const struct option opts[] = {
        {"mouse", no_argument, 0, 'm'},
        {"name", required_argument, 0, 'n'},
        {0, 0, 0, 0}
    };
    int o;
    memset(opt, 0, sizeof(*opt));
    while ((o = getopt_long(argc, argv, "mn:", opts, NULL)) != -1) {
        switch (o) {
        case 'm':
            opt->mouse = 1;
            break;
        case 'n':
            opt->name = optarg;
            break;
        default:
            return -1;
        }
    }
    return 0;
}

__attribute__((noinline))
int input_proxy_parse_post(struct input_proxy_opts *opt, int argc, char **argv) {
    static const struct option opts[] = {
        {"mouse", no_argument, 0, 'm'},
        {"name", required_argument, 0, 'n'},
        {0, 0, 0, 0}
    };
    int o;
    int saved_log = opt->log_level;
    memset(opt, 0, sizeof(*opt));
    opt->log_level = saved_log;
#ifdef __GLIBC__
    optind = 0;
#else
    optind = 1;
#endif
    opterr = 0;
    while ((o = getopt_long(argc, argv, "mn:", opts, NULL)) != -1) {
        switch (o) {
        case 'm':
            opt->mouse = 1;
            break;
        case 'n':
            free(opt->name);
            opt->name = strdup(optarg);
            if (!opt->name)
                return -1;
            break;
        default:
            free(opt->name);
            opt->name = NULL;
            return -1;
        }
    }
    return 0;
}

#ifndef SANITIZER_BUILD
static void fn_input_proxy_pre_bad_free(void *arg) {
    (void)arg;
    char arg0[] = "input-proxy-receiver";
    char arg1[] = "--name";
    char arg2[] = "USB_Keyboard_$(id)";
    char *argv[] = {arg0, arg1, arg2, NULL};
    struct input_proxy_opts opt;
    memset(&opt, 0, sizeof(opt));
    optind = 0;
    if (input_proxy_parse_pre(&opt, 3, argv) == 0 && opt.name) {
        free(opt.name);
    }
}
#endif

static void fn_input_proxy_post_clean(void *arg) {
    (void)arg;
    char c1_0[] = "input-proxy-receiver";
    char c1_1[] = "-xZ";
    char *argv1[] = {c1_0, c1_1, NULL};
    struct input_proxy_opts opt;
    memset(&opt, 0, sizeof(opt));
    opt.log_level = 1;
    if (input_proxy_parse_post(&opt, 2, argv1) != -1 || opt.name != NULL) {
        _exit(30);
    }

    char c2_0[] = "input-proxy-receiver";
    char c2_1[] = "--mouse";
    char c2_2[] = "--name";
    char c2_3[] = "USB_Keyboard_$(id)";
    char *argv2[] = {c2_0, c2_1, c2_2, c2_3, NULL};
    if (input_proxy_parse_post(&opt, 4, argv2) != 0 || opt.mouse != 1 ||
        opt.log_level != 1 || !opt.name || strcmp(opt.name, "USB_Keyboard_$(id)") != 0) {
        _exit(31);
    }
    free(opt.name);
}

/* =========================================================================
 * 4. qubes-core-qrexec (50-LOW, agent/qrexec-agent.c parse_socket_ident)
 *    Adversarial payload: SOCKET4294967299 (2^32 + 3 -> wraps to fd 3!)
 * ========================================================================= */
__attribute__((noinline))
int qrexec_parse_socket_ident_pre(const char *ident, int *out_fd) {
    int socket_fd = 9999;
    if (sscanf(ident, "SOCKET%d", &socket_fd)) {
        *out_fd = socket_fd;
        return 1;
    }
    return 0;
}

__attribute__((noinline))
int qrexec_parse_socket_ident_post(const char *ident, int trigger_fd, int ctrl_vchan_fd) {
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
    if (fd <= 2 || fd == trigger_fd || fd == ctrl_vchan_fd)
        return -1;
    return fd;
}

static void fn_qrexec_socket_ident_pre_and_post(void *arg) {
    (void)arg;
    int pre_fd = -1;

    int pre_matched_empty = qrexec_parse_socket_ident_pre("SOCKET", &pre_fd);
    if (pre_matched_empty != 1)
        _exit(40);
    (void)qrexec_parse_socket_ident_pre("SOCKET4294967299", &pre_fd);

    const char *bad_idents[] = {
        "SOCKET4294967299",
        "SOCKET2147483648",
        "SOCKET",
        "SOCKET-5",
        "SOCKET+7",
        "SOCKET 7",
        "SOCKET7$(id)",
        "SOCKET0",
        "SOCKET1",
        "SOCKET2",
        "SOCKET3",
        "SOCKET4",
        "$(id)",
    };
    for (size_t i = 0; i < sizeof(bad_idents) / sizeof(bad_idents[0]); i++) {
        if (qrexec_parse_socket_ident_post(bad_idents[i], 3, 4) != -1)
            _exit(41);
    }

    char raw_ident[32];
    memset(raw_ident, '9', sizeof(raw_ident));
    memcpy(raw_ident, "SOCKET", 6);
    raw_ident[sizeof(raw_ident) - 1] = '\0';
    if (qrexec_parse_socket_ident_post(raw_ident, 3, 4) != -1)
        _exit(42);

    if (qrexec_parse_socket_ident_post("SOCKET12", 3, 4) != 12)
        _exit(43);
}

/* =========================================================================
 * 5. qubes-core-admin-linux (qfile-dom0-unpacker.c UID parsing, 42-MEDIUM)
 *    & qubes-tpm-extra (tpm_pcr_extend.c PCR/hex parsing, 42-MEDIUM)
 * ========================================================================= */
__attribute__((noinline))
int unpacker_fallback_uid_pre(const char *username, uid_t *out_uid) {
    *out_uid = (uid_t)atoi(username);
    return 0;
}

__attribute__((noinline))
int unpacker_fallback_uid_post(const char *username, uid_t *out_uid) {
    if (!username || !*username)
        return -1;
    if (*username < '0' || *username > '9')
        return -1;
    char *endptr = NULL;
    errno = 0;
    unsigned long uid_val = strtoul(username, &endptr, 10);
    if (errno != 0 || !endptr || *endptr != '\0' || (uid_t)uid_val != uid_val)
        return -1;
    *out_uid = (uid_t)uid_val;
    return 0;
}

__attribute__((noinline))
int tpm_pcr_validate_post(const char *pcr_arg, const char *hex_arg, uint8_t out_digest[20]) {
    if (!pcr_arg || pcr_arg[0] == '\0' || !isdigit((unsigned char)pcr_arg[0]))
        return -1;
    char *endptr = NULL;
    errno = 0;
    long pcr = strtol(pcr_arg, &endptr, 10);
    if (errno != 0 || !endptr || *endptr != '\0' || pcr < 0 || pcr > 23)
        return -1;
    if (!hex_arg || strlen(hex_arg) != 40)
        return -1;
    for (int i = 0; i < 20; i++) {
        unsigned char c1 = (unsigned char)hex_arg[i * 2];
        unsigned char c2 = (unsigned char)hex_arg[i * 2 + 1];
        int hi = (c1 >= '0' && c1 <= '9') ? (c1 - '0') :
                 (c1 >= 'a' && c1 <= 'f') ? (c1 - 'a' + 10) :
                 (c1 >= 'A' && c1 <= 'F') ? (c1 - 'A' + 10) : -1;
        int lo = (c2 >= '0' && c2 <= '9') ? (c2 - '0') :
                 (c2 >= 'a' && c2 <= 'f') ? (c2 - 'a' + 10) :
                 (c2 >= 'A' && c2 <= 'F') ? (c2 - 'A' + 10) : -1;
        if (hi < 0 || lo < 0)
            return -1;
        out_digest[i] = (uint8_t)((hi << 4) | lo);
    }
    return (int)pcr;
}

static void fn_unpacker_and_tpm_suite(void *arg) {
    (void)arg;
    uid_t uid = 1000;

    unpacker_fallback_uid_pre("$(id)", &uid);
    if (uid != 0)
        _exit(50);

    const char *bad_users[] = {"", "$(id)", "nonexistent", "-1", "0garbage", "4294967299"};
    for (size_t i = 0; i < sizeof(bad_users) / sizeof(bad_users[0]); i++) {
        if (unpacker_fallback_uid_post(bad_users[i], &uid) != -1)
            _exit(51);
    }
    if (unpacker_fallback_uid_post("1000", &uid) != 0 || uid != 1000)
        _exit(52);

    uint8_t digest[20];
    if (tpm_pcr_validate_post("-1", "0123456789abcdef0123456789abcdef01234567", digest) != -1)
        _exit(53);
    if (tpm_pcr_validate_post("24", "0123456789abcdef0123456789abcdef01234567", digest) != -1)
        _exit(54);
    if (tpm_pcr_validate_post("7", "$(id)56789abcdef0123456789abcdef01234567", digest) != -1)
        _exit(55);
    if (tpm_pcr_validate_post("7", "0123456789abcdef0123456789abcdef01234567", digest) != 7)
        _exit(56);
}

int main(void) {
    pc_guard_report_t r;
    int failures = 0;

    if (pc_guard_run_forked(fn_gpgsign_pre_suite, NULL, &r) != 0 ||
        r.pc_controlled != 0 || r.exit_status != 0) {
        failures++;
    }
    pc_guard_print_report("14-LOW:gpgsign_pre", &r);

    if (pc_guard_run_forked(fn_gpgsign_post_suite, NULL, &r) != 0 ||
        r.pc_controlled != 0 || r.exit_status != 0) {
        failures++;
    }
    pc_guard_print_report("14-LOW:gpgsign_post", &r);

    if (pc_guard_run_forked(fn_jcat_pre, NULL, &r) != 0 ||
        r.pc_controlled != 0 || r.exit_status != 1) {
        failures++;
    }
    pc_guard_print_report("32-MEDIUM:jcat_gerror_and_025_export_pre", &r);

    if (pc_guard_run_forked(fn_jcat_post, NULL, &r) != 0 ||
        r.pc_controlled != 0 || r.exit_status != 0) {
        failures++;
    }
    pc_guard_print_report("32-MEDIUM:jcat_gerror_and_025_export_post", &r);

#ifndef SANITIZER_BUILD
    if (pc_guard_run_forked(fn_input_proxy_pre_bad_free, NULL, &r) != 0 ||
        r.pc_controlled != 0 || r.pc_in_rx_text != 1 || r.exit_status == 0) {
        failures++;
    }
    pc_guard_print_report("32-MEDIUM:input_proxy_name_free_pre", &r);
#endif

    if (pc_guard_run_forked(fn_input_proxy_post_clean, NULL, &r) != 0 ||
        r.pc_controlled != 0 || r.exit_status != 0) {
        failures++;
    }
    pc_guard_print_report("32-MEDIUM:input_proxy_strdup_optind_post", &r);

    if (pc_guard_run_forked(fn_qrexec_socket_ident_pre_and_post, NULL, &r) != 0 ||
        r.pc_controlled != 0 || r.exit_status != 0) {
        failures++;
    }
    pc_guard_print_report("50-LOW:qrexec_parse_socket_ident_pre_and_post", &r);

    if (pc_guard_run_forked(fn_unpacker_and_tpm_suite, NULL, &r) != 0 ||
        r.pc_controlled != 0 || r.exit_status != 0) {
        failures++;
    }
    pc_guard_print_report("42-MEDIUM:unpacker_uid_and_tpm_pcr_pre_and_post", &r);

    if (failures != 0) {
        fprintf(stderr, "FAIL: %d C PC-guard test(s) failed\n", failures);
        return 1;
    }
    puts("C_PC_GUARD_SUITE_PASS: 0 indirect-call corruption, PC_CONTROLLED=0 pre & post, exit=0 post-fix.");
    return 0;
}

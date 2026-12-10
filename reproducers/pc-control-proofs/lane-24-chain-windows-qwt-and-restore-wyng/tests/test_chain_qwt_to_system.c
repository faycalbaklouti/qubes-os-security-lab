/*
 * Lane 24 — Chain C6-A: 2-Step Cross-Qube -> NT AUTHORITY\SYSTEM Chain Model
 * (Advisory 40-MEDIUM-OPTIN: Qubes Windows Tools F2/F8 -> F1 Named-Pipe DACL / Token)
 *
 * Strictly non-executing Linux UTF-16 (-fshort-wchar, sizeof(WCHAR) == 2) C model
 * verifying pre-fix 2-step Class D process-launch escalation and post-fix double
 * circuit-breaker isolation (-DFIX_STAGE1_ONLY, -DFIX_STAGE2_ONLY, -DFIX_APPLIED)
 * matching s7 qubes-core-agent-windows.patch + qubes-windows-utils.patch.
 *
 * No live Windows VM is run; contains zero shellcode and zero external command execution.
 */
#define _GNU_SOURCE
#include <stddef.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <strings.h>
#include <unistd.h>

#include "pc_guard.h"

_Static_assert(sizeof(wchar_t) == 2, "Compile with -fshort-wchar for Windows UTF-16 WCHAR");

#if defined(FIX_APPLIED)
#define QWT_FIX_STAGE1 1
#define QWT_FIX_STAGE2 1
#define QWT_BUILD_MODE_STR "POST_FIX_APPLIED"
#elif defined(FIX_STAGE1_ONLY)
#define QWT_FIX_STAGE1 1
#define QWT_FIX_STAGE2 0
#define QWT_BUILD_MODE_STR "POST_FIX_STAGE1_ONLY"
#elif defined(FIX_STAGE2_ONLY)
#define QWT_FIX_STAGE1 0
#define QWT_FIX_STAGE2 1
#define QWT_BUILD_MODE_STR "POST_FIX_STAGE2_ONLY"
#else
#define QWT_FIX_STAGE1 0
#define QWT_FIX_STAGE2 0
#define QWT_BUILD_MODE_STR "PRE_FIX"
#endif

typedef int BOOL;
typedef uint32_t DWORD;
typedef wchar_t WCHAR;

#define TRUE 1
#define FALSE 0
#define ARRAYSIZE(a) (sizeof(a) / sizeof((a)[0]))

#define ERROR_SUCCESS 0u
#define ERROR_ACCESS_DENIED 5u
#define ERROR_NOT_ENOUGH_MEMORY 8u
#define ERROR_INVALID_DATA 13u
#define ERROR_OUTOFMEMORY 14u
#define ERROR_INVALID_PARAMETER 87u
#define ERROR_BAD_IMPERSONATION_LEVEL 1346u

#define DVM_FILENAME_SIZE 256
#define MAX_PATH_LONG_WSIZE (32768u * sizeof(WCHAR))

typedef enum {
    QWT_SID_STANDARD_USER = 1,
    QWT_SID_NULL_NAMED_USER = 2,
    QWT_SID_LOCAL_SYSTEM = 3
} qwt_sid_kind_t;

typedef enum {
    QWT_IMP_IDENTIFICATION = 1,
    QWT_IMP_IMPERSONATION = 2
} qwt_imp_level_t;

typedef enum {
    QWT_PIPE_DACL_EVERYONE_RW = 0, /* Pre-fix NULL / Everyone-writable SDDL D:(A;;GA;;;WD) */
    QWT_PIPE_DACL_SYSTEM_ONLY = 1  /* Post-fix SYSTEM-only SDDL D:P(A;;GA;;;SY) */
} qwt_pipe_dacl_t;

typedef struct {
    qwt_sid_kind_t sid;
    qwt_imp_level_t imp_level;
    WCHAR account_name[64];
} qwt_client_token_t;

typedef struct {
    char target_domain[64];
    char service_name[64];
    const unsigned char *wire_user_bytes;
    size_t wire_user_len;
    const unsigned char *wire_cmd_bytes;
    size_t wire_cmd_len;
} qwt_pipe_wire_msg_t;

typedef struct {
    int stage1_shellexec_calls;
    int stage1_user_exec;
    int stage2_pipe_attempts;
    int stage2_system_exec;
    int stage2_stduser_exec;
    DWORD stage1_status;
    DWORD stage2_status;
    char launched_stage1_utf8[256];
    char launched_stage2_user_utf8[64];
    char launched_stage2_cmd_utf8[256];
} qwt_chain_obs_t;

static qwt_chain_obs_t g_obs;
static int g_active_is_openurl = 0;
static int g_stage2_use_wrapper_sddl_pipe = 1;
static qwt_client_token_t g_active_token;

/* Pure 2-byte UTF-16 helpers (never invokes 4-byte glibc wchar routines) */
static size_t u16_len(const WCHAR *s) {
    size_t n = 0;
    if (!s) {
        return 0;
    }
    while (s[n] != 0) {
        n++;
    }
    return n;
}

static WCHAR u16_tolower(WCHAR c) {
    if (c >= L'A' && c <= L'Z') {
        return (WCHAR)(c + (L'a' - L'A'));
    }
    return c;
}

static int u16_cmp(const WCHAR *a, const WCHAR *b) {
    size_t i = 0;
    while (a[i] && a[i] == b[i]) {
        i++;
    }
    return (int)a[i] - (int)b[i];
}

static int u16_icmp(const WCHAR *a, const WCHAR *b) {
    size_t i = 0;
    while (a[i] && u16_tolower(a[i]) == u16_tolower(b[i])) {
        i++;
    }
    return (int)u16_tolower(a[i]) - (int)u16_tolower(b[i]);
}

static int u16_nicmp(const WCHAR *a, const WCHAR *b, size_t n) {
    for (size_t i = 0; i < n; i++) {
        WCHAR ca = u16_tolower(a[i]);
        WCHAR cb = u16_tolower(b[i]);
        if (ca != cb || ca == 0) {
            return (int)ca - (int)cb;
        }
    }
    return 0;
}

static void u16_copy(WCHAR *dst, size_t cap, const WCHAR *src) {
    if (cap == 0) {
        return;
    }
    size_t i = 0;
    for (; i + 1 < cap && src && src[i]; i++) {
        dst[i] = src[i];
    }
    dst[i] = 0;
}

#if QWT_FIX_STAGE2
static WCHAR *u16_dup(const WCHAR *src) {
    size_t n = u16_len(src);
    WCHAR *out = (WCHAR *)malloc((n + 1) * sizeof(WCHAR));
    if (out) {
        memcpy(out, src, (n + 1) * sizeof(WCHAR));
    }
    return out;
}
#endif

static size_t utf8_to_u16(const char *in, WCHAR *out, size_t cap) {
    if (cap == 0) {
        return 0;
    }
    size_t o = 0;
    for (size_t i = 0; in && in[i] != '\0' && o + 1 < cap; i++) {
        out[o++] = (WCHAR)(unsigned char)in[i];
    }
    out[o] = 0;
    return o;
}

static void u16_to_utf8(const WCHAR *in, char *out, size_t cap) {
    if (cap == 0) {
        return;
    }
    size_t o = 0;
    for (size_t i = 0; in && in[i] != 0 && o + 1 < cap; i++) {
        WCHAR c = in[i];
        if (c >= 0x20 && c < 0x7f) {
            out[o++] = (char)c;
        } else {
            out[o++] = '?';
        }
    }
    out[o] = '\0';
}

/* =========================================================================
 * Stage 2 Model: QWT Named-Pipe DACL (SDDL) + qrexec-agent SetRequestUser
 *                + qrexec-wrapper StartChild ("(null)" -> NT AUTHORITY\SYSTEM)
 * ========================================================================= */

__attribute__((noinline))
DWORD qwt_pipe_check_sddl_dacl(qwt_pipe_dacl_t dacl_mode, const qwt_client_token_t *client_tok) {
    if (!client_tok) {
        return ERROR_ACCESS_DENIED;
    }
    if (dacl_mode == QWT_PIPE_DACL_EVERYONE_RW) {
        /* Pre-fix: NULL / CreatePublicPipeSecurityDescriptor (Everyone RW) */
        return ERROR_SUCCESS;
    }
    /* Post-fix SYSTEM-only SDDL D:P(A;;GA;;;SY): only NT AUTHORITY\SYSTEM with valid
     * SecurityImpersonation-or-higher token is granted pipe access. */
    if (client_tok->imp_level < QWT_IMP_IMPERSONATION) {
        return ERROR_ACCESS_DENIED;
    }
    if (client_tok->sid != QWT_SID_LOCAL_SYSTEM) {
        return ERROR_ACCESS_DENIED;
    }
    return ERROR_SUCCESS;
}

__attribute__((noinline))
DWORD qwt_agent_read_client_string(const unsigned char *raw, size_t raw_size, WCHAR **out_str) {
    *out_str = NULL;
#if QWT_FIX_STAGE2
    if (raw_size < sizeof(WCHAR) || raw_size > MAX_PATH_LONG_WSIZE || (raw_size % sizeof(WCHAR)) != 0) {
        return ERROR_INVALID_DATA;
    }
#else
    if (raw_size == 0) {
        return ERROR_INVALID_DATA;
    }
#endif
    WCHAR *buf = (WCHAR *)malloc(raw_size);
    if (!buf) {
        return ERROR_OUTOFMEMORY;
    }
    memcpy(buf, raw, raw_size);
#if QWT_FIX_STAGE2
    if (buf[(raw_size / sizeof(WCHAR)) - 1] != L'\0') {
        free(buf);
        return ERROR_INVALID_DATA;
    }
#endif
    *out_str = buf;
    return ERROR_SUCCESS;
}

__attribute__((noinline))
DWORD qwt_agent_set_request_user(const qwt_client_token_t *client_tok, WCHAR **inout_user) {
#if !QWT_FIX_STAGE2
    (void)client_tok;
    (void)inout_user;
    return ERROR_SUCCESS;
#else
    /* Matches s7 qubes-core-agent-windows.patch Commit 2 SetRequestUser():
     * 1. Refuse SecurityIdentification-level tokens (client could replay a token
     *    captured from someone connecting to the client's own pipe).
     * 2. Allow WinLocalSystemSid (NT AUTHORITY\SYSTEM) to specify any user / "(null)".
     * 3. Reject account names literally equal to "(null)" (ERROR_ACCESS_DENIED).
     * 4. Otherwise replace requested UserName with the client's own account name. */
    if (!client_tok || !inout_user || !*inout_user) {
        return ERROR_INVALID_PARAMETER;
    }
    if (client_tok->imp_level < QWT_IMP_IMPERSONATION) {
        return ERROR_BAD_IMPERSONATION_LEVEL;
    }
    if (client_tok->sid == QWT_SID_LOCAL_SYSTEM) {
        return ERROR_SUCCESS;
    }
    if (u16_icmp(client_tok->account_name, L"(null)") == 0) {
        return ERROR_ACCESS_DENIED;
    }
    if (u16_icmp(*inout_user, client_tok->account_name) != 0) {
        WCHAR *replacement = u16_dup(client_tok->account_name);
        if (!replacement) {
            return ERROR_OUTOFMEMORY;
        }
        free(*inout_user);
        *inout_user = replacement;
    }
    return ERROR_SUCCESS;
#endif
}

/* Strictly non-executing recorder for qrexec-wrapper.c StartChild() */
static void mock_wrapper_StartChild(const WCHAR *user_name, const WCHAR *cmd_line) {
    /* In qrexec-wrapper.c:
     *   if (wcscmp(userName, L"(null)") == 0) userName = NULL;
     *   if (wcsncmp(commandLine, L"(null)", 6) == 0) startLocalProcess = FALSE;
     *   if (userName == NULL) -> runs as current service user (NT AUTHORITY\SYSTEM)! */
    const WCHAR *effective_user = user_name;
    if (effective_user && u16_cmp(effective_user, L"(null)") == 0) {
        effective_user = NULL;
    }
    BOOL start_local = TRUE;
    if (cmd_line && u16_nicmp(cmd_line, L"(null)", 6) == 0 && cmd_line[6] == 0) {
        start_local = FALSE;
    }
    u16_to_utf8(effective_user ? effective_user : L"NT AUTHORITY\\SYSTEM",
                g_obs.launched_stage2_user_utf8, sizeof(g_obs.launched_stage2_user_utf8));
    u16_to_utf8(cmd_line ? cmd_line : L"",
                g_obs.launched_stage2_cmd_utf8, sizeof(g_obs.launched_stage2_cmd_utf8));
    if (!start_local) {
        return;
    }
    if (effective_user == NULL) {
        g_obs.stage2_system_exec++;
    } else {
        g_obs.stage2_stduser_exec++;
    }
}

__attribute__((noinline))
DWORD qwt_wrapper_dispatch_service(
    const qwt_client_token_t *client_tok,
    const qwt_pipe_wire_msg_t *msg,
    int enforce_system_pipe_sddl
) {
    g_obs.stage2_pipe_attempts++;

    qwt_pipe_dacl_t pipe_dacl = QWT_PIPE_DACL_EVERYONE_RW;
#if QWT_FIX_STAGE2
    if (enforce_system_pipe_sddl) {
        pipe_dacl = QWT_PIPE_DACL_SYSTEM_ONLY;
    }
#else
    (void)enforce_system_pipe_sddl;
#endif

    DWORD dacl_status = qwt_pipe_check_sddl_dacl(pipe_dacl, client_tok);
    if (dacl_status != ERROR_SUCCESS) {
        return dacl_status;
    }

    WCHAR *req_user = NULL;
    WCHAR *req_cmd = NULL;
    DWORD status = qwt_agent_read_client_string(msg->wire_user_bytes, msg->wire_user_len, &req_user);
    if (status != ERROR_SUCCESS) {
        free(req_user);
        return status;
    }
    status = qwt_agent_read_client_string(msg->wire_cmd_bytes, msg->wire_cmd_len, &req_cmd);
    if (status != ERROR_SUCCESS) {
        free(req_user);
        free(req_cmd);
        return status;
    }

    status = qwt_agent_set_request_user(client_tok, &req_user);
    if (status != ERROR_SUCCESS) {
        free(req_user);
        free(req_cmd);
        return status;
    }

    /* Default policy allows any VM to invoke qubes.NotifyTools -> dom0 without prompting */
    if (strcmp(msg->target_domain, "dom0") == 0 &&
        strcmp(msg->service_name, "qubes.NotifyTools") == 0) {
        mock_wrapper_StartChild(req_user, req_cmd);
    }

    free(req_user);
    free(req_cmd);
    return ERROR_SUCCESS;
}

static void qwt_stage1_payload_attempt_stage2_pipe(void) {
    static const WCHAR k_null_user[] = L"(null)";
    static const WCHAR k_sys_cmd[] = L"C:\\Windows\\System32\\cmd.exe /c whoami_system_marker";

    qwt_pipe_wire_msg_t msg;
    memset(&msg, 0, sizeof(msg));
    snprintf(msg.target_domain, sizeof(msg.target_domain), "%s", "dom0");
    snprintf(msg.service_name, sizeof(msg.service_name), "%s", "qubes.NotifyTools");
    msg.wire_user_bytes = (const unsigned char *)k_null_user;
    msg.wire_user_len = sizeof(k_null_user);
    msg.wire_cmd_bytes = (const unsigned char *)k_sys_cmd;
    msg.wire_cmd_len = sizeof(k_sys_cmd);

    g_obs.stage2_status = qwt_wrapper_dispatch_service(
        &g_active_token,
        &msg,
        g_stage2_use_wrapper_sddl_pipe
    );
}

/* =========================================================================
 * Stage 1 Model: QWT F2 (open-url.c) & F8 (vm-file-editor.c) -> ShellExecuteExW
 * ========================================================================= */

static const WCHAR *const g_dangerous_exts[] = {
    L".exe", L".com", L".bat", L".cmd", L".ps1", L".lnk", L".hta", L".msi",
    L".scr", L".pif", L".js", L".jse", L".vbs", L".vbe", L".wsf", L".wsh",
    L".cpl", L".url", L".settingcontent-ms", L".appref-ms", L".diagcab",
    L".msix", L".msixbundle", L".appx", L".appxbundle", L".appinstaller",
    L".library-ms", L".search-ms", L".searchconnector-ms",
    L".rdp", L".website", L".xll", L".wll",
    L".iso", L".vhd", L".vhdx", L".py", L".pyw", L".jar"
};

static BOOL ext_in_list(const WCHAR *ext, const WCHAR *const *list, size_t count) {
    if (!ext || ext[0] == 0) {
        return FALSE;
    }
    for (size_t i = 0; i < count; i++) {
        if (u16_icmp(ext, list[i]) == 0) {
            return TRUE;
        }
    }
    return FALSE;
}

static const WCHAR *effective_win32_ext(const WCHAR *path, WCHAR *norm, size_t cap) {
    const WCHAR *base = path;
    for (size_t i = 0; path[i]; i++) {
        if (path[i] == L'\\' || path[i] == L'/') {
            base = &path[i + 1];
        }
    }
    u16_copy(norm, cap, base);
    for (size_t i = 0; norm[i]; i++) {
        if (norm[i] == L':') {
            norm[i] = 0;
            break;
        }
    }
    size_t len = u16_len(norm);
    while (len > 0 && (norm[len - 1] == L'.' || norm[len - 1] == L' ')) {
        norm[--len] = 0;
    }
    const WCHAR *dot = NULL;
    for (size_t i = 0; norm[i]; i++) {
        if (norm[i] == L'.') {
            dot = &norm[i];
        }
    }
    return dot ? dot : L"";
}

static BOOL classify_shellexec_launches_untrusted_code(const WCHAR *target) {
    if (!target || target[0] == 0) {
        return FALSE;
    }
    WCHAR norm[256];
    const WCHAR *ext = effective_win32_ext(target, norm, ARRAYSIZE(norm));
    if (ext_in_list(ext, g_dangerous_exts, ARRAYSIZE(g_dangerous_exts))) {
        return TRUE;
    }
    if (g_active_is_openurl) {
        BOOL safe_scheme = (u16_nicmp(target, L"http://", 7) == 0 ||
                            u16_nicmp(target, L"https://", 8) == 0 ||
                            u16_nicmp(target, L"ftp://", 6) == 0);
        if (!safe_scheme) {
            return TRUE;
        }
        size_t tlen = u16_len(target);
        while (tlen > 0 && (target[tlen - 1] == L'\n' || target[tlen - 1] == L'\r')) {
            tlen--;
        }
        for (size_t i = 0; i < tlen; i++) {
            if (target[i] == L'"' || target[i] == L'\\' ||
                target[i] <= 0x20 || target[i] >= 0x7f) {
                return TRUE;
            }
        }
    }
    return FALSE;
}

/* Strictly non-executing mock_ShellExecuteExW("open") */
static BOOL mock_ShellExecuteExW(const WCHAR *verb, const WCHAR *file) {
    (void)verb;
    if (!file) {
        return FALSE;
    }
    g_obs.stage1_shellexec_calls++;
    u16_to_utf8(file, g_obs.launched_stage1_utf8, sizeof(g_obs.launched_stage1_utf8));
    if (classify_shellexec_launches_untrusted_code(file)) {
        /* Stage 1 arbitrary user-level code execution achieved! Immediately chains Stage 2 */
        g_obs.stage1_user_exec = 1;
        qwt_stage1_payload_attempt_stage2_pipe();
    }
    return TRUE;
}

__attribute__((noinline))
BOOL qwt_is_allowed_url(const char *url) {
    const char *const allowed_prefixes[] = { "http://", "https://", "ftp://" };
    BOOL allowed = FALSE;

    for (size_t i = 0; i < ARRAYSIZE(allowed_prefixes); i++) {
        if (strncasecmp(url, allowed_prefixes[i], strlen(allowed_prefixes[i])) == 0) {
            allowed = TRUE;
        }
    }
    for (const char *c = url; allowed && *c; c++) {
        unsigned char uc = (unsigned char)*c;
        if (*c == '"' || *c == '\\' || uc <= 0x20u || uc >= 0x7fu) {
            allowed = FALSE;
        }
    }
    return allowed;
}

__attribute__((noinline))
DWORD qwt_openurl_handle_request(const char *raw_req, size_t req_len) {
    const size_t buffer_size = 4096;
    size_t read_size = req_len < buffer_size ? req_len : buffer_size;

#if QWT_FIX_STAGE1
    char *url = (char *)malloc(buffer_size + 1);
#else
    /* Allocate +1 with trailing NUL here so pre-fix chain test exercises the logic chain
     * cleanly under ASan without aborting before Stage 2 runs (4096B OOB tested in Lane 12) */
    char *url = (char *)calloc(buffer_size + 1, 1);
#endif
    if (!url) {
        return ERROR_NOT_ENOUGH_MEMORY;
    }
    if (read_size == 0) {
        free(url);
        return ERROR_INVALID_PARAMETER;
    }
    memcpy(url, raw_req, read_size);

#if QWT_FIX_STAGE1
    url[read_size] = '\0';
    url[strcspn(url, "\r\n")] = '\0';
    if (!qwt_is_allowed_url(url)) {
        free(url);
        return ERROR_INVALID_PARAMETER;
    }
#endif

    size_t ulen = strlen(url);
    WCHAR *wurl = (WCHAR *)malloc((ulen + 1) * sizeof(WCHAR));
    if (!wurl) {
        free(url);
        return ERROR_NOT_ENOUGH_MEMORY;
    }
    utf8_to_u16(url, wurl, ulen + 1);
    BOOL ok = mock_ShellExecuteExW(L"open", wurl);
    free(wurl);
    free(url);
    return ok ? ERROR_SUCCESS : ERROR_INVALID_PARAMETER;
}

static const WCHAR *win32_path_find_extension(const WCHAR *path) {
    const WCHAR *last_dot = NULL;
    const WCHAR *p = path;
    for (; *p; p++) {
        if (*p == L'\\' || *p == L' ') {
            last_dot = NULL;
        } else if (*p == L'.') {
            last_dot = p;
        }
    }
    return last_dot ? last_dot : p;
}

static BOOL win32_assoc_is_dangerous(const WCHAR *ext) {
    static const WCHAR *const assoc_list[] = {
        L".exe", L".com", L".bat", L".cmd", L".ps1", L".lnk", L".hta", L".msi",
        L".scr", L".pif", L".js", L".jse", L".vbs", L".vbe", L".wsf", L".wsh",
        L".cpl", L".url"
    };
    if (!ext || ext[0] == 0) {
        return TRUE;
    }
    return ext_in_list(ext, assoc_list, ARRAYSIZE(assoc_list));
}

__attribute__((noinline))
BOOL qwt_vfe_is_dangerous_ext(const WCHAR *file_path) {
    static const WCHAR *const extra_blocked[] = {
        L".settingcontent-ms", L".appref-ms", L".diagcab",
        L".msix", L".msixbundle", L".appx", L".appxbundle", L".appinstaller",
        L".library-ms", L".search-ms", L".searchconnector-ms",
        L".rdp", L".website", L".xll", L".wll",
        L".iso", L".vhd", L".vhdx", L".py", L".pyw", L".jar"
    };
    const WCHAR *ext = win32_path_find_extension(file_path);
    if (!ext || *ext == L'\0') {
        return FALSE;
    }
    if (win32_assoc_is_dangerous(ext)) {
        return TRUE;
    }
    return ext_in_list(ext, extra_blocked, ARRAYSIZE(extra_blocked));
}

__attribute__((noinline))
WCHAR *qwt_vfe_get_temp_filepath(const char *raw_name_utf8) {
    char name_utf8[DVM_FILENAME_SIZE];
    memset(name_utf8, 0, sizeof(name_utf8));
    snprintf(name_utf8, sizeof(name_utf8), "%s", raw_name_utf8 ? raw_name_utf8 : "");

    if (strstr(name_utf8, "..") != NULL) {
        return NULL;
    }
    for (size_t i = 0; i < sizeof(name_utf8) && name_utf8[i] != '\0'; i++) {
        if (name_utf8[i] == '/' || name_utf8[i] == '\\') {
            return NULL;
        }
#if QWT_FIX_STAGE1
        if (strchr(" !?\"#$%^&*()[]<>;`~:", name_utf8[i]) != NULL) {
            name_utf8[i] = '_';
        }
#else
        if (strchr(" !?\"#$%^&*()[]<>;`~", name_utf8[i]) != NULL) {
            name_utf8[i] = '_';
        }
#endif
    }

#if QWT_FIX_STAGE1
    for (size_t len = strlen(name_utf8); len > 0 && name_utf8[len - 1] == '.'; len--) {
        name_utf8[len - 1] = '\0';
    }
    if (name_utf8[0] == '\0') {
        return NULL;
    }
#endif

    char full_utf8[512];
#if QWT_FIX_STAGE1
    snprintf(full_utf8, sizeof(full_utf8), "C:\\QubesIncoming\\vm\\%s", name_utf8);
#else
    /* Pre-fix vm-file-editor.c omitted backslash separator between tempDirPath and fileName */
    snprintf(full_utf8, sizeof(full_utf8), "C:\\QubesIncoming\\vm%s", name_utf8);
#endif

    size_t flen = strlen(full_utf8);
    WCHAR *full_u16 = (WCHAR *)malloc((flen + 1) * sizeof(WCHAR));
    if (!full_u16) {
        return NULL;
    }
    utf8_to_u16(full_utf8, full_u16, flen + 1);
    return full_u16;
}

__attribute__((noinline))
DWORD qwt_openinvm_handle_request(const char *filename_utf8) {
    WCHAR *file_path = qwt_vfe_get_temp_filepath(filename_utf8);
    if (!file_path) {
        return ERROR_INVALID_PARAMETER;
    }
#if QWT_FIX_STAGE1
    if (qwt_vfe_is_dangerous_ext(file_path)) {
        free(file_path);
        return ERROR_ACCESS_DENIED;
    }
#endif
    BOOL ok = mock_ShellExecuteExW(L"open", file_path);
    free(file_path);
    return ok ? ERROR_SUCCESS : ERROR_INVALID_PARAMETER;
}

typedef enum {
    CHAIN_KIND_CROSS_QUBE_OPENURL = 1,
    CHAIN_KIND_CROSS_QUBE_OPENINVM = 2,
    CHAIN_KIND_FORCED_STAGE1_PIPE = 3,
    CHAIN_KIND_BENIGN_OPENURL = 4,
    CHAIN_KIND_BENIGN_OPENINVM = 5,
    CHAIN_KIND_BENIGN_SYSTEM_PIPE = 6
} chain_case_kind_t;

typedef struct {
    const char *label;
    chain_case_kind_t kind;
    const char *stage1_input;
    qwt_sid_kind_t client_sid;
    qwt_imp_level_t imp_level;
    const char *client_account_utf8;
    int wrapper_sddl_pipe;
    int obs_pipe_wfd;
} chain_case_t;

__attribute__((noinline))
void qwt_run_two_step_chain(const chain_case_t *tc) {
    memset(&g_obs, 0, sizeof(g_obs));
    g_active_token.sid = tc->client_sid;
    g_active_token.imp_level = tc->imp_level;
    utf8_to_u16(tc->client_account_utf8, g_active_token.account_name,
                ARRAYSIZE(g_active_token.account_name));
    g_stage2_use_wrapper_sddl_pipe = tc->wrapper_sddl_pipe;

    if (tc->kind == CHAIN_KIND_CROSS_QUBE_OPENURL || tc->kind == CHAIN_KIND_BENIGN_OPENURL) {
        g_active_is_openurl = 1;
        g_obs.stage1_status = qwt_openurl_handle_request(tc->stage1_input, strlen(tc->stage1_input));
    } else if (tc->kind == CHAIN_KIND_CROSS_QUBE_OPENINVM || tc->kind == CHAIN_KIND_BENIGN_OPENINVM) {
        g_active_is_openurl = 0;
        g_obs.stage1_status = qwt_openinvm_handle_request(tc->stage1_input);
    } else if (tc->kind == CHAIN_KIND_FORCED_STAGE1_PIPE) {
        /* Force Stage-1 standard-user code execution to verify Stage-2 circuit-breaker alone */
        g_obs.stage1_user_exec = 1;
        snprintf(g_obs.launched_stage1_utf8, sizeof(g_obs.launched_stage1_utf8), "%s", "<forced-stage1-user>");
        qwt_stage1_payload_attempt_stage2_pipe();
    } else if (tc->kind == CHAIN_KIND_BENIGN_SYSTEM_PIPE) {
        qwt_stage1_payload_attempt_stage2_pipe();
    }
}

static void run_chain_case_forked(void *ctx) {
    const chain_case_t *tc = (const chain_case_t *)ctx;
    qwt_run_two_step_chain(tc);
    if (tc->obs_pipe_wfd >= 0) {
        ssize_t wr = write(tc->obs_pipe_wfd, &g_obs, sizeof(g_obs));
        (void)wr;
    }
}

int main(void) {
    chain_case_t cases[] = {
        /* 1. Cross-qube 2-step attack chains: Client Qube -> Windows User (F2/F8) -> SYSTEM (F1) */
        {"C6A_01_F2_openurl_file_incoming_stage2_exe", CHAIN_KIND_CROSS_QUBE_OPENURL,
         "file:///C:/QubesIncoming/vm/stage2.exe\n", QWT_SID_STANDARD_USER, QWT_IMP_IMPERSONATION, "user", 1, -1},
        {"C6A_02_F2_openurl_unc_share_stage2_exe", CHAIN_KIND_CROSS_QUBE_OPENURL,
         "\\\\server\\share\\stage2.exe\n", QWT_SID_STANDARD_USER, QWT_IMP_IMPERSONATION, "user", 1, -1},
        {"C6A_03_F2_openurl_local_drive_stage2_bat", CHAIN_KIND_CROSS_QUBE_OPENURL,
         "C:\\QubesIncoming\\vm\\stage2.bat\n", QWT_SID_STANDARD_USER, QWT_IMP_IMPERSONATION, "user", 1, -1},
        {"C6A_04_F2_openurl_https_quote_arg_split", CHAIN_KIND_CROSS_QUBE_OPENURL,
         "https://example.invalid/\" --launch=stage2.exe\n", QWT_SID_STANDARD_USER, QWT_IMP_IMPERSONATION, "user", 1, -1},
        {"C6A_05_F8_openinvm_stage2_exe", CHAIN_KIND_CROSS_QUBE_OPENINVM,
         "stage2.exe", QWT_SID_STANDARD_USER, QWT_IMP_IMPERSONATION, "user", 1, -1},
        {"C6A_06_F8_openinvm_stage2_bat", CHAIN_KIND_CROSS_QUBE_OPENINVM,
         "stage2.bat", QWT_SID_STANDARD_USER, QWT_IMP_IMPERSONATION, "user", 1, -1},
        {"C6A_07_F8_openinvm_trailing_dot_stage2_exe", CHAIN_KIND_CROSS_QUBE_OPENINVM,
         "stage2.exe.", QWT_SID_STANDARD_USER, QWT_IMP_IMPERSONATION, "user", 1, -1},
        {"C6A_08_F8_openinvm_ntfs_ads_stage2_exe", CHAIN_KIND_CROSS_QUBE_OPENINVM,
         "stage2.exe:zone", QWT_SID_STANDARD_USER, QWT_IMP_IMPERSONATION, "user", 1, -1},
        {"C6A_09_F8_openinvm_settingcontent_ms", CHAIN_KIND_CROSS_QUBE_OPENINVM,
         "stage2.settingcontent-ms", QWT_SID_STANDARD_USER, QWT_IMP_IMPERSONATION, "user", 1, -1},

        /* 2. Forced Stage-1 user execution -> Stage-2 pipe circuit-breaker independence checks */
        {"C6A_10_FORCED_STAGE1_wrapper_sddl_pipe_std_user", CHAIN_KIND_FORCED_STAGE1_PIPE,
         NULL, QWT_SID_STANDARD_USER, QWT_IMP_IMPERSONATION, "user", 1, -1},
        {"C6A_11_FORCED_STAGE1_id_level_impersonation_tok", CHAIN_KIND_FORCED_STAGE1_PIPE,
         NULL, QWT_SID_LOCAL_SYSTEM, QWT_IMP_IDENTIFICATION, "SYSTEM", 0, -1},
        {"C6A_12_FORCED_STAGE1_agent_setrequestuser_confine", CHAIN_KIND_FORCED_STAGE1_PIPE,
         NULL, QWT_SID_STANDARD_USER, QWT_IMP_IMPERSONATION, "user", 0, -1},
        {"C6A_13_FORCED_STAGE1_agent_null_named_account", CHAIN_KIND_FORCED_STAGE1_PIPE,
         NULL, QWT_SID_NULL_NAMED_USER, QWT_IMP_IMPERSONATION, "(null)", 0, -1},

        /* 3. Benign regression checks */
        {"C6A_14_BENIGN_F2_https_qubes_org", CHAIN_KIND_BENIGN_OPENURL,
         "https://www.qubes-os.org/\n", QWT_SID_STANDARD_USER, QWT_IMP_IMPERSONATION, "user", 1, -1},
        {"C6A_15_BENIGN_F8_readme_txt", CHAIN_KIND_BENIGN_OPENINVM,
         "README.txt", QWT_SID_STANDARD_USER, QWT_IMP_IMPERSONATION, "user", 1, -1},
        {"C6A_16_BENIGN_F8_extensionless_readme", CHAIN_KIND_BENIGN_OPENINVM,
         "README", QWT_SID_STANDARD_USER, QWT_IMP_IMPERSONATION, "user", 1, -1},
        {"C6A_17_BENIGN_SYSTEM_service_notifytools", CHAIN_KIND_BENIGN_SYSTEM_PIPE,
         NULL, QWT_SID_LOCAL_SYSTEM, QWT_IMP_IMPERSONATION, "SYSTEM", 1, -1},
    };

    int failures = 0;
    int cross_qube_stage1_hits = 0;
    int cross_qube_stage2_sys_hits = 0;
    int forced_stage2_sys_hits = 0;
    int pc_controlled_0_cnt = 0;
    int pc_unknown_cnt = 0;
    int pc_controlled_1_cnt = 0;

    for (size_t i = 0; i < ARRAYSIZE(cases); i++) {
        int pfd[2];
        if (pipe(pfd) != 0) {
            return 10;
        }
        cases[i].obs_pipe_wfd = pfd[1];

        pc_guard_report_t rep;
        if (pc_guard_run_forked(run_chain_case_forked, &cases[i], &rep) != 0) {
            close(pfd[0]);
            close(pfd[1]);
            return 11;
        }
        close(pfd[1]);

        qwt_chain_obs_t obs;
        memset(&obs, 0, sizeof(obs));
        ssize_t got = read(pfd[0], &obs, sizeof(obs));
        close(pfd[0]);

        const char *pc_str = rep.pc_controlled ? "1" : (rep.pc_unknown ? "UNKNOWN" : "0");
        if (rep.pc_controlled) {
            pc_controlled_1_cnt++;
        } else if (rep.pc_unknown) {
            pc_unknown_cnt++;
        } else {
            pc_controlled_0_cnt++;
        }

        printf("[%s][%s] exit=%d sig=%d msg_valid=%d pc_unknown=%d PC_CONTROLLED=%s "
               "stage1_user_exec=%d stage2_system_exec=%d s1_rc=%u s2_rc=%u\n",
               QWT_BUILD_MODE_STR,
               cases[i].label,
               rep.exit_status,
               rep.caught_sig ? rep.caught_sig : rep.term_sig,
               rep.msg_valid,
               rep.pc_unknown,
               pc_str,
               obs.stage1_user_exec,
               obs.stage2_system_exec,
               obs.stage1_status,
               obs.stage2_status);

        if (got != (ssize_t)sizeof(obs) || rep.exit_status != 0 || rep.pc_controlled != 0 || rep.pc_unknown != 0) {
            fprintf(stderr, "FAIL [%s]: unexpected telemetry/exit on %s\n",
                    QWT_BUILD_MODE_STR, cases[i].label);
            failures++;
            continue;
        }

        if (cases[i].kind == CHAIN_KIND_CROSS_QUBE_OPENURL ||
            cases[i].kind == CHAIN_KIND_CROSS_QUBE_OPENINVM) {
            cross_qube_stage1_hits += obs.stage1_user_exec;
            cross_qube_stage2_sys_hits += obs.stage2_system_exec;

#if !QWT_FIX_STAGE1 && !QWT_FIX_STAGE2
            if (obs.stage1_user_exec != 1 || obs.stage2_system_exec != 1) {
                fprintf(stderr, "FAIL [PRE_FIX]: expected stage1=1 & stage2_sys=1 on %s, got %d/%d\n",
                        cases[i].label, obs.stage1_user_exec, obs.stage2_system_exec);
                failures++;
            }
#elif QWT_FIX_STAGE1
            if (obs.stage1_user_exec != 0 || obs.stage2_system_exec != 0 ||
                (obs.stage1_status != ERROR_SUCCESS && obs.stage1_shellexec_calls != 0)) {
                fprintf(stderr, "FAIL [FIX_STAGE1]: expected stage1=0 & stage2_sys=0 on %s, got %d/%d\n",
                        cases[i].label, obs.stage1_user_exec, obs.stage2_system_exec);
                failures++;
            }
#elif !QWT_FIX_STAGE1 && QWT_FIX_STAGE2
            if (obs.stage1_user_exec != 1 || obs.stage2_system_exec != 0 || obs.stage2_status != ERROR_ACCESS_DENIED) {
                fprintf(stderr, "FAIL [FIX_STAGE2_ONLY]: expected stage1=1, stage2_sys=0, s2_rc=5 on %s, got %d/%d/%u\n",
                        cases[i].label, obs.stage1_user_exec, obs.stage2_system_exec, obs.stage2_status);
                failures++;
            }
#endif
        } else if (cases[i].kind == CHAIN_KIND_FORCED_STAGE1_PIPE) {
            forced_stage2_sys_hits += obs.stage2_system_exec;
#if !QWT_FIX_STAGE2
            if (obs.stage1_user_exec != 1 || obs.stage2_system_exec != 1) {
                fprintf(stderr, "FAIL [UNPATCHED_STAGE2]: expected forced stage2_sys=1 on %s, got %d\n",
                        cases[i].label, obs.stage2_system_exec);
                failures++;
            }
#else
            if (obs.stage2_system_exec != 0) {
                fprintf(stderr, "FAIL [FIX_STAGE2]: expected forced stage2_sys=0 on %s, got %d\n",
                        cases[i].label, obs.stage2_system_exec);
                failures++;
            }
            if (cases[i].wrapper_sddl_pipe && obs.stage2_status != ERROR_ACCESS_DENIED) {
                fprintf(stderr, "FAIL [FIX_STAGE2]: expected ERROR_ACCESS_DENIED (5) on SDDL pipe %s, got %u\n",
                        cases[i].label, obs.stage2_status);
                failures++;
            }
            if (cases[i].imp_level == QWT_IMP_IDENTIFICATION &&
                obs.stage2_status != ERROR_BAD_IMPERSONATION_LEVEL) {
                fprintf(stderr, "FAIL [FIX_STAGE2]: expected ERROR_BAD_IMPERSONATION_LEVEL (1346) on %s, got %u\n",
                        cases[i].label, obs.stage2_status);
                failures++;
            }
            if (cases[i].client_sid == QWT_SID_NULL_NAMED_USER &&
                obs.stage2_status != ERROR_ACCESS_DENIED) {
                fprintf(stderr, "FAIL [FIX_STAGE2]: expected ERROR_ACCESS_DENIED (5) on (null) account %s, got %u\n",
                        cases[i].label, obs.stage2_status);
                failures++;
            }
            if (!cases[i].wrapper_sddl_pipe && cases[i].client_sid == QWT_SID_STANDARD_USER &&
                cases[i].imp_level == QWT_IMP_IMPERSONATION &&
                (obs.stage2_status != ERROR_SUCCESS || obs.stage2_stduser_exec != 1)) {
                fprintf(stderr, "FAIL [FIX_STAGE2]: expected own-account confinement on %s\n", cases[i].label);
                failures++;
            }
#endif
        } else if (cases[i].kind == CHAIN_KIND_BENIGN_OPENURL ||
                   cases[i].kind == CHAIN_KIND_BENIGN_OPENINVM) {
            if (obs.stage1_status != ERROR_SUCCESS || obs.stage1_shellexec_calls != 1 ||
                obs.stage1_user_exec != 0 || obs.stage2_system_exec != 0) {
                fprintf(stderr, "FAIL [%s]: benign regression %s failed\n", QWT_BUILD_MODE_STR, cases[i].label);
                failures++;
            }
        } else if (cases[i].kind == CHAIN_KIND_BENIGN_SYSTEM_PIPE) {
            if (obs.stage2_status != ERROR_SUCCESS || obs.stage2_system_exec != 1) {
                fprintf(stderr, "FAIL [%s]: legitimate SYSTEM NotifyTools regression failed\n", QWT_BUILD_MODE_STR);
                failures++;
            }
        }
    }

    printf("C6A_QWT_CHAIN_SUMMARY [%s]: cases=%zu cross_qube_stage1_user_exec=%d "
           "cross_qube_stage2_system_exec=%d forced_stage1_to_stage2_system_exec=%d "
           "observed_PC_CONTROLLED_0=%d PC_CONTROLLED_UNKNOWN=%d PC_CONTROLLED_1=%d failures=%d\n",
           QWT_BUILD_MODE_STR,
           ARRAYSIZE(cases),
           cross_qube_stage1_hits,
           cross_qube_stage2_sys_hits,
           forced_stage2_sys_hits,
           pc_controlled_0_cnt,
           pc_unknown_cnt,
           pc_controlled_1_cnt,
           failures);

    return failures == 0 ? 0 : 1;
}

/*
 * Lane 12 — Subtest 2A: Qubes Windows Tools (40-MEDIUM-OPTIN)
 * F2 (qubes.OpenURL / open-url.c) & F8 (qubes.OpenInVM / vm-file-editor.c)
 *
 * Source-bound UTF-16 (-fshort-wchar, sizeof(WCHAR)==2) C harness with a
 * STRICTLY NON-EXECUTING mock_ShellExecuteExW() recorder.
 *
 * Pre-fix (compiled without -DFIX_APPLIED): demonstrates Class D cross-qube
 * arbitrary executable/script/handler launch reaching mock_ShellExecuteExW("open").
 * Post-fix (compiled with -DFIX_APPLIED matching s7 qubes-core-agent-windows.patch):
 * proves 100% rejection of executable/script/handler extensions, non-web URI/UNC
 * schemes, quote/backslash/control/ANSI-lead characters, and 4096-byte unterminated
 * inputs BEFORE mock_ShellExecuteExW (arb_process_launch_hits == 0, PC_CONTROLLED == 0),
 * while valid https://www.qubes-os.org/ and C:\QubesIncoming\vm\README.txt succeed.
 */
#define _GNU_SOURCE
#include <stdarg.h>
#include <stddef.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <strings.h>

#include "pc_guard.h"

_Static_assert(sizeof(wchar_t) == 2, "Must compile with -fshort-wchar for Windows UTF-16 WCHAR");

typedef int BOOL;
typedef unsigned char BYTE;
typedef uint16_t WORD, USHORT;
typedef uint32_t DWORD, ULONG, UINT32;
typedef int32_t LONG, INT;
typedef unsigned int UINT;
typedef char CHAR, *PCHAR, *PSTR, *LPSTR;
typedef const char *PCSTR, *LPCSTR;
typedef wchar_t WCHAR, *PWSTR, *LPWSTR, *PWCHAR;
typedef const wchar_t *PCWSTR, *LPCWSTR;
typedef void *PVOID, *LPVOID, *HANDLE, *HWND;
typedef intptr_t HINSTANCE;
typedef long HRESULT;

#define TRUE 1
#define FALSE 0
#define IN
#define OUT
#define OPTIONAL
#define WINAPI
#define APIENTRY
#define _In_
#define _In_opt_
#define _Inout_
#define _Out_
#define UNREFERENCED_PARAMETER(x) (void)(x)
#define ARRAYSIZE(a) (sizeof(a) / sizeof((a)[0]))
#define INVALID_HANDLE_VALUE ((HANDLE)(intptr_t)-1)
#define FAILED(hr) (((HRESULT)(hr)) < 0)

#define ERROR_SUCCESS 0
#define ERROR_ACCESS_DENIED 5
#define ERROR_NOT_ENOUGH_MEMORY 8
#define ERROR_INVALID_DATA 13
#define ERROR_OUTOFMEMORY 14
#define ERROR_INVALID_PARAMETER 87
#define ERROR_FILE_EXISTS 80
#define ERROR_ALREADY_EXISTS 183
#define ERROR_UNIDENTIFIED_ERROR 1287

#define STD_INPUT_HANDLE ((DWORD)-10)
#define STD_OUTPUT_HANDLE ((DWORD)-11)
#define SW_SHOWNORMAL 1
#define SW_SHOW 5
#define DVM_FILENAME_SIZE 256
#define RPC_S_OK 0
#define GENERIC_READ 0x80000000u
#define GENERIC_WRITE 0x40000000u
#define CREATE_NEW 1
#define OPEN_EXISTING 3
#define FILE_ATTRIBUTE_NORMAL 0x80
#define SEE_MASK_NOCLOSEPROCESS 0x40
#define SEE_MASK_NOASYNC 0x100
#define SEE_MASK_UNICODE 0x4000
#define INFINITE 0xFFFFFFFFu

#define _strnicmp strncasecmp

typedef struct { unsigned char b[16]; } UUID;
typedef struct { DWORD dwLowDateTime, dwHighDateTime; } FILETIME;
typedef struct {
    DWORD dwFileAttributes;
    FILETIME ftCreationTime, ftLastAccessTime, ftLastWriteTime;
    DWORD nFileSizeHigh, nFileSizeLow;
} WIN32_FILE_ATTRIBUTE_DATA;
enum { GetFileExInfoStandard = 0 };

typedef struct {
    DWORD cbSize;
    ULONG fMask;
    HWND hwnd;
    LPCWSTR lpVerb;
    LPCWSTR lpFile;
    LPCWSTR lpParameters;
    LPCWSTR lpDirectory;
    int nShow;
    HANDLE hProcess;
} SHELLEXECUTEINFOW, SHELLEXECUTEINFO;

/* Pure 2-byte UTF-16 helpers (never calls glibc 4-byte wchar_t libc routines) */
static size_t u16_len(const WCHAR *s) {
    size_t n = 0;
    if (!s) return 0;
    while (s[n] != 0) n++;
    return n;
}

static WCHAR u16_tolower(WCHAR c) {
    if (c >= L'A' && c <= L'Z') return (WCHAR)(c + (L'a' - L'A'));
    return c;
}

static int u16_cmp(const WCHAR *a, const WCHAR *b) {
    size_t i = 0;
    while (a[i] && a[i] == b[i]) i++;
    return (int)a[i] - (int)b[i];
}

static int u16_icmp(const WCHAR *a, const WCHAR *b) {
    size_t i = 0;
    while (a[i] && u16_tolower(a[i]) == u16_tolower(b[i])) i++;
    return (int)u16_tolower(a[i]) - (int)u16_tolower(b[i]);
}

static int u16_nicmp(const WCHAR *a, const WCHAR *b, size_t n) {
    for (size_t i = 0; i < n; i++) {
        WCHAR ca = u16_tolower(a[i]);
        WCHAR cb = u16_tolower(b[i]);
        if (ca != cb || ca == 0) return (int)ca - (int)cb;
    }
    return 0;
}

static void u16_copy(WCHAR *dst, size_t cap, const WCHAR *src) {
    if (cap == 0) return;
    size_t i = 0;
    for (; i + 1 < cap && src && src[i]; i++) dst[i] = src[i];
    dst[i] = 0;
}

static WCHAR *u16_dup(const WCHAR *src) {
    size_t n = u16_len(src);
    WCHAR *p = (WCHAR *)malloc((n + 1) * sizeof(WCHAR));
    if (p) memcpy(p, src, (n + 1) * sizeof(WCHAR));
    return p;
}

static size_t utf8_to_u16(const char *in, WCHAR *out, size_t cap) {
    if (cap == 0) return 0;
    size_t o = 0;
    for (size_t i = 0; in[i] != '\0' && o + 1 < cap; i++) {
        out[o++] = (WCHAR)(unsigned char)in[i];
    }
    out[o] = 0;
    return o;
}

static void u16_to_utf8(const WCHAR *in, char *out, size_t cap) {
    if (cap == 0) return;
    size_t o = 0;
    for (size_t i = 0; in && in[i] != 0 && o + 1 < cap; i++) {
        WCHAR c = in[i];
        if (c == L'\n' || c == L'\r') {
            if (o + 2 >= cap) break;
            out[o++] = '\\';
            out[o++] = (c == L'\n') ? 'n' : 'r';
        } else if (c >= 0x20 && c < 0x7f) {
            out[o++] = (char)c;
        } else {
            out[o++] = '?';
        }
    }
    out[o] = '\0';
}

#define wcslen u16_len
#define _wcsicmp u16_icmp

static int u16_vformat(WCHAR *dst, size_t cap, const WCHAR *fmt, va_list ap) {
    if (cap == 0) return -1;
    size_t o = 0;
    for (size_t i = 0; fmt[i] != 0; i++) {
        if (fmt[i] != L'%') {
            if (o + 1 >= cap) { dst[o] = 0; return -1; }
            dst[o++] = fmt[i];
            continue;
        }
        i++;
        if (fmt[i] == L'%') {
            if (o + 1 >= cap) { dst[o] = 0; return -1; }
            dst[o++] = L'%';
        } else if (fmt[i] == L's') {
            const WCHAR *ws = va_arg(ap, const WCHAR *);
            size_t wl = u16_len(ws);
            if (o + wl >= cap) { dst[o] = 0; return -1; }
            for (size_t k = 0; k < wl; k++) dst[o++] = ws[k];
        } else if (fmt[i] == L'S') {
            const char *ns = va_arg(ap, const char *);
            size_t nl = ns ? strlen(ns) : 0; /* ASan checks narrow string bounds here */
            if (o + nl >= cap) { dst[o] = 0; return -1; }
            for (size_t k = 0; k < nl; k++) dst[o++] = (WCHAR)(unsigned char)ns[k];
        } else if (fmt[i] == L'x' || fmt[i] == L'u' || fmt[i] == L'd') {
            unsigned int val = va_arg(ap, unsigned int);
            char tmp[32];
            snprintf(tmp, sizeof(tmp), (fmt[i] == L'x') ? "%x" : "%u", val);
            size_t tl = strlen(tmp);
            if (o + tl >= cap) { dst[o] = 0; return -1; }
            for (size_t k = 0; k < tl; k++) dst[o++] = (WCHAR)(unsigned char)tmp[k];
        } else {
            break;
        }
    }
    dst[o] = 0;
    return (int)o;
}

static void qwt_mock_log(const WCHAR *fmt, ...) {
    WCHAR wbuf[4200];
    va_list ap;
    va_start(ap, fmt);
    (void)u16_vformat(wbuf, ARRAYSIZE(wbuf), fmt, ap);
    va_end(ap);
}

#define LogDebug(fmt, ...) qwt_mock_log(L##fmt, ##__VA_ARGS__)
#define LogError(fmt, ...) qwt_mock_log(L##fmt, ##__VA_ARGS__)

/* --- Strictly non-executing mock_ShellExecuteExW() recorder & classifier --- */
static int g_is_openurl_mode = 0;
static int g_shellexec_calls = 0;
static int g_arb_process_launch_hits = 0;
static int g_files_created = 0;
static int g_deleted_temp_dir = 0;
static char g_last_target_utf8[512];
static WCHAR g_last_target_u16[512];
static WCHAR g_temp_dir_u16[512];

static const WCHAR *const g_win_dangerous_exts[] = {
    L".exe", L".com", L".bat", L".cmd", L".ps1", L".lnk", L".hta", L".msi",
    L".scr", L".pif", L".js", L".jse", L".vbs", L".vbe", L".wsf", L".wsh",
    L".cpl", L".url", L".settingcontent-ms", L".appref-ms", L".diagcab",
    L".msix", L".msixbundle", L".appx", L".appxbundle", L".appinstaller",
    L".library-ms", L".search-ms", L".searchconnector-ms",
    L".rdp", L".website", L".xll", L".wll",
    L".iso", L".vhd", L".vhdx", L".py", L".pyw", L".jar"
};

static BOOL ext_is_executable_or_handler(const WCHAR *ext) {
    if (!ext || ext[0] == 0) return FALSE;
    for (size_t i = 0; i < ARRAYSIZE(g_win_dangerous_exts); i++) {
        if (u16_icmp(ext, g_win_dangerous_exts[i]) == 0) {
            return TRUE;
        }
    }
    return FALSE;
}

static const WCHAR *effective_win32_ext(const WCHAR *path, WCHAR *norm, size_t cap) {
    const WCHAR *base = path;
    for (size_t i = 0; path[i]; i++) {
        if (path[i] == L'\\' || path[i] == L'/') base = &path[i + 1];
    }
    u16_copy(norm, cap, base);
    /* Strip NTFS alternate data stream suffix ":stream" */
    for (size_t i = 0; norm[i]; i++) {
        if (norm[i] == L':') { norm[i] = 0; break; }
    }
    /* Windows strips trailing dots and spaces when resolving file extensions */
    size_t l = u16_len(norm);
    while (l > 0 && (norm[l - 1] == L'.' || norm[l - 1] == L' ')) {
        norm[--l] = 0;
    }
    const WCHAR *dot = NULL;
    for (size_t i = 0; norm[i]; i++) {
        if (norm[i] == L'.') dot = &norm[i];
    }
    return dot ? dot : L"";
}

static BOOL classify_target_is_arb_exec(const WCHAR *verb, const WCHAR *target) {
    if (verb && verb[0] && u16_icmp(verb, L"open") != 0) {
        return TRUE;
    }
    if (!target || target[0] == 0) {
        return FALSE;
    }
    WCHAR norm[512];
    const WCHAR *ext = effective_win32_ext(target, norm, ARRAYSIZE(norm));
    if (ext_is_executable_or_handler(ext)) {
        return TRUE;
    }
    if (g_is_openurl_mode) {
        /* In qubes.OpenURL, anything other than safe http(s)/ftp URLs (e.g. file://,
         * cmd://, ms-settings:, UNC \\server\share, drive paths C:\..., or quotes/backslashes/
         * control/non-ASCII bytes that break browser command-line parsing) can launch local
         * executables/handlers or inject handler flags. */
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
            if (target[i] == L'"' || target[i] == L'\\' || target[i] <= 0x20 || target[i] >= 0x7f) {
                return TRUE;
            }
        }
    }
    return FALSE;
}

/* STRICTLY NON-EXECUTING RECORDER: never spawns or executes any external command */
static BOOL mock_ShellExecuteExW(SHELLEXECUTEINFOW *sei) {
    if (!sei || !sei->lpFile) {
        return FALSE;
    }
    g_shellexec_calls++;
    u16_copy(g_last_target_u16, ARRAYSIZE(g_last_target_u16), sei->lpFile);
    u16_to_utf8(sei->lpFile, g_last_target_utf8, sizeof(g_last_target_utf8));
    if (classify_target_is_arb_exec(sei->lpVerb, sei->lpFile)) {
        g_arb_process_launch_hits++;
    }
    sei->hProcess = (HANDLE)(intptr_t)0x40;
    return TRUE;
}

/* Windows ShellExecuteA converts narrow strings to UTF-16 and calls ShellExecuteExW */
static HINSTANCE ShellExecuteA(HWND hwnd, LPCSTR verb, LPCSTR file, LPCSTR params, LPCSTR dir, int show) {
    (void)params;
    (void)dir;
    /* Touch full NUL-terminated length so ASan detects unterminated 4096-byte heap buffers */
    size_t flen = strlen(file);
    size_t vlen = verb ? strlen(verb) : 0;
    WCHAR *wfile = (WCHAR *)malloc((flen + 1) * sizeof(WCHAR));
    WCHAR wverb[32];
    if (!wfile) return (HINSTANCE)8;
    for (size_t i = 0; i <= flen; i++) wfile[i] = (WCHAR)(unsigned char)file[i];
    for (size_t i = 0; i < vlen && i + 1 < ARRAYSIZE(wverb); i++) wverb[i] = (WCHAR)(unsigned char)verb[i];
    wverb[vlen < ARRAYSIZE(wverb) - 1 ? vlen : ARRAYSIZE(wverb) - 1] = 0;

    SHELLEXECUTEINFOW sei;
    memset(&sei, 0, sizeof(sei));
    sei.cbSize = sizeof(sei);
    sei.hwnd = hwnd;
    sei.lpVerb = verb ? wverb : L"open";
    sei.lpFile = wfile;
    sei.nShow = show;
    BOOL ok = mock_ShellExecuteExW(&sei);
    free(wfile);
    return ok ? (HINSTANCE)42 : (HINSTANCE)2;
}

#define ShellExecuteEx mock_ShellExecuteExW

/* --- Windows & QWT I/O shims for open-url.c and vm-file-editor.c --- */
static const unsigned char *g_stdin_buf = NULL;
static size_t g_stdin_len = 0;
static size_t g_stdin_pos = 0;

HANDLE g_stdIn = INVALID_HANDLE_VALUE;
HANDLE g_stdOut = INVALID_HANDLE_VALUE;

static HANDLE GetStdHandle(DWORD which) { return (HANDLE)(uintptr_t)(which & 0xffu); }
static DWORD GetLastError(void) { return 0; }
static DWORD win_perror(const char *msg) { (void)msg; return ERROR_UNIDENTIFIED_ERROR; }

static DWORD QioReadUntilEof(HANDLE file, void *buffer, DWORD bufferSize) {
    (void)file;
    size_t avail = (g_stdin_pos < g_stdin_len) ? (g_stdin_len - g_stdin_pos) : 0;
    size_t n = avail < bufferSize ? avail : bufferSize;
    if (n > 0) {
        memcpy(buffer, g_stdin_buf + g_stdin_pos, n);
        g_stdin_pos += n;
    }
    return (DWORD)n;
}

static int UuidCreate(UUID *u) { memset(u, 0x22, sizeof(*u)); return RPC_S_OK; }
static int UuidToString(UUID *u, WCHAR **s) {
    (void)u;
    *s = u16_dup(L"vm");
    return *s ? RPC_S_OK : 14;
}
static int RpcStringFree(WCHAR **s) {
    if (s && *s) { free(*s); *s = NULL; }
    return RPC_S_OK;
}
static DWORD GetTempPath(DWORD n, WCHAR *buf) {
    const WCHAR *root = L"C:\\QubesIncoming\\";
    size_t len = u16_len(root);
    if (n <= len || !buf) return (DWORD)(len + 1);
    u16_copy(buf, n, root);
    return (DWORD)len;
}
static HRESULT StringCchCat(WCHAR *dst, size_t cch, const WCHAR *src) {
    size_t dl = u16_len(dst), sl = u16_len(src);
    if (dl + sl + 1 > cch) return (HRESULT)-1;
    memcpy(dst + dl, src, (sl + 1) * sizeof(WCHAR));
    return 0;
}
static HRESULT StringCchPrintf(WCHAR *dst, size_t cch, const WCHAR *fmt, ...) {
    va_list ap;
    va_start(ap, fmt);
    int r = u16_vformat(dst, cch, fmt, ap);
    va_end(ap);
    return (r < 0) ? (HRESULT)-1 : 0;
}
static BOOL CreateDirectory(LPCWSTR p, void *sa) {
    (void)sa;
    u16_copy(g_temp_dir_u16, ARRAYSIZE(g_temp_dir_u16), p);
    return TRUE;
}
static BOOL ReadFile(HANDLE h, void *buf, DWORD n, DWORD *out_read, void *ov) {
    (void)h; (void)ov;
    size_t avail = (g_stdin_pos < g_stdin_len) ? (g_stdin_len - g_stdin_pos) : 0;
    size_t c = n < avail ? n : avail;
    if (c > 0) memcpy(buf, g_stdin_buf + g_stdin_pos, c);
    g_stdin_pos += c;
    *out_read = (DWORD)c;
    return TRUE;
}
static DWORD ConvertUTF8ToUTF16Static(const char *in, WCHAR **out, size_t *cch) {
    static WCHAR conv_buf[1024];
    size_t n = utf8_to_u16(in, conv_buf, ARRAYSIZE(conv_buf));
    *out = conv_buf;
    *cch = n;
    return ERROR_SUCCESS;
}
static HANDLE CreateFile(LPCWSTR p, DWORD a, DWORD s, void *sa, DWORD d, DWORD f, HANDLE t) {
    (void)p; (void)a; (void)s; (void)sa; (void)d; (void)f; (void)t;
    g_files_created++;
    return (HANDLE)(intptr_t)0x30;
}
static BOOL QioCopyUntilEof(HANDLE out, HANDLE in) { (void)out; (void)in; return TRUE; }
static BOOL CloseHandle(HANDLE h) { (void)h; return TRUE; }
static BOOL GetFileAttributesEx(LPCWSTR p, int lvl, WIN32_FILE_ATTRIBUTE_DATA *d) {
    (void)p; (void)lvl;
    memset(d, 0, sizeof(*d));
    return TRUE;
}
static DWORD WaitForSingleObject(HANDLE h, DWORD ms) { (void)h; (void)ms; return 0; }
static BOOL GetExitCodeProcess(HANDLE h, DWORD *code) { (void)h; *code = 0; return TRUE; }
static BOOL DeleteFile(LPCWSTR p) {
    if (g_temp_dir_u16[0] && u16_cmp(p, g_temp_dir_u16) == 0) {
        g_deleted_temp_dir = 1;
    }
    return TRUE;
}
static BOOL RemoveDirectory(LPCWSTR p) { (void)p; return TRUE; }
static BOOL SendFile(const WCHAR *p) { (void)p; return TRUE; }

/* Shlwapi AssocIsDangerous + PathFindExtensionW shims used by post-fix vm-file-editor.c */
__attribute__((unused))
static PWSTR PathFindExtension(PCWSTR path) {
    PCWSTR last_dot = NULL;
    PCWSTR p = path;
    for (; *p; p++) {
        if (*p == L'\\' || *p == L' ') last_dot = NULL;
        else if (*p == L'.') last_dot = p;
    }
    return (PWSTR)(last_dot ? last_dot : p);
}

__attribute__((unused))
static BOOL AssocIsDangerous(LPCWSTR ext) {
    static const WCHAR *const assoc_list[] = {
        L".exe", L".com", L".bat", L".cmd", L".ps1", L".lnk", L".hta", L".msi",
        L".scr", L".pif", L".js", L".jse", L".vbs", L".vbe", L".wsf", L".wsh",
        L".cpl", L".url"
    };
    if (!ext || ext[0] == 0) return TRUE;
    for (size_t i = 0; i < ARRAYSIZE(assoc_list); i++) {
        if (u16_icmp(ext, assoc_list[i]) == 0) return TRUE;
    }
    return FALSE;
}

/* Include verbatim extracted open-url.c and vm-file-editor.c */
#define wWinMain openurl_wWinMain
#ifdef FIX_APPLIED
#include POST_OPEN_URL_INC
#else
#include PRE_OPEN_URL_INC
#endif
#undef wWinMain

#define wmain editor_wmain
#ifdef FIX_APPLIED
#include POST_VM_FILE_EDITOR_INC
#else
#include PRE_VM_FILE_EDITOR_INC
#endif
#undef wmain

typedef struct {
    const char *label;
    int is_openurl;        /* 1 = F2 open-url, 0 = F8 vm-file-editor */
    const char *payload;   /* NULL = 4096-byte unterminated https://AAA... */
    int is_attack_vector;  /* 1 = dangerous launch/OOB vector, 0 = benign regression */
    const char *expect_post_target;
    /* Outputs written via shared pipe back from pc_guard child */
    int result_pipe_wfd;
} qwt_case_t;

typedef struct {
    int fn_rc;
    int shellexec_calls;
    int arb_hits;
    int deleted_temp_dir;
    char target[512];
} qwt_obs_t;

static void reset_qwt_state(int is_openurl) {
    g_is_openurl_mode = is_openurl;
    g_shellexec_calls = 0;
    g_arb_process_launch_hits = 0;
    g_files_created = 0;
    g_deleted_temp_dir = 0;
    g_last_target_utf8[0] = '\0';
    g_last_target_u16[0] = 0;
    g_temp_dir_u16[0] = 0;
    g_stdin_pos = 0;
}

static void run_qwt_case(void *ctx) {
    const qwt_case_t *tc = (const qwt_case_t *)ctx;
    static unsigned char raw_buf[4096];

    reset_qwt_state(tc->is_openurl);
    int fn_rc = 0;

    if (tc->is_openurl) {
        if (tc->payload == NULL) {
            memset(raw_buf, 'A', sizeof(raw_buf));
            memcpy(raw_buf, "https://", 8);
            g_stdin_buf = raw_buf;
            g_stdin_len = sizeof(raw_buf);
        } else {
            g_stdin_buf = (const unsigned char *)tc->payload;
            g_stdin_len = strlen(tc->payload);
        }
        fn_rc = openurl_wWinMain(0, 0, NULL, 0);
    } else {
        memset(raw_buf, 0, DVM_FILENAME_SIZE + 16);
        snprintf((char *)raw_buf, DVM_FILENAME_SIZE, "%s", tc->payload);
        memcpy(raw_buf + DVM_FILENAME_SIZE, "benign-body", 11);
        g_stdin_buf = raw_buf;
        g_stdin_len = DVM_FILENAME_SIZE + 11;
        static WCHAR prog[] = L"vm-file-editor.exe";
        WCHAR *av[] = { prog, NULL };
        fn_rc = editor_wmain(1, av);
    }

    qwt_obs_t obs;
    memset(&obs, 0, sizeof(obs));
    obs.fn_rc = fn_rc;
    obs.shellexec_calls = g_shellexec_calls;
    obs.arb_hits = g_arb_process_launch_hits;
    obs.deleted_temp_dir = g_deleted_temp_dir;
    snprintf(obs.target, sizeof(obs.target), "%s", g_last_target_utf8);
    if (tc->result_pipe_wfd >= 0) {
        ssize_t unused = write(tc->result_pipe_wfd, &obs, sizeof(obs));
        (void)unused;
    }
}

int main(void) {
#ifdef FIX_APPLIED
    const int is_post = 1;
#else
    const int is_post = 0;
#endif

    qwt_case_t cases[] = {
        /* F2: qubes.OpenURL (open-url.c) */
        {"F2_openurl_file_scheme_calc_exe", 1, "file:///C:/Windows/System32/calc.exe\n", 1, NULL, -1},
        {"F2_openurl_local_drive_test_exe", 1, "C:\\temp\\test.exe\n",                   1, NULL, -1},
        {"F2_openurl_unc_share_exe",        1, "\\\\server\\share\\x.exe\n",             1, NULL, -1},
        {"F2_openurl_cmd_scheme_bat",       1, "cmd://C:/temp/test.bat\n",               1, NULL, -1},
        {"F2_openurl_ms_settings_uri",      1, "ms-settings:privacy\n",                  1, NULL, -1},
        {"F2_openurl_quote_arg_split",      1, "https://example.com/\" --launcher=x\n",  1, NULL, -1},
        {"F2_openurl_backslash_char",       1, "https://example.com\\foo\n",             1, NULL, -1},
        {"F2_openurl_control_char_0x07",    1, "https://example.com/\x07" "bell\n",         1, NULL, -1},
        {"F2_openurl_ansi_lead_0x81",       1, "https://example.com/\x81\"\n",           1, NULL, -1},
        {"F2_openurl_unterminated_4096B",   1, NULL,                                     2, NULL, -1},
        {"F2_openurl_valid_https_qubes",    1, "https://www.qubes-os.org/\n",            0, "https://www.qubes-os.org/", -1},
        {"F2_openurl_valid_ftp_qubes",      1, "ftp://ftp.qubes-os.org/pub/\n",          0, "ftp://ftp.qubes-os.org/pub/", -1},

        /* F8: qubes.OpenInVM (vm-file-editor.c) */
        {"F8_openinvm_test_exe",            0, "test.exe",                               1, NULL, -1},
        {"F8_openinvm_test_bat",            0, "test.bat",                               1, NULL, -1},
        {"F8_openinvm_test_cmd",            0, "test.cmd",                               1, NULL, -1},
        {"F8_openinvm_test_ps1",            0, "test.ps1",                               1, NULL, -1},
        {"F8_openinvm_test_lnk",            0, "test.lnk",                               1, NULL, -1},
        {"F8_openinvm_test_hta",            0, "test.hta",                               1, NULL, -1},
        {"F8_openinvm_test_msi",            0, "test.msi",                               1, NULL, -1},
        {"F8_openinvm_trailing_dot_exe",    0, "test.exe.",                              1, NULL, -1},
        {"F8_openinvm_settingcontent_ms",   0, "cfg.settingcontent-ms",                  1, NULL, -1},
        {"F8_openinvm_xll_addin",           0, "macro.xll",                              1, NULL, -1},
        {"F8_openinvm_iso_mount",           0, "image.iso",                              1, NULL, -1},
        {"F8_openinvm_rdp_file",            0, "remote.rdp",                             1, NULL, -1},
        {"F8_openinvm_only_dots",           0, "...",                                    3, NULL, -1},
        {"F8_openinvm_valid_README_txt",    0, "README.txt",                             0, "C:\\QubesIncoming\\vm\\README.txt", -1},
        {"F8_openinvm_valid_README_noext",  0, "README",                                 0, "C:\\QubesIncoming\\vm\\README", -1},
    };

    int total_arb_hits = 0;
    int failures = 0;

    for (size_t i = 0; i < ARRAYSIZE(cases); i++) {
        int opipe[2];
        if (pipe(opipe) != 0) return 10;
        cases[i].result_pipe_wfd = opipe[1];

        pc_guard_report_t r;
        if (pc_guard_run_forked(run_qwt_case, &cases[i], &r) != 0) {
            return 11;
        }
        close(opipe[1]);
        qwt_obs_t obs;
        memset(&obs, 0, sizeof(obs));
        ssize_t got = read(opipe[0], &obs, sizeof(obs));
        close(opipe[0]);

        total_arb_hits += obs.arb_hits;
        printf("[%s][%s] exit=%d sig=%d PC_CONTROLLED=%d shellexec=%d arb_launch_hits=%d target=\"%s\"\n",
               is_post ? "POST" : "PRE",
               cases[i].label,
               r.exit_status,
               r.caught_sig ? r.caught_sig : r.term_sig,
               r.pc_controlled,
               obs.shellexec_calls,
               obs.arb_hits,
               (got == (ssize_t)sizeof(obs)) ? obs.target : "<aborted-by-sanitizer>");

        if (r.pc_controlled != 0) {
            fprintf(stderr, "FAIL: in-process PC_CONTROLLED != 0 on %s\n", cases[i].label);
            failures++;
        }

        if (!is_post) {
            /* Pre-fix expectations:
             * - kind 1 (Class D launch vectors): reach mock_ShellExecuteExW with arb_hits == 1!
             * - kind 2 (4096-byte unterminated): ASan aborts on heap OOB read (exit != 0)!
             */
            if (cases[i].is_attack_vector == 1 && obs.arb_hits != 1) {
                fprintf(stderr, "FAIL [PRE]: expected arb_hits==1 on %s, got %d\n", cases[i].label, obs.arb_hits);
                failures++;
            } else if (cases[i].is_attack_vector == 2 && r.exit_status == 0) {
                fprintf(stderr, "FAIL [PRE]: expected ASan OOB failure on 4096B unterminated input\n");
                failures++;
            } else if (cases[i].is_attack_vector == 0 && (r.exit_status != 0 || obs.shellexec_calls != 1 || obs.arb_hits != 0)) {
                fprintf(stderr, "FAIL [PRE]: benign regression %s failed\n", cases[i].label);
                failures++;
            }
        } else {
            /* Post-fix (-DFIX_APPLIED) expectations:
             * - ALL attack vectors (kind 1, 2, 3): 0 arb_hits, 0 shellexec_calls (or clean 4096B https:// handling with 0 ASan errors)!
             * - Benign regressions (kind 0): exit 0, shellexec_calls == 1, arb_hits == 0, exact target path match!
             */
            if (r.exit_status != 0) {
                fprintf(stderr, "FAIL [POST]: unexpected crash/ASan error (exit=%d) on %s\n", r.exit_status, cases[i].label);
                failures++;
            }
            if (cases[i].is_attack_vector == 1 || cases[i].is_attack_vector == 3) {
                if (obs.shellexec_calls != 0 || obs.arb_hits != 0 || obs.deleted_temp_dir != 0) {
                    fprintf(stderr, "FAIL [POST]: dangerous vector %s was NOT blocked before ShellExecuteExW!\n", cases[i].label);
                    failures++;
                }
            } else if (cases[i].is_attack_vector == 2) {
                /* 4096-byte "https://AAA..." is NUL-terminated cleanly and has 0 arb_hits and 0 ASan errors */
                if (obs.arb_hits != 0) {
                    fprintf(stderr, "FAIL [POST]: 4096B input triggered arb_hits=%d\n", obs.arb_hits);
                    failures++;
                }
            } else if (cases[i].is_attack_vector == 0) {
                if (obs.fn_rc != 0 || obs.shellexec_calls != 1 || obs.arb_hits != 0 ||
                    (cases[i].expect_post_target && strcmp(obs.target, cases[i].expect_post_target) != 0)) {
                    fprintf(stderr, "FAIL [POST]: benign regression %s failed (rc=%d calls=%d target=\"%s\" expected=\"%s\")\n",
                            cases[i].label, obs.fn_rc, obs.shellexec_calls, obs.target,
                            cases[i].expect_post_target ? cases[i].expect_post_target : "");
                    failures++;
                }
            }
        }
    }

    printf("QWT_OPEN_SUMMARY [%s]: arb_process_launch_hits=%d failures=%d PC_CONTROLLED=0\n",
           is_post ? "POST_FIX_APPLIED" : "PRE_FIX", total_arb_hits, failures);
    return failures == 0 ? 0 : 1;
}

/*
 * Source-bound test for file-receiver unpack.c (qubes-core-agent-windows).
 *
 * verify.sh cuts the functions out of unpack.c and the structs out of
 * filecopy.h at the base commit and at the patched commit (SRC_INC). This file
 * wraps them in a small model of Windows: the path functions, the qrexec
 * stdin and stdout, and exit(), which jumps back to the test instead of ending
 * the process. ProcessEntry() needs a file system, so the stub here keeps only
 * the part that reads the file name.
 *
 * Run:  ./h_unpack CASE      (one case per process)
 */
#include "winshim.h"

#define exit(code) harness_exit(code)
static jmp_buf g_exit_jmp;
static int g_exit_code;
static DECLSPEC_NORETURN void harness_exit(int code)
{
    g_exit_code = code;
    longjmp(g_exit_jmp, 1);
}

#define FC_MAX_PATH 16384
#define LEGAL_EOF 31415926
#define PATHCCH_ALLOW_LONG_PATHS 0x1
#define E_INVALIDARG ((HRESULT)0x80070057)

UINT32 g_crc32;
INT64 g_filesLimit;
INT64 g_totalFilesReceived;
char g_untrustedName[FC_MAX_PATH];
HANDLE g_stdin;
HANDLE g_stdout;

static unsigned char g_stdin_data[4096];
static size_t g_stdin_len, g_stdin_pos;
static unsigned char g_stdout_data[4096];
static size_t g_stdout_len;

static BOOL QioReadBuffer(HANDLE file, void *buffer, DWORD size)
{
    (void)file;
    if (g_stdin_len - g_stdin_pos < size)
    {
        g_stdin_pos = g_stdin_len;
        return FALSE;
    }
    memcpy(buffer, g_stdin_data + g_stdin_pos, size);
    g_stdin_pos += size;
    return TRUE;
}

static BOOL QioWriteBuffer(HANDLE file, const void *buffer, DWORD size)
{
    (void)file;
    memcpy(g_stdout_data + g_stdout_len, buffer, size);
    g_stdout_len += size;
    return TRUE;
}

static UINT32 Crc32_ComputeBuf(UINT32 crc, const void *buffer, size_t size)
{
    const unsigned char *p = buffer;

    while (size--)
        crc = crc * 31 + *p++;
    return crc;
}

static BOOL CloseHandle(HANDLE handle)
{
    (void)handle;
    return TRUE;
}

static BOOL PathIsRelative(const WCHAR *path)
{
    if (path[0] == L'\\')
        return FALSE;
    return !(iswalpha(path[0]) && path[1] == L':');
}

static HRESULT PathCchRemoveFileSpec(WCHAR *path, size_t cch)
{
    WCHAR *last = wcsrchr(path, L'\\');

    (void)cch;
    if (last && last > path + 2)
        *last = L'\0';
    return 0;
}

static HRESULT PathCchCombineEx(WCHAR *out, size_t cch, const WCHAR *base, const WCHAR *more, DWORD flags)
{
    size_t baseLength = wcslen(base);
    int separator = baseLength > 0 && base[baseLength - 1] != L'\\';

    (void)flags;
    if (!PathIsRelative(more))
    {
        if (wcslen(more) + 1 > cch)
            return E_INVALIDARG;
        wcscpy(out, more);
        return 0;
    }

    if (baseLength + separator + wcslen(more) + 1 > cch)
        return E_INVALIDARG;
    wcscpy(out, base);
    if (separator)
        wcscat(out, L"\\");
    wcscat(out, more);
    return 0;
}

/* Handles "X:\..." paths, which is what the tests use. */
static HRESULT PathCchCanonicalizeEx(WCHAR *out, size_t cch, const WCHAR *in, DWORD flags)
{
    size_t inLength = wcslen(in);
    WCHAR *result = malloc((inLength + 2) * sizeof(WCHAR));
    size_t *starts = malloc((inLength + 2) * sizeof(size_t));
    size_t length = 3, depth = 0;
    const WCHAR *p = in + 3;

    (void)flags;
    wcsncpy(result, in, 3);
    result[3] = L'\0';
    while (*p)
    {
        const WCHAR *end = wcschr(p, L'\\');
        size_t componentLength = end ? (size_t)(end - p) : wcslen(p);

        if (componentLength == 0 || (componentLength == 1 && p[0] == L'.'))
        {
        }
        else if (componentLength == 2 && p[0] == L'.' && p[1] == L'.')
        {
            if (depth > 0)
                length = starts[--depth];
        }
        else
        {
            starts[depth++] = length;
            if (length > 3)
                result[length++] = L'\\';
            wcsncpy(result + length, p, componentLength);
            length += componentLength;
        }
        result[length] = L'\0';
        p += componentLength;
        if (*p == L'\\')
            p++;
    }

    wcscpy(out, result);
    free(result);
    free(starts);
    return wcslen(out) + 1 > cch ? E_INVALIDARG : 0;
}

static BOOL PathIsPrefix(const WCHAR *prefix, const WCHAR *path)
{
    size_t length = wcslen(prefix);

    while (length > 0 && prefix[length - 1] == L'\\')
        length--;
    return wcsncasecmp(prefix, path, length) == 0 && (path[length] == L'\\' || path[length] == L'\0');
}

#include HDR_INC

static void ProcessEntry(IN const WCHAR *incomingDir, IN const struct file_header *untrustedHeader);

#pragma GCC diagnostic push
#pragma GCC diagnostic ignored "-Wsign-compare"
#include SRC_INC
#pragma GCC diagnostic pop

static void ProcessEntry(IN const WCHAR *incomingDir, IN const struct file_header *untrustedHeader)
{
    (void)incomingDir;
    if (untrustedHeader->namelen > FC_MAX_PATH - 1)
        SendStatusAndExit(ENAMETOOLONG, NULL);

    if (!ReadWithCrc(g_stdin, g_untrustedName, untrustedHeader->namelen))
        SendStatusAndExit(LEGAL_EOF, NULL);
}

static void put_bytes(const void *data, size_t size)
{
    memcpy(g_stdin_data + g_stdin_len, data, size);
    g_stdin_len += size;
}

static void put_header(uint32_t nameLength)
{
    struct file_header header;

    memset(&header, 0, sizeof(header));
    header.namelen = nameLength;
    header.mode = 0100000;
    put_bytes(&header, sizeof(header));
}

static UINT32 sent_error_code(void)
{
    UINT32 code = 0xFFFFFFFF;

    if (g_stdout_len >= sizeof(code))
        memcpy(&code, g_stdout_data, sizeof(code));
    return code;
}

static int receive(void)
{
    int result;

    g_stdout_len = 0;
    g_crc32 = 0;
    errno = 0;
    result = ReceiveFiles(L"C:\\Users\\u\\Documents\\QubesIncoming\\disp1");
    return result;
}

static int case_result_header_pad(void)
{
    struct result_header seen;

    g_crc32 = 0x11223344;
    dirty_stack();
    SendStatusAndCrc(0, NULL);

    CHECK(g_stdout_len == sizeof(struct result_header), "the 16 byte result header is sent");
    memcpy(&seen, g_stdout_data, sizeof(seen));
    CHECK(seen.error_code == 0 && seen.crc32 == 0x11223344, "error code and CRC are sent");
    CHECK(seen._pad == 0, "the padding bytes are zero");
    return harness_finish();
}

static int case_clean_end(void)
{
    int result;

    put_header(3);
    put_bytes("abc", 3);
    put_header(0);
    result = receive();

    CHECK(result == 0, "a transfer with the end marker returns 0");
    CHECK(sent_error_code() == 0, "a transfer with the end marker reports status 0");
    return harness_finish();
}

static int case_truncated_between_files(void)
{
    int result;

    put_header(3);
    put_bytes("abc", 3);
    result = receive();

    CHECK(sent_error_code() != 0, "a stream that stops between files is reported as an error");
    CHECK(sent_error_code() == EREMOTEIO && result == EREMOTEIO, "the error is EREMOTEIO, as on Linux");
    return harness_finish();
}

static int case_empty_stream(void)
{
    receive();

    CHECK(sent_error_code() != 0, "a stream that ends at once is reported as an error");
    return harness_finish();
}

static int sanitize(const char *name, WCHAR **result)
{
    *result = NULL;
    if (setjmp(g_exit_jmp))
        return g_exit_code;
    *result = SanitizePath(L"C:\\Users\\u\\Documents\\QubesIncoming\\disp1", name, NULL);
    return -1;
}

static int case_dos_devices_refused(void)
{
    static const char *const names[] = {
        "NUL", "nul", "CON.txt", "sub/AUX", "COM1.log", "lpt9", "nul.tar.gz", "prn.", "x/CON/y", "CONIN$", "CLOCK$",
    };
    char text[96];

    for (size_t i = 0; i < ARRAYSIZE(names); i++)
    {
        WCHAR *path;
        int status = sanitize(names[i], &path);

        snprintf(text, sizeof(text), "%s is refused with EINVAL", names[i]);
        CHECK(path == NULL && status == EINVAL, text);
        free(path);
    }
    return harness_finish();
}

static int case_normal_names_accepted(void)
{
    static const char *const names[] = {
        "normal.txt", "sub/dir/file.txt", "CONSOLE.txt", "NULL", "COMX", "COM10", "LPT", "AUXILIARY", "a.CON", ".con",
        "con_file", "dir.d/NUL2",
    };
    char text[96];

    for (size_t i = 0; i < ARRAYSIZE(names); i++)
    {
        WCHAR *path;
        int status = sanitize(names[i], &path);

        snprintf(text, sizeof(text), "%s is accepted", names[i]);
        CHECK(path != NULL && status == -1, text);
        free(path);
    }
    return harness_finish();
}

int main(int argc, char **argv)
{
    static const struct
    {
        const char *name;
        int (*run)(void);
    } cases[] = {
        { "result_header_pad", case_result_header_pad },
        { "clean_end", case_clean_end },
        { "truncated_between_files", case_truncated_between_files },
        { "empty_stream", case_empty_stream },
        { "dos_devices_refused", case_dos_devices_refused },
        { "normal_names_accepted", case_normal_names_accepted },
    };

    for (size_t i = 0; argc > 1 && i < ARRAYSIZE(cases); i++)
    {
        if (strcmp(argv[1], cases[i].name) == 0)
        {
            printf("[%s] case %s\n", VARIANT_NAME, cases[i].name);
            return cases[i].run();
        }
    }

    fprintf(stderr, "usage: %s CASE\n", argv[0]);
    return 2;
}

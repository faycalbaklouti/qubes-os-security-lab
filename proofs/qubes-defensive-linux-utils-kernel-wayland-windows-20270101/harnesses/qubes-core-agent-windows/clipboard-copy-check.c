/*
 * Checks for WriteClipboardText() in
 * src/qubes-rpc-services/clipboard-copy/clipboard-copy.c. The real source
 * file is compiled on Linux against the stand-in headers in win32-shim/. The
 * clipboard, the UTF-8 conversion and the output file are replaced by the
 * functions below. The conversion stand-in follows the real one: it returns a
 * Win32 error code (0 on success, a positive code on failure), and on failure
 * it sets the output pointer to NULL and the count to 0.
 */
#include <string.h>

#include CLIPBOARD_COPY_SOURCE

static const WCHAR *g_clip_text;
static char g_written[CONVERT_MAX_BUFFER_LENGTH];
static size_t g_written_size;
static char g_converted[CONVERT_MAX_BUFFER_LENGTH];
static int g_clipboard_open;

HANDLE GetStdHandle(DWORD which) { (void)which; return NULL; }
BOOL IsClipboardFormatAvailable(UINT format) { return format == CF_UNICODETEXT; }
BOOL OpenClipboard(HWND window) { (void)window; g_clipboard_open = 1; return TRUE; }
BOOL CloseClipboard(void) { g_clipboard_open = 0; return TRUE; }
HANDLE GetClipboardData(UINT format) { (void)format; return (HANDLE)&g_clip_text; }
void *GlobalLock(HANDLE memory) { (void)memory; return (void *)g_clip_text; }
BOOL GlobalUnlock(HANDLE memory) { (void)memory; return TRUE; }
DWORD GetLastError(void) { return 0; }

DWORD ConvertUTF16ToUTF8Static(IN const WCHAR *inputUtf16, OUT char **outputUtf8, OUT size_t *cchOutput OPTIONAL)
{
    size_t len = wcslen(inputUtf16);
    if (len + 1 > CONVERT_MAX_BUFFER_LENGTH) {
        *outputUtf8 = NULL;
        if (cchOutput)
            *cchOutput = 0;
        return ERROR_INSUFFICIENT_BUFFER;
    }
    for (size_t i = 0; i < len; i++)
        g_converted[i] = (char)inputUtf16[i];
    g_converted[len] = 0;
    *outputUtf8 = g_converted;
    if (cchOutput)
        *cchOutput = len;
    return ERROR_SUCCESS;
}

BOOL QioWriteBuffer(IN HANDLE file, IN const void *buffer, IN DWORD bufferSize)
{
    (void)file;
    /* same as the real function: nothing is written for an empty buffer */
    if (bufferSize != 0) {
        memcpy(g_written + g_written_size, buffer, bufferSize);
        g_written_size += bufferSize;
    }
    return TRUE;
}

static BOOL copy_clipboard(const WCHAR *text)
{
    g_clip_text = text;
    g_written_size = 0;
    return WriteClipboardText(NULL, NULL);
}

int main(void)
{
    int failed = 0;
    int pass;

    pass = copy_clipboard(L"one\r\ntwo") && g_written_size == 7 && memcmp(g_written, "one\ntwo", 7) == 0 &&
           !g_clipboard_open;
    printf("CASE keep-text-is-written-without-carriage-returns %s\n", pass ? "PASS" : "FAIL");
    failed |= !pass;

    /* A text longer than the conversion buffer cannot be converted. The copy
     * must then fail, not succeed with an empty clipboard. */
    static WCHAR big[CONVERT_MAX_BUFFER_LENGTH + 100];
    for (size_t i = 0; i < sizeof(big) / sizeof(big[0]) - 1; i++)
        big[i] = L'x';
    pass = !copy_clipboard(big) && g_written_size == 0;
    printf("CASE fix-failed-conversion-fails-the-copy %s\n", pass ? "PASS" : "FAIL");
    failed |= !pass;
    return failed;
}

/*
 * Source-bound test for QioReadUntilEof() and QioCopyUntilEof() in
 * qubes-io.c (qubes-windows-utils), cut out of the file at the base commit and
 * at the patched commit (SRC_INC).
 *
 * ReadFile() replays a script of steps: some data, an error, or the end of the
 * data. After the last step a read ends the data, except that a last error
 * step repeats, as a failing device does. An error step of the kind ONCE fails
 * one read only. WriteFile() collects the output and, as a successful call may,
 * resets the last error.
 *
 * Run:  ./h_qubes_io CASE      (one case per process)
 */
#include "winshim.h"

enum step_kind { STEP_DATA, STEP_ERROR, STEP_ERROR_ONCE, STEP_EOF };
struct step
{
    enum step_kind kind;
    const char *data;
    DWORD code;
};

static struct step g_steps[4];
static int g_step_count, g_step_pos;
static size_t g_step_offset;
static char g_output[4096];
static size_t g_output_length;
static int g_write_fails;

static BOOL ReadFile(HANDLE file, void *buffer, DWORD size, DWORD *read, void *overlapped)
{
    struct step *step;

    (void)file; (void)overlapped;
    *read = 0;
    if (g_step_pos >= g_step_count)
    {
        if (g_step_count > 0 && g_steps[g_step_count - 1].kind == STEP_ERROR)
        {
            SetLastError(g_steps[g_step_count - 1].code);
            return FALSE;
        }
        return TRUE;
    }

    step = &g_steps[g_step_pos];
    if (step->kind == STEP_ERROR || step->kind == STEP_ERROR_ONCE)
    {
        SetLastError(step->code);
        if (step->kind == STEP_ERROR_ONCE)
            g_step_pos++;
        return FALSE;
    }
    if (step->kind == STEP_EOF)
    {
        g_step_pos++;
        return TRUE;
    }

    size_t left = strlen(step->data) - g_step_offset;
    size_t n = left < size ? left : size;

    memcpy(buffer, step->data + g_step_offset, n);
    *read = (DWORD)n;
    g_step_offset += n;
    if (g_step_offset == strlen(step->data))
    {
        g_step_pos++;
        g_step_offset = 0;
    }
    return TRUE;
}

static BOOL WriteFile(HANDLE file, const void *buffer, DWORD size, DWORD *written, void *overlapped)
{
    (void)file; (void)overlapped;
    if (g_write_fails)
    {
        SetLastError(ERROR_ACCESS_DENIED);
        return FALSE;
    }
    memcpy(g_output + g_output_length, buffer, size);
    g_output_length += size;
    *written = size;
    SetLastError(ERROR_SUCCESS);
    return TRUE;
}

#pragma GCC diagnostic push
#pragma GCC diagnostic ignored "-Wsign-compare"
#include SRC_INC
#pragma GCC diagnostic pop

static void script(struct step a, struct step b)
{
    g_steps[0] = a;
    g_steps[1] = b;
    g_step_count = 2;
}

static void script3(struct step a, struct step b, struct step c)
{
    script(a, b);
    g_steps[2] = c;
    g_step_count = 3;
}

static int output_is(const char *text)
{
    return g_output_length == strlen(text) && memcmp(g_output, text, g_output_length) == 0;
}

static int case_read_error_after_data(void)
{
    BOOL result;

    script((struct step){ STEP_DATA, "hello", 0 }, (struct step){ STEP_ERROR, NULL, ERROR_READ_FAULT });
    result = QioCopyUntilEof((HANDLE)1, (HANDLE)2);

    CHECK(output_is("hello"), "the data before the error is written");
    CHECK(!result, "a read error in the middle of the copy is reported");
    return harness_finish();
}

/* A failed read, and then the other end closes the pipe: the end of the data may not hide the error. */
static int case_read_error_then_broken_pipe(void)
{
    BOOL result;

    script3((struct step){ STEP_DATA, "hello", 0 }, (struct step){ STEP_ERROR_ONCE, NULL, ERROR_READ_FAULT },
        (struct step){ STEP_ERROR, NULL, ERROR_BROKEN_PIPE });
    result = QioCopyUntilEof((HANDLE)1, (HANDLE)2);

    CHECK(output_is("hello"), "the data before the error is written");
    CHECK(!result, "a read error that the end of the data follows is reported");
    CHECK(GetLastError() == ERROR_READ_FAULT, "the error of the read is the last error");
    return harness_finish();
}

static int case_read_error_at_once(void)
{
    BOOL result;

    script((struct step){ STEP_ERROR, NULL, ERROR_READ_FAULT }, (struct step){ STEP_EOF, NULL, 0 });
    result = QioCopyUntilEof((HANDLE)1, (HANDLE)2);

    CHECK(!result, "a read error before any data is reported");
    return harness_finish();
}

static int case_broken_pipe_is_the_end(void)
{
    BOOL result;

    script((struct step){ STEP_DATA, "hello", 0 }, (struct step){ STEP_ERROR, NULL, ERROR_BROKEN_PIPE });
    result = QioCopyUntilEof((HANDLE)1, (HANDLE)2);

    CHECK(output_is("hello"), "the data before the end is written");
    CHECK(result, "a closed pipe is the end of the data");
    return harness_finish();
}

static int case_handle_eof_is_the_end(void)
{
    BOOL result;

    script((struct step){ STEP_DATA, "hello", 0 }, (struct step){ STEP_ERROR, NULL, ERROR_HANDLE_EOF });
    result = QioCopyUntilEof((HANDLE)1, (HANDLE)2);

    CHECK(output_is("hello") && result, "ERROR_HANDLE_EOF is the end of the data");
    return harness_finish();
}

static int case_zero_read_is_the_end(void)
{
    BOOL result;

    script((struct step){ STEP_DATA, "hello", 0 }, (struct step){ STEP_EOF, NULL, 0 });
    result = QioCopyUntilEof((HANDLE)1, (HANDLE)2);

    CHECK(output_is("hello") && result, "a read of 0 bytes is the end of the data");
    return harness_finish();
}

static int case_write_failure(void)
{
    BOOL result;

    g_write_fails = 1;
    script((struct step){ STEP_DATA, "hello", 0 }, (struct step){ STEP_EOF, NULL, 0 });
    result = QioCopyUntilEof((HANDLE)1, (HANDLE)2);

    CHECK(!result, "a write error is reported");
    return harness_finish();
}

int main(int argc, char **argv)
{
    static const struct
    {
        const char *name;
        int (*run)(void);
    } cases[] = {
        { "read_error_after_data", case_read_error_after_data },
        { "read_error_at_once", case_read_error_at_once },
        { "read_error_then_broken_pipe", case_read_error_then_broken_pipe },
        { "broken_pipe_is_the_end", case_broken_pipe_is_the_end },
        { "handle_eof_is_the_end", case_handle_eof_is_the_end },
        { "zero_read_is_the_end", case_zero_read_is_the_end },
        { "write_failure", case_write_failure },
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

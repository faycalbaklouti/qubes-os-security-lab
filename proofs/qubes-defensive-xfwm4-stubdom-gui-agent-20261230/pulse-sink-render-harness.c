/*
 * Includes the real pulse/module-vchan-sink.c and calls process_sink_render()
 * with a scripted vchan and a scripted pa_sink_render(). Everything else of
 * PulseAudio stays unresolved because it is never reached.
 * Exits with the number of wrong results.
 */
#include "module-vchan-sink.c"

static int space;
static int render_calls;
static size_t render_length;
static int written;
static char block[1];

void pa_sink_render(pa_sink *s, size_t length, pa_memchunk *result)
{
    (void) s;
    render_calls++;
    render_length = length;
    result->memblock = (pa_memblock *) block;
    result->index = 0;
    result->length = 64;
}

void *pa_memblock_acquire(pa_memblock *b) { return b; }
void pa_memblock_release(pa_memblock *b) { (void) b; }
void pa_memblock_unref(pa_memblock *b) { (void) b; }
pa_memchunk *pa_memchunk_reset(pa_memchunk *c) { memset(c, 0, sizeof(*c)); return c; }

int libvchan_buffer_space(libvchan_t *ctrl) { (void) ctrl; return space; }
int libvchan_fd_for_select(libvchan_t *ctrl) { (void) ctrl; return 0; }
int libvchan_write(libvchan_t *ctrl, const void *data, size_t size)
{
    (void) ctrl;
    (void) data;
    written += size;
    return size;
}

static int failures;

static void check(const char *name, int space_value, int want_calls, int want_written)
{
    struct userdata u;
    int ret;

    memset(&u, 0, sizeof(u));
    space = space_value;
    render_calls = 0;
    written = 0;
    ret = process_sink_render(&u);
    if (ret == 0 && render_calls == want_calls && written == want_written) {
        printf("ok   %-34s render calls %d, written %d\n", name, render_calls, written);
    } else {
        failures++;
        printf("FAIL %-34s returned %d, render calls %d (length %zu), written %d\n",
               name, ret, render_calls, render_length, written);
    }
}

int main(void)
{
    int fds[2];

    setvbuf(stdout, NULL, _IONBF, 0);
    if (pipe(fds))
        return 99;
    dup2(fds[0], 0);
    check("vchan failed (negative space)", -1, 0, 0);
    check("vchan full (no space)", 0, 0, 0);
    check("space for 100 bytes", 100, 1, 64);
    printf("%d wrong result(s)\n", failures);
    return failures;
}

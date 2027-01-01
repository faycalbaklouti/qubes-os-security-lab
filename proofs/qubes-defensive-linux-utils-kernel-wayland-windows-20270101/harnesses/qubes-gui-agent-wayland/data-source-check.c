/*
 * Checks for cbits/qubes_data_source.c, the clipboard data source of the
 * compositor. The source file is compiled together with this program, and the
 * wlroots headers are replaced by the small stand-ins in shim/. libwayland is
 * the real one: the compositor's writer callback runs in a real event loop.
 */
#ifndef _GNU_SOURCE
#define _GNU_SOURCE
#endif
#include <errno.h>
#include <stdio.h>
#include <fcntl.h>
#include <string.h>
#include <sys/wait.h>
#include <unistd.h>

#include "qubes_data_source.c"

const char *__asan_default_options(void);
const char *__asan_default_options(void) { return "detect_leaks=0"; }

void wlr_data_source_init(struct wlr_data_source *source, const struct wlr_data_source_impl *impl)
{
    source->impl = impl;
    wl_array_init(&source->mime_types);
}

void wlr_data_source_destroy(struct wlr_data_source *source)
{
    wl_array_release(&source->mime_types);
}

/* Offers `len` bytes of clipboard data to a client and returns what the client
 * reads from its end of the pipe, or -1 if the client never sees the end of
 * the data. */
static ssize_t paste(const char *data, uint32_t len, char *out, size_t out_size)
{
    struct wl_display *display = wl_display_create();
    struct qubes_data_source *source = qubes_data_source_create(display, len, (const uint8_t *)data);
    int fds[2];
    if (!display || !source || pipe2(fds, O_CLOEXEC) != 0)
        _exit(2);
    source->inner.impl->send(&source->inner, "text/plain", fds[1]);
    /* When the source has written everything it closes the write end, so the
     * client reads end-of-file. */
    ssize_t total = 0, n;
    fcntl(fds[0], F_SETFL, O_NONBLOCK);
    while ((n = read(fds[0], out + total, out_size - (size_t)total)) > 0)
        total += n;
    if (n < 0) {
        total = -1; /* EAGAIN: the write end was left open */
    }
    source->inner.impl->destroy(&source->inner);
    wl_display_destroy(display);
    close(fds[0]);
    return total;
}

static int case_paste_text(void)
{
    char out[64];
    ssize_t n = paste("hello", 5, out, sizeof(out));
    return n == 5 && memcmp(out, "hello", 5) == 0;
}

static int case_paste_empty(void)
{
    char out[64];
    return paste("", 0, out, sizeof(out)) == 0;
}

struct test_case {
    const char *name;
    int (*run)(void);
};

static const struct test_case cases[] = {
    { "keep-paste-of-text-delivers-it", case_paste_text },
    { "fix-paste-of-empty-clipboard-ends-the-stream", case_paste_empty },
};

int main(void)
{
    int failed = 0;
    for (size_t i = 0; i < sizeof(cases) / sizeof(cases[0]); i++) {
        fflush(stdout);
        pid_t pid = fork();
        if (pid < 0)
            return 2;
        if (pid == 0) {
            int null = open("/dev/null", O_WRONLY);
            dup2(null, STDERR_FILENO);
            _exit(cases[i].run() ? 0 : 1);
        }
        int status;
        if (waitpid(pid, &status, 0) != pid)
            return 2;
        if (WIFEXITED(status) && WEXITSTATUS(status) == 2) {
            fprintf(stderr, "SETUP ERROR: the check could not start\n");
            return 2;
        }
        if (WIFEXITED(status) && WEXITSTATUS(status) == 2) {
            fprintf(stderr, "SETUP ERROR: the check could not start\n");
            return 2;
        }
        int pass = WIFEXITED(status) && WEXITSTATUS(status) == 0;
        printf("CASE %s %s\n", cases[i].name, pass ? "PASS" : "FAIL");
        failed |= !pass;
    }
    return failed;
}

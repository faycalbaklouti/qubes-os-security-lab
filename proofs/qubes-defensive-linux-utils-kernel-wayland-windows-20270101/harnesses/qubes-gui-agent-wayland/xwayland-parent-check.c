/*
 * Check for qubes_xwayland_surface_set_parent() in cbits/qubes_xwayland.c.
 * The function is extracted from the real file (see extract_function.py) and
 * compiled against the small stand-in types below, because the real types
 * come from wlroots.
 */
#include <fcntl.h>
#include <stdio.h>
#include <string.h>
#include <sys/wait.h>
#include <unistd.h>

#include <wayland-server-core.h>

#include "common.h"

struct wlr_box {
    int x, y, width, height;
};

struct wlr_xwayland_surface {
    int16_t x, y;
    uint16_t width, height;
    struct wlr_xwayland_surface *parent;
    void *data;
};

struct qubes_output {
    uint32_t magic;
};

struct qubes_xwayland_view {
    struct qubes_output output;
    struct wlr_xwayland_surface *xwayland_surface;
    struct wl_listener set_parent;
};

enum wlr_log_importance { WLR_SILENT, WLR_ERROR, WLR_INFO, WLR_DEBUG };
#define wlr_log(verbosity, fmt, ...) ((void)(verbosity))

static int configure_calls;
static struct wlr_box last_box;

static bool qubes_output_configure(struct qubes_output *output, struct wlr_box box)
{
    (void)output;
    configure_calls++;
    last_box = box;
    return true;
}

#include XWAYLAND_FUNCTION

const char *__asan_default_options(void);
const char *__asan_default_options(void) { return "detect_leaks=0"; }

static void set_parent_event(struct wlr_xwayland_surface *parent)
{
    struct wlr_xwayland_surface surface = { .x = 5, .y = 6, .width = 100, .height = 50, .parent = parent };
    struct qubes_xwayland_view view = { .xwayland_surface = &surface };
    view.output.magic = QUBES_XWAYLAND_MAGIC;
    view.set_parent.notify = qubes_xwayland_surface_set_parent;
    surface.data = &view;
    view.set_parent.notify(&view.set_parent, &surface);
}

static int case_parent_set(void)
{
    struct qubes_xwayland_view parent_view = { 0 };
    struct wlr_xwayland_surface parent = { .x = 1, .y = 2, .width = 300, .height = 200, .data = &parent_view };
    set_parent_event(&parent);
    return configure_calls == 1 && last_box.x == 5 && last_box.y == 6 && last_box.width == 100 &&
           last_box.height == 50;
}

static int case_parent_cleared(void)
{
    set_parent_event(NULL);
    return configure_calls == 0;
}

struct test_case {
    const char *name;
    int (*run)(void);
};

static const struct test_case cases[] = {
    { "keep-setting-a-parent-configures-the-output", case_parent_set },
    { "fix-clearing-the-parent-does-not-crash", case_parent_cleared },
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
        int pass = WIFEXITED(status) && WEXITSTATUS(status) == 0;
        printf("CASE %s %s\n", cases[i].name, pass ? "PASS" : "FAIL");
        failed |= !pass;
    }
    return failed;
}

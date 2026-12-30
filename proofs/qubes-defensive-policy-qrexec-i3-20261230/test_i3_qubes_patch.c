/* Checks the Qubes i3 patch: _QUBES_LABEL reads and floating window placement.
 *
 * The functions under test are cut out of an i3 4.25.1 tree that has the
 * Qubes patch applied, so the test runs the code the patch ships. i3 itself
 * needs libraries that are not needed here, so it is not built.
 *
 *   I3=path/to/patched/i3-4.25.1
 *   sed -n '/QUBE_DOM0 = 0,/,/^#define QUBE_NUM_LABELS/p' $I3/include/data.h > qube_label.inc
 *   sed -n '/^void window_update_qubes_label/,/^}/p' $I3/src/window.c > label_func.inc
 *   sed -n '/^Rect qubes_keep_on_workspace/,/^}/p' $I3/src/floating.c > clamp_func.inc
 *   sed -n '/Keep the title bar and the coloured border/,/^    }$/p' $I3/src/floating.c > enable_func.inc
 *   gcc -std=gnu11 -Wall -Wextra -Werror -O1 -g -fsanitize=address,undefined \
 *       -fno-sanitize-recover=undefined -I. \
 *       -DHAVE_CLAMP=$(test -s clamp_func.inc && echo 1 || echo 0) \
 *       -DHAVE_ENABLE_CLAMP=$(test -s enable_func.inc && echo 1 || echo 0) \
 *       test_i3_qubes_patch.c -lxcb -o test_i3_qubes_patch
 *
 * enable_func.inc is the part of floating_enable() that places a new floating
 * window, which runs when a window is mapped without a configure request.
 */
#include <stdbool.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/wait.h>
#include <unistd.h>
#include <xcb/xcb.h>

typedef enum {
#include "qube_label.inc"

typedef struct Rect {
    int32_t x;
    int32_t y;
    uint32_t width;
    uint32_t height;
} Rect;

typedef struct i3Window {
    int qubes_label;
} i3Window;

#if HAVE_ENABLE_CLAMP
/* the parts of i3's Con that floating_enable() uses to place a window */
typedef struct Con {
    Rect rect;
    struct Con *parent;
    bool internal;
} Con;

static bool con_is_internal(Con *con) {
    return con->internal;
}
#endif

#define FREE(pointer)   \
    do {                \
        free(pointer);  \
        pointer = NULL; \
    } while (0)

#if HAVE_CLAMP
/* as in i3's util.c, used by the clamp function */
static int min(int a, int b) {
    return a < b ? a : b;
}

static int max(int a, int b) {
    return a > b ? a : b;
}
#endif

static void run_assignments(i3Window *win) {
    (void)win;
}

#include "label_func.inc"

#if HAVE_CLAMP
#include "clamp_func.inc"
#endif

static xcb_get_property_reply_t *make_reply(uint8_t format, uint32_t items,
                                            const void *bytes) {
    size_t len = (size_t)items * (format / 8);
    xcb_get_property_reply_t *reply = calloc(1, sizeof(*reply) + len);
    if (!reply)
        abort();
    reply->format = format;
    reply->value_len = items;
    memcpy(xcb_get_property_value(reply), bytes, len);
    return reply;
}

static int label_from(uint8_t format, uint32_t items, const void *bytes) {
    i3Window win = { .qubes_label = -1 };
    window_update_qubes_label(&win, make_reply(format, items, bytes), true);
    return win.qubes_label;
}

static int one_byte_label_is_red(void) {
    uint8_t one = 1;
    int label = label_from(8, 1, &one);
    if (label != QUBE_RED) {
        printf("one byte label became %d, expected red %d\n", label, QUBE_RED);
        return 1;
    }
    return 0;
}

static int out_of_range_label_is_red(void) {
    uint32_t values[] = { QUBE_NUM_LABELS, 100, 0xffffffffu };
    for (size_t i = 0; i < sizeof(values) / sizeof(values[0]); i++) {
        int label = label_from(32, 1, &values[i]);
        if (label != QUBE_RED) {
            printf("label %u became %d, expected red %d\n", values[i], label,
                   QUBE_RED);
            return 1;
        }
    }
    return 0;
}

static int valid_labels_are_kept(void) {
    for (uint32_t value = 0; value < QUBE_NUM_LABELS; value++) {
        int label = label_from(32, 1, &value);
        if (label != (int)value) {
            printf("label %u became %d\n", value, label);
            return 1;
        }
    }
    i3Window win = { .qubes_label = -1 };
    window_update_qubes_label(&win, NULL, true);
    if (win.qubes_label != QUBE_DOM0) {
        printf("window without a label became %d, expected dom0\n",
               win.qubes_label);
        return 1;
    }
    return 0;
}

#if HAVE_CLAMP
static int inside(Rect rect, Rect area) {
    return rect.x >= area.x && rect.y >= area.y &&
           rect.x + (int)rect.width <= area.x + (int)area.width &&
           rect.y + (int)rect.height <= area.y + (int)area.height;
}

static int request_over_the_bar_is_kept_on_workspace(void) {
    /* 1920x1080 output with a 20 pixel bar at the bottom */
    Rect workspace = { 0, 0, 1920, 1060 };
    /* a client asks for the whole output, its title bar above the screen */
    Rect asked = { 0, -19, 1920, 1099 };
    Rect got = qubes_keep_on_workspace(asked, workspace);
    if (!inside(got, workspace)) {
        printf("window at %d,%d size %ux%u leaves the workspace\n", got.x,
               got.y, got.width, got.height);
        return 1;
    }
    return 0;
}

static int window_on_the_workspace_is_not_moved(void) {
    Rect workspace = { 0, 0, 1920, 1060 };
    Rect asked = { 100, 200, 800, 600 };
    Rect got = qubes_keep_on_workspace(asked, workspace);
    if (memcmp(&got, &asked, sizeof(got)) != 0) {
        printf("window moved to %d,%d size %ux%u\n", got.x, got.y, got.width,
               got.height);
        return 1;
    }
    return 0;
}

static int window_on_the_second_output_stays_there(void) {
    Rect workspace = { 1920, 0, 1280, 1000 };
    Rect asked = { 3000, 900, 400, 300 };
    Rect got = qubes_keep_on_workspace(asked, workspace);
    if (!inside(got, workspace)) {
        printf("window at %d,%d size %ux%u leaves the workspace\n", got.x,
               got.y, got.width, got.height);
        return 1;
    }
    return 0;
}

#if HAVE_ENABLE_CLAMP
/* runs the placement code of floating_enable() for a window of nc */
static Rect place_floating(Con *ws, Rect asked) {
    Con window = { .rect = asked };
    Con *nc = &window;
#include "enable_func.inc"
    return nc->rect;
}

static int new_window_over_the_bar_is_kept_on_workspace(void) {
    /* a client maps a dialog with its title bar above the screen, without
     * ever sending a configure request */
    Con ws = { .rect = { 0, 0, 1920, 1060 } };
    Rect asked = { 1, -22, 1920, 1102 };
    Rect got = place_floating(&ws, asked);
    if (!inside(got, ws.rect)) {
        printf("new window at %d,%d size %ux%u leaves the workspace\n", got.x,
               got.y, got.width, got.height);
        return 1;
    }
    return 0;
}

static int new_window_on_a_workspace_without_size_uses_its_parent(void) {
    Con content = { .rect = { 0, 0, 1920, 1060 } };
    Con ws = { .parent = &content };
    Rect asked = { 1, -22, 1920, 1102 };
    Rect got = place_floating(&ws, asked);
    if (!inside(got, content.rect)) {
        printf("new window at %d,%d size %ux%u leaves the parent\n", got.x,
               got.y, got.width, got.height);
        return 1;
    }
    return 0;
}

static int new_window_on_the_workspace_is_not_moved(void) {
    Con ws = { .rect = { 0, 0, 1920, 1060 } };
    Rect asked = { 100, 200, 800, 600 };
    Rect got = place_floating(&ws, asked);
    if (memcmp(&got, &asked, sizeof(got)) != 0) {
        printf("new window moved to %d,%d size %ux%u\n", got.x, got.y,
               got.width, got.height);
        return 1;
    }
    return 0;
}

static int new_window_is_not_shrunk_to_nothing(void) {
    /* internal workspace, and a workspace and a parent that have no size */
    Con content = { 0 };
    Con scratch = { .rect = { 0, 0, 1920, 1060 }, .internal = true };
    Con unsized = { .parent = &content };
    Rect asked = { 1, -22, 800, 600 };
    Rect got = place_floating(&scratch, asked);
    if (memcmp(&got, &asked, sizeof(got)) != 0) {
        printf("window of an internal workspace moved to %d,%d\n", got.x,
               got.y);
        return 1;
    }
    got = place_floating(&unsized, asked);
    if (memcmp(&got, &asked, sizeof(got)) != 0) {
        printf("window on a workspace without size became %ux%u at %d,%d\n",
               got.width, got.height, got.x, got.y);
        return 1;
    }
    return 0;
}
#endif
#else
static int no_clamp(void) {
    printf("the tree has no qubes_keep_on_workspace(): a floating window "
           "can be placed with its title bar over the bar\n");
    return 1;
}
#endif

#if !(HAVE_CLAMP && HAVE_ENABLE_CLAMP)
static int no_enable_clamp(void) {
    printf("floating_enable() does not clamp a new floating window: it can be "
           "mapped with its title bar over the bar without a configure "
           "request\n");
    return 1;
}
#endif

/* runs one check in a child, so that a sanitizer abort fails only that check */
static int run(const char *name, int (*check)(void)) {
    fflush(stdout);
    pid_t pid = fork();
    if (pid < 0)
        abort();
    if (pid == 0)
        _exit(check());
    int status;
    waitpid(pid, &status, 0);
    if (WIFEXITED(status) && WEXITSTATUS(status) == 0) {
        printf("[ok]   %s\n", name);
        return 0;
    }
    printf("[FAIL] %s (%s %d)\n", name,
           WIFSIGNALED(status) ? "signal" : "exit",
           WIFSIGNALED(status) ? WTERMSIG(status) : WEXITSTATUS(status));
    return 1;
}

int main(void) {
    int failed = 0;
    failed += run("one byte _QUBES_LABEL is read without overrun",
                  one_byte_label_is_red);
    failed += run("out of range _QUBES_LABEL becomes red",
                  out_of_range_label_is_red);
    failed += run("valid and missing labels are unchanged", valid_labels_are_kept);
#if HAVE_CLAMP
    failed += run("request over the bar is kept on the workspace",
                  request_over_the_bar_is_kept_on_workspace);
    failed += run("window on the workspace is not moved",
                  window_on_the_workspace_is_not_moved);
    failed += run("window on the second output stays there",
                  window_on_the_second_output_stays_there);
#else
    failed += run("floating window is kept on the workspace", no_clamp);
#endif
#if HAVE_CLAMP && HAVE_ENABLE_CLAMP
    failed += run("new window over the bar is kept on the workspace",
                  new_window_over_the_bar_is_kept_on_workspace);
    failed += run("new window on a workspace without size uses its parent",
                  new_window_on_a_workspace_without_size_uses_its_parent);
    failed += run("new window on the workspace is not moved",
                  new_window_on_the_workspace_is_not_moved);
    failed += run("internal or unsized workspace leaves the window alone",
                  new_window_is_not_shrunk_to_nothing);
#else
    failed += run("floating_enable() keeps a new window on the workspace",
                  no_enable_clamp);
#endif
    printf(failed ? "%d check(s) failed\n" : "all checks passed\n", failed);
    return failed != 0;
}

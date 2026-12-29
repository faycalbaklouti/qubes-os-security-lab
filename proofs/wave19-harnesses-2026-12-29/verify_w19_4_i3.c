#include <assert.h>
#include <stdbool.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

typedef enum {
    QUBE_DOM0 = 0,
    QUBE_RED = 1,
    QUBE_ORANGE = 2,
    QUBE_YELLOW = 3,
    QUBE_GREEN = 4,
    QUBE_GRAY = 5,
    QUBE_BLUE = 6,
    QUBE_PURPLE = 7,
    QUBE_BLACK = 8,
} qube_label_t;

#define QUBE_NUM_LABELS 9

typedef enum {
    BS_NONE = 0,
    BS_PIXEL = 1,
    BS_NORMAL = 2,
} border_style_t;

typedef struct Rect {
    int32_t x;
    int32_t y;
    uint32_t width;
    uint32_t height;
} Rect;

typedef struct i3Window {
    char *qubes_vmname;
    int qubes_label;
} i3Window;

typedef struct Con {
    Rect rect;
    Rect deco_rect;
    border_style_t border_style;
    int current_border_width;
    int border_width;
    struct Con *parent;
    i3Window *window;
} Con;

typedef struct mock_xcb_prop_reply {
    uint8_t response_type;
    uint8_t format;
    uint16_t sequence;
    uint32_t length;
    uint32_t type;
    uint32_t bytes_after;
    uint32_t value_len;
    uint8_t pad0[12];
} mock_xcb_prop_reply_t;

static int mock_xcb_get_property_value_length(const mock_xcb_prop_reply_t *reply) {
    return (int)(reply->value_len * (reply->format / 8));
}

static void *mock_xcb_get_property_value(const mock_xcb_prop_reply_t *reply) {
    return (void *)(reply + 1);
}

static mock_xcb_prop_reply_t *alloc_prop_reply(uint8_t format, uint32_t nitems, const void *bytes) {
    size_t payload_len = (size_t)nitems * (format / 8);
    mock_xcb_prop_reply_t *reply = calloc(1, sizeof(mock_xcb_prop_reply_t) + payload_len);
    assert(reply != NULL);
    reply->format = format;
    reply->value_len = nitems;
    if (payload_len > 0 && bytes != NULL) {
        memcpy(reply + 1, bytes, payload_len);
    }
    return reply;
}

static int qubes_i3_border_width_from_style(border_style_t border_style, int border_width) {
    int original = (border_style == BS_NONE) ? 0 : border_width;
    return (original < 3 && border_style != BS_NONE) ? 3 : original;
}

static Rect i3_con_border_style_rect(const Con *con) {
    int bw = qubes_i3_border_width_from_style(con->border_style, con->current_border_width);
    if (con->border_style == BS_NORMAL) {
        return (Rect){
            .x = bw,
            .y = 0,
            .width = (uint32_t)(-(2 * bw)),
            .height = (uint32_t)(-(bw)),
        };
    }
    return (Rect){0, 0, 0, 0};
}

static Rect i3_handle_configure_request_floating(
    const Con *con,
    int16_t ev_x,
    int16_t ev_y,
    uint16_t ev_w,
    uint16_t ev_h
) {
    Rect bsr = i3_con_border_style_rect(con);
    Rect newrect = con->parent->rect;
    newrect.x = ev_x + (-1) * bsr.x;
    newrect.y = ev_y + (-1) * bsr.y;
    newrect.width = (uint32_t)((int32_t)ev_w + (-1) * (int32_t)bsr.width + con->border_width * 2);
    newrect.height = (uint32_t)((int32_t)ev_h + (-1) * (int32_t)bsr.height + con->border_width * 2);
    return newrect;
}

static bool i3_output_containing_rect(Rect output, Rect newrect) {
    int32_t lx = (output.x > newrect.x) ? output.x : newrect.x;
    int32_t ty = (output.y > newrect.y) ? output.y : newrect.y;
    int32_t rx_out = output.x + (int32_t)output.width;
    int32_t rx_new = newrect.x + (int32_t)newrect.width;
    int32_t rx = (rx_out < rx_new) ? rx_out : rx_new;
    int32_t by_out = output.y + (int32_t)output.height;
    int32_t by_new = newrect.y + (int32_t)newrect.height;
    int32_t by = (by_out < by_new) ? by_out : by_new;
    return (lx < rx) && (ty < by);
}

static void patched_window_update_qubes_label(i3Window *win, mock_xcb_prop_reply_t *prop) {
    if (prop == NULL || mock_xcb_get_property_value_length(prop) == 0) {
        win->qubes_label = 0;
        free(prop);
        return;
    }
    win->qubes_label = *(int *)mock_xcb_get_property_value(prop);
    free(prop);
}

static qube_label_t patched_select_qubes_label(const i3Window *win) {
    qube_label_t label = QUBE_DOM0;
    if (win != NULL) {
        if (win->qubes_label >= 0 && win->qubes_label < QUBE_NUM_LABELS) {
            label = (qube_label_t)win->qubes_label;
        }
    }
    return label;
}

static void fixed_window_update_qubes_label(i3Window *win, mock_xcb_prop_reply_t *prop) {
    if (prop == NULL || (size_t)mock_xcb_get_property_value_length(prop) < sizeof(uint32_t)) {
        win->qubes_label = QUBE_RED;
        free(prop);
        return;
    }
    uint32_t raw = 0;
    memcpy(&raw, mock_xcb_get_property_value(prop), sizeof(uint32_t));
    win->qubes_label = (raw < QUBE_NUM_LABELS) ? (int)raw : QUBE_RED;
    free(prop);
}

static qube_label_t fixed_select_qubes_label(const i3Window *win) {
    if (win != NULL && win->qubes_label >= 0 && win->qubes_label < QUBE_NUM_LABELS) {
        return (qube_label_t)win->qubes_label;
    }
    return QUBE_RED;
}

int main(int argc, char **argv) {
    if (argc == 2 && strcmp(argv[1], "--asan-short-prop") == 0) {
        i3Window win = {0};
        uint8_t one_byte = 1;
        mock_xcb_prop_reply_t *short_prop = alloc_prop_reply(8, 1, &one_byte);
        patched_window_update_qubes_label(&win, short_prop);
        printf("unexpectedly survived short prop: %d\n", win.qubes_label);
        return 0;
    }

    Rect monitor = {.x = 0, .y = 0, .width = 1920, .height = 1080};
    int32_t deco_h = 19;
    Con floatingcon = {.rect = {100, 100, 800, 600}};
    i3Window guest_win = {.qubes_vmname = "untrusted", .qubes_label = QUBE_RED};
    Con leaf = {
        .rect = {100, 100, 800, 600},
        .deco_rect = {0, 0, 800, (uint32_t)deco_h},
        .border_style = BS_NORMAL,
        .current_border_width = 2,
        .border_width = 0,
        .parent = &floatingcon,
        .window = &guest_win,
    };

    Rect newrect = i3_handle_configure_request_floating(
        &leaf, 0, (int16_t)(-deco_h), 1920, (uint16_t)(1080 + deco_h)
    );
    bool accepted = i3_output_containing_rect(monitor, newrect);
    assert(accepted == true);

    int32_t title_top = newrect.y;
    int32_t title_bottom = newrect.y + deco_h;
    int32_t client_x = newrect.x + 3;
    int32_t client_y = newrect.y + deco_h;
    int32_t client_w = (int32_t)newrect.width - 6;
    int32_t client_h = (int32_t)newrect.height - deco_h - 3;

    assert(title_top == -19 && title_bottom == 0);
    assert(client_x == 0 && client_y == 0);
    assert(client_w == 1920 && client_h == 1080);
    printf("[PASS] Check 1: i3 floating ConfigureRequest accepted=%d, title_y=[%d,%d), client=(%d,%d %dx%d) covers 100%% of 1920x1080 with 0px titlebar/borders on screen\n",
           accepted, title_top, title_bottom, client_x, client_y, client_w, client_h);

    i3Window missing_label_win = {.qubes_vmname = NULL, .qubes_label = -1};
    patched_window_update_qubes_label(&missing_label_win, NULL);
    assert(patched_select_qubes_label(&missing_label_win) == QUBE_DOM0);

    uint32_t custom_label_9 = 9;
    mock_xcb_prop_reply_t *prop9 = alloc_prop_reply(32, 1, &custom_label_9);
    i3Window custom_label_win = {.qubes_vmname = "custom-vm", .qubes_label = -1};
    patched_window_update_qubes_label(&custom_label_win, prop9);
    assert(custom_label_win.qubes_label == 9);
    assert(patched_select_qubes_label(&custom_label_win) == QUBE_DOM0);

    i3Window fixed_win = {0};
    fixed_window_update_qubes_label(&fixed_win, NULL);
    assert(fixed_select_qubes_label(&fixed_win) == QUBE_RED);

    uint8_t one_byte = 1;
    fixed_window_update_qubes_label(&fixed_win, alloc_prop_reply(8, 1, &one_byte));
    assert(fixed_select_qubes_label(&fixed_win) == QUBE_RED);

    fixed_window_update_qubes_label(&fixed_win, alloc_prop_reply(32, 1, &custom_label_9));
    assert(fixed_select_qubes_label(&fixed_win) == QUBE_RED);

    printf("[PASS] Check 2: patched i3 fails open to QUBE_DOM0 (%d) on missing/custom>=9 _QUBES_LABEL; fixed version fails closed to QUBE_RED (%d) and bounds short replies\n",
           QUBE_DOM0, QUBE_RED);
    return 0;
}

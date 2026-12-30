/*
 * Checks the bytes that send_wmhints() of qubes-gui-agent-xen-hvm-stubdom
 * puts on the vchan. The function text is cut out of gui-agent-qemu/qubes-gui.c
 * by verify.sh and included below, so the test runs the real code.
 *
 * Before the call the stack is filled with a pattern. A message that was not
 * fully initialized then carries that pattern in its last four fields.
 *
 * Build: gcc -O0 -Wall -Wextra -Werror -fsanitize=address,undefined \
 *            -DSEND_WMHINTS_SRC='"send_wmhints.inc"' -I<dir with qubes-gui-protocol.h>
 */
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

#include <qubes-gui-protocol.h>

#define PMinSize (1L << 4)
#define PMaxSize (1L << 5)
#ifndef QUBES_MAIN_WINDOW
#define QUBES_MAIN_WINDOW 1
#endif

typedef struct DisplaySurface {
    int w;
    int h;
} DisplaySurface;

typedef struct QubesGuiState {
    DisplaySurface *surface;
    void *vchan;
} QubesGuiState;

static int surface_width(const DisplaySurface *s) { return s->w; }
static int surface_height(const DisplaySurface *s) { return s->h; }

#ifdef __SANITIZE_ADDRESS__
/* The fake stack of AddressSanitizer would hide the stale stack contents. */
const char *__asan_default_options(void)
{
    return "detect_stack_use_after_return=0";
}
#endif

static unsigned char wire[256];
static size_t wire_len;

static void capture(const void *hdr, size_t hdr_len, const void *msg,
                    size_t msg_len)
{
    wire_len = 0;
    memcpy(wire, hdr, hdr_len);
    memcpy(wire + hdr_len, msg, msg_len);
    wire_len = hdr_len + msg_len;
}

#define write_message(vchan, x, y)                                      \
    do {                                                                \
        (void)(vchan);                                                  \
        x.untrusted_len = sizeof(y);                                    \
        capture(&x, sizeof(x), &y, sizeof(y));                          \
    } while (0)

#include SEND_WMHINTS_SRC

/* No redzones in this frame, so the pattern covers the whole stack area below. */
__attribute__((noinline, no_sanitize_address))
static void poison_stack(unsigned char pattern)
{
    volatile unsigned char scratch[8192];
    memset((void *)scratch, pattern, sizeof(scratch));
}

static int check_pattern(unsigned char pattern)
{
    DisplaySurface surface = { .w = 800, .h = 600 };
    QubesGuiState qs = { .surface = &surface, .vchan = NULL };
    struct msg_window_hints sent;
    int leaked = 0;

    poison_stack(pattern);
    send_wmhints(&qs);

    if (wire_len != sizeof(struct msg_hdr) + sizeof(sent)) {
        printf("FAIL: wire length %zu, expected %zu\n", wire_len,
               sizeof(struct msg_hdr) + sizeof(sent));
        return 1;
    }
    memcpy(&sent, wire + sizeof(struct msg_hdr), sizeof(sent));

    if (sent.flags != (PMinSize | PMaxSize) || sent.min_width != 800 ||
        sent.min_height != 600 || sent.max_width != 800 ||
        sent.max_height != 600) {
        printf("FAIL: the sizes that should be sent changed\n");
        return 1;
    }
    if (sent.width_inc || sent.height_inc || sent.base_width ||
        sent.base_height)
        leaked = 1;
    printf("%s: stack pattern 0x%02x, width_inc=0x%08x height_inc=0x%08x "
           "base_width=0x%08x base_height=0x%08x\n",
           leaked ? "FAIL" : "PASS", pattern, sent.width_inc,
           sent.height_inc, sent.base_width, sent.base_height);
    return leaked;
}

int main(void)
{
    static const unsigned char patterns[] = { 0xca, 0xa5, 0xff, 0x5a };
    int failed = 0;

    if (sizeof(struct msg_window_hints) != 9 * sizeof(uint32_t)) {
        printf("FAIL: unexpected struct msg_window_hints size\n");
        return 2;
    }
    for (size_t i = 0; i < sizeof(patterns); i++)
        failed += check_pattern(patterns[i]);
    if (failed) {
        printf("FAIL: %d of %zu runs sent stack bytes to the GUI daemon\n",
               failed, sizeof(patterns));
        return 1;
    }
    printf("PASS: all window hints bytes sent are initialized\n");
    return 0;
}

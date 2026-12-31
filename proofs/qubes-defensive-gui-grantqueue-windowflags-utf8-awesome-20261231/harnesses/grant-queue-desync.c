/* Builds the real dump_window_grant_refs() of the qubes xorg input module
 * with stand-ins for the Xorg server types. A pixmap must be queued for
 * MSG_WINDOW_DUMP_ACK only when its dump is sent.
 *
 * Expected: base FAIL, fixed PASS. */
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <stdint.h>
#include <errno.h>
#include <assert.h>
#include <qubes-gui-protocol.h>
#include "harness.h"

#define X_ERROR 0
typedef struct _Pixmap {
    struct { unsigned width, height, bitsPerPixel; } drawable;
} *PixmapPtr;
typedef struct _Window *WindowPtr;
typedef struct _Screen {
    PixmapPtr (*GetWindowPixmap)(WindowPtr);
} *ScreenPtr;
struct _Window {
    int realized;
    struct { ScreenPtr pScreen; } drawable;
};
struct xf86_qubes_pixmap {
    size_t pages;
    uint32_t *refs;
    uint8_t *data;
    uint32_t refcount;
};

static struct _Pixmap harness_pixmap;
static struct _Screen harness_screen;
static struct _Window harness_window;
static struct xf86_qubes_pixmap harness_priv;
static WindowPtr found_window;
static int queued;
static int writes;
static size_t first_write;
static size_t written_bytes;

static void xf86Msg(int type, const char *fmt, ...)
{
    (void) type; (void) fmt;
}

static WindowPtr id2winptr(unsigned int xid)
{
    (void) xid;
    return found_window;
}

static PixmapPtr get_window_pixmap(WindowPtr w)
{
    (void) w;
    return &harness_pixmap;
}

static struct xf86_qubes_pixmap *xf86_qubes_pixmap_get_private(PixmapPtr p)
{
    (void) p;
    return &harness_priv;
}

static void xf86_qubes_pixmap_add_to_list(struct xf86_qubes_pixmap *priv)
{
    priv->refcount++;
    queued++;
}

static int write_exact(int fd, const void *data, size_t size)
{
    (void) fd;
    if (writes++ == 0)
        memcpy(&first_write, data, sizeof(first_write));
    written_bytes += size;
    return 0;
}

#include "dump_window_grant_refs.inc"

static void setup(unsigned width, unsigned height, size_t pages)
{
    harness_screen.GetWindowPixmap = get_window_pixmap;
    harness_window.realized = 1;
    harness_window.drawable.pScreen = &harness_screen;
    harness_pixmap.drawable.width = width;
    harness_pixmap.drawable.height = height;
    harness_pixmap.drawable.bitsPerPixel = 32;
    harness_priv.pages = pages;
    harness_priv.refs = calloc(pages ? pages : 1, sizeof(uint32_t));
    harness_priv.refcount = 0;
    found_window = &harness_window;
    queued = writes = 0;
    first_write = (size_t) -1;
    written_bytes = 0;
}

static void case_oversized_window(void)
{
    setup(MAX_WINDOW_WIDTH + 100, 100, 100);
    dump_window_grant_refs(1, 3);
    CHECK(first_write == 0, "error answer is %zu, expected 0", first_write);
    CHECK(queued == 0, "an unsent dump was queued for an acknowledgement");
}

static void case_too_many_pages(void)
{
    setup(800, 600, MAX_GRANT_REFS_COUNT + 1);
    dump_window_grant_refs(1, 3);
    CHECK(first_write == 0, "error answer is %zu, expected 0", first_write);
    CHECK(queued == 0, "an unsent dump was queued for an acknowledgement");
}

static void case_valid_window(void)
{
    setup(800, 600, 469);
    dump_window_grant_refs(1, 3);
    CHECK(first_write == MSG_WINDOW_DUMP_HDR_LEN + 469 * SIZEOF_GRANT_REF,
          "answer length is %zu", first_write);
    CHECK(queued == 1, "%d pixmaps queued, expected 1", queued);
    CHECK(writes == 3, "%d writes, expected length, header and references", writes);
}

static void case_window_not_realized(void)
{
    setup(800, 600, 4);
    harness_window.realized = 0;
    dump_window_grant_refs(1, 3);
    CHECK(first_write == 0 && queued == 0, "unrealized window was queued");
}

static void case_window_not_found(void)
{
    setup(800, 600, 4);
    found_window = NULL;
    dump_window_grant_refs(1, 3);
    CHECK(first_write == 0 && queued == 0, "missing window was queued");
}

int main(void)
{
    int failed = 0;

    failed |= run_case("oversized window is not queued", case_oversized_window);
    failed |= run_case("window with too many pages is not queued", case_too_many_pages);
    failed |= run_case("valid window is queued once and sent", case_valid_window);
    failed |= run_case("unrealized window is not queued", case_window_not_realized);
    failed |= run_case("missing window is not queued", case_window_not_found);
    return failed;
}

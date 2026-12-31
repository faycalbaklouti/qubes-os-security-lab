/*
 * Runs get_qubes_clipboard_image() of gui-daemon/xside.c. The function is cut
 * out of the tree under test by gui_daemon_clipboard.sh and included below. Everything they call is a
 * small stand-in that records what happened.
 */
#include <errno.h>
#include <stdbool.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/stat.h>
#include <unistd.h>

#include <qubes-gui-protocol.h>

#define QUBES_CLIPBOARD_FILENAME "clipboard.bin"
#define QUBES_CLIPBOARD_IMAGE_FILENAME QUBES_CLIPBOARD_FILENAME ".image"
#define PROTOCOL_VERSION_MAJOR UINT32_C(1)
#define PROTOCOL_VERSION_MINOR UINT32_C(9)
#define PROTOCOL_VERSION(x, y) ((x) << 16 | (y))

enum clipboard_data_type { CLIPBOARD_DATA_TEXT, CLIPBOARD_DATA_IMAGE };

#include "clipboard_metadata.h"

typedef struct {
    char vmname[32];
    uint32_t protocol_version;
    uint32_t last_copy_xevent_time;
    unsigned int clipboard_buffer_size;
    unsigned int clipboard_image_buffer_size;
} Ghandles;

static void clear_clipboard(struct clipboard_metadata *metadata)
{
    (void)metadata;
}

static void show_error_message(Ghandles *g, const char *msg)
{
    (void)g;
    fprintf(stderr, "error message: %s\n", msg);
}

#include "xside_functions.c"

static int failures;

static void check(bool ok, const char *what)
{
    printf("%s: %s\n", ok ? "ok" : "FAILED", what);
    if (!ok)
        failures++;
}

static void write_image_file(size_t bytes)
{
    FILE *file = fopen(QUBES_CLIPBOARD_IMAGE_FILENAME, "w");
    size_t i;

    if (!file)
        exit(2);
    for (i = 0; i < bytes; i++)
        fputc('p', file);
    fclose(file);
}

static int paste_image(unsigned int width, unsigned int height,
        unsigned int limit, size_t file_bytes)
{
    Ghandles g = {.clipboard_image_buffer_size = limit, .protocol_version = 9};
    char *data;
    int len;

    strcpy(g.vmname, "work");
    write_image_file(file_bytes);
    get_qubes_clipboard_image(&g, &data, &len, width, height, 1);
    free(data);
    return len;
}

int main(void)
{
    int len;

    /* a screenshot of two monitors is above the limit of the protocol */
    len = paste_image(5120, 1440, MAX_CLIPBOARD_IMAGE_BUFFER_SIZE,
            (size_t)5120 * 1440 * 4);
    check(len == 0, "5120x1440 image is not sent to the qube");

    /* 2147418113 * 2147549185 * 4 is 4 modulo 2^64 */
    len = paste_image(2147418113U, 2147549185U, MAX_CLIPBOARD_IMAGE_BUFFER_SIZE,
            4);
    check(len == 0, "image size that wraps around is not sent to the qube");

    /* gui-max-clipboard-image-size = 0 in the qube */
    len = paste_image(100, 100, 0, 100 * 100 * 4);
    check(len == 0, "image is not sent to a qube that allows no images");

    len = paste_image(100, 100, MAX_CLIPBOARD_IMAGE_BUFFER_SIZE, 100 * 100 * 4);
    check(len == 100 * 100 * 4, "100x100 image is sent");

    len = paste_image(4096, 4096, MAX_CLIPBOARD_IMAGE_BUFFER_SIZE,
            (size_t)4096 * 4096 * 4);
    check(len == 4096 * 4096 * 4, "4096x4096 image is sent");

    unlink(QUBES_CLIPBOARD_FILENAME);
    unlink(QUBES_CLIPBOARD_IMAGE_FILENAME);
    return failures ? 1 : 0;
}

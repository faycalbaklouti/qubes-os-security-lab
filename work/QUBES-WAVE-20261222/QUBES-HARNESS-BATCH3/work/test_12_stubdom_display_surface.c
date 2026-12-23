#include <assert.h>
#include <pixman.h>
#include <signal.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/wait.h>
#include <unistd.h>

#define XC_PAGE_SHIFT 12
#define XC_PAGE_SIZE (1U << XC_PAGE_SHIFT)
#define QEMU_ALLOCATED_FLAG 0x01
#define STUBDOM_MAX_GRANT_PAGES 26112U

typedef struct DisplaySurface {
    pixman_image_t *image;
    uint8_t flags;
    uint32_t *xen_refs;
} DisplaySurface;

static size_t g_shared_pages_active = 0;

static uint8_t *mock_xengntshr_share_pages(size_t pages, uint32_t *refs) {
    if (pages == 0 || g_shared_pages_active + pages > STUBDOM_MAX_GRANT_PAGES)
        return NULL;
    uint8_t *buf = calloc(pages, XC_PAGE_SIZE);
    if (!buf) return NULL;
    for (size_t i = 0; i < pages; i++) refs[i] = (uint32_t)(i + 1);
    g_shared_pages_active += pages;
    return buf;
}

static void mock_xengntshr_unshare(void *data, size_t pages) {
    if (g_shared_pages_active >= pages) g_shared_pages_active -= pages;
    free(data);
}

static uint8_t *qubesgui_alloc_surface_data(int width, int height, uint32_t **refs) {
    size_t pages = (((size_t)width * (size_t)height * 4) + XC_PAGE_SIZE - 1) >> XC_PAGE_SHIFT;
    *refs = calloc(pages, sizeof(uint32_t));
    if (*refs == NULL) return NULL;
    uint8_t *data = mock_xengntshr_share_pages(pages, *refs);
    if (data == NULL) {
        return NULL;
    }
    return data;
}

static void qubesgui_free_image_data(pixman_image_t *image, void *opaque) {
    (void)opaque;
    int width = pixman_image_get_width(image);
    int height = pixman_image_get_height(image);
    void *data = pixman_image_get_data(image);
    size_t pages = (((size_t)width * (size_t)height * 4) + XC_PAGE_SIZE - 1) >> XC_PAGE_SHIFT;
    mock_xengntshr_unshare(data, pages);
}

static DisplaySurface *r44_qemu_create_displaysurface_from(int width, int height,
                                                           pixman_format_code_t format,
                                                           int linesize, uint8_t *data) {
    DisplaySurface *surface = calloc(1, sizeof(*surface));
    assert(surface != NULL);
    if (data) {
        surface->image = pixman_image_create_bits(format, width, height, (void *)data, linesize);
    } else {
        data = qubesgui_alloc_surface_data(width, height, &surface->xen_refs);
        assert(data != NULL);
        surface->image = pixman_image_create_bits(format,
                                                  width, height,
                                                  (void *)data, linesize);
        pixman_image_set_destroy_function(surface->image,
                                          qubesgui_free_image_data,
                                          NULL);
        surface->flags = QEMU_ALLOCATED_FLAG;
    }
    return surface;
}

static void r44_qemu_free_displaysurface(DisplaySurface *surface) {
    if (!surface) return;
    if (surface->image) pixman_image_unref(surface->image);
    free(surface);
}

int main(int argc, char **argv) {
    const char *mode = argc > 1 ? argv[1] : "all";
    if (strcmp(mode, "leak") == 0) {
        for (int i = 0; i < 100; i++) {
            DisplaySurface *s = r44_qemu_create_displaysurface_from(1024, 768, PIXMAN_x8r8g8b8, 1024 * 4, NULL);
            r44_qemu_free_displaysurface(s);
        }
        printf("Created and freed 100 surfaces (1024x768, 768 pages -> 3072 B xen_refs each); exiting to trigger LSan\n");
        return 0;
    } else if (strcmp(mode, "abort") == 0) {
        printf("Requesting Bochs VBE 4bpp 16000x2097 (128 MiB = 32768 pages > 26112 stubdom cap)...\n");
        fflush(stdout);
        DisplaySurface *s = r44_qemu_create_displaysurface_from(16000, 2097, PIXMAN_x8r8g8b8, 16000 * 4, NULL);
        r44_qemu_free_displaysurface(s);
        return 0;
    } else if (strcmp(mode, "null_deref") == 0) {
        printf("Calling r44 path with unaligned linesize=1001 so real pixman_image_create_bits() returns NULL...\n");
        fflush(stdout);
        DisplaySurface *s = r44_qemu_create_displaysurface_from(250, 100, PIXMAN_x8r8g8b8, 1001, NULL);
        r44_qemu_free_displaysurface(s);
        return 0;
    }
    fprintf(stderr, "Usage: %s leak|abort|null_deref\n", argv[0]);
    return 2;
}

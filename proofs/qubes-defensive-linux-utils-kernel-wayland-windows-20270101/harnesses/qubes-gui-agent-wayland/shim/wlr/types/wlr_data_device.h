/* Stand-in for the part of the wlroots data device API that
 * qubes_data_source.c uses. The fields and callbacks have the names and
 * signatures of wlroots 0.16. */
#ifndef SHIM_WLR_TYPES_WLR_DATA_DEVICE_H
#define SHIM_WLR_TYPES_WLR_DATA_DEVICE_H
#include <stdint.h>
#include <wayland-server-core.h>

struct wlr_data_source;

struct wlr_data_source_impl {
    void (*send)(struct wlr_data_source *source, const char *mime_type, int32_t fd);
    void (*accept)(struct wlr_data_source *source, uint32_t serial, const char *mime_type);
    void (*destroy)(struct wlr_data_source *source);
};

struct wlr_data_source {
    const struct wlr_data_source_impl *impl;
    struct wl_array mime_types;
};

void wlr_data_source_init(struct wlr_data_source *source, const struct wlr_data_source_impl *impl);
void wlr_data_source_destroy(struct wlr_data_source *source);

#endif

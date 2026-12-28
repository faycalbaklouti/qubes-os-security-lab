#include <libxl.h>
#include <libxl_event.h>

void h_osevent_register(libxl_ctx *ctx, const libxl_osevent_hooks *hooks, void *user);
void h_osevent_fire_fd(libxl_ctx *ctx, void *for_libxl, int fd, short events, short revents);
void h_osevent_fire_timeout(libxl_ctx *ctx, void *for_libxl);
int h_device_pci_add(libxl_ctx *ctx, uint32_t domid, libxl_device_pci *pci,
                     const libxl_asyncop_how *ao_how);

void h_osevent_register(libxl_ctx *ctx, const libxl_osevent_hooks *hooks, void *user)
{
    libxl_osevent_register_hooks(ctx, hooks, user);
}

void h_osevent_fire_fd(libxl_ctx *ctx, void *for_libxl, int fd, short events, short revents)
{
    libxl_osevent_occurred_fd(ctx, for_libxl, fd, events, revents);
}

void h_osevent_fire_timeout(libxl_ctx *ctx, void *for_libxl)
{
    libxl_osevent_occurred_timeout(ctx, for_libxl);
}

int h_device_pci_add(libxl_ctx *ctx, uint32_t domid, libxl_device_pci *pci,
                     const libxl_asyncop_how *ao_how)
{
    return libxl_device_pci_add(ctx, domid, pci, ao_how);
}

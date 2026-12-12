#include <config.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

/* Include the exact unmodified driver translation unit under test */
#include "libxl_driver.c"

static int mock_pci_remove_rc = -1;
static int mock_usbctrl_remove_rc = -1;
static int mock_usbdev_list_count = 0;
static int mock_usbdev_remove_rc = -1;

int __wrap_libxl_device_pci_remove(libxl_ctx *ctx G_GNUC_UNUSED,
                                   uint32_t domid G_GNUC_UNUSED,
                                   libxl_device_pci *pci G_GNUC_UNUSED,
                                   const libxl_asyncop_how *ao_how G_GNUC_UNUSED)
{
    return mock_pci_remove_rc;
}

int __wrap_libxl_device_usbctrl_remove(libxl_ctx *ctx G_GNUC_UNUSED,
                                       uint32_t domid G_GNUC_UNUSED,
                                       libxl_device_usbctrl *usbctrl G_GNUC_UNUSED,
                                       const libxl_asyncop_how *ao_how G_GNUC_UNUSED)
{
    return mock_usbctrl_remove_rc;
}

libxl_device_usbdev *
__wrap_libxl_device_usbdev_list(libxl_ctx *ctx G_GNUC_UNUSED,
                                uint32_t domid G_GNUC_UNUSED,
                                int *num)
{
    if (mock_usbdev_list_count <= 0) {
        *num = 0;
        return NULL;
    }
    libxl_device_usbdev *devs = calloc(1, sizeof(*devs));
    libxl_device_usbdev_init(&devs[0]);
    devs[0].type = LIBXL_USBDEV_TYPE_HOSTDEV;
    devs[0].u.hostdev.hostbus = 1;
    devs[0].u.hostdev.hostaddr = 2;
    *num = 1;
    return devs;
}

void
__wrap_libxl_device_usbdev_list_free(libxl_device_usbdev *list, int nr G_GNUC_UNUSED)
{
    free(list);
}

int __wrap_libxl_device_usbdev_remove(libxl_ctx *ctx G_GNUC_UNUSED,
                                      uint32_t domid G_GNUC_UNUSED,
                                      libxl_device_usbdev *usbdev G_GNUC_UNUSED,
                                      const libxl_asyncop_how *ao_how G_GNUC_UNUSED)
{
    return mock_usbdev_remove_rc;
}

void __wrap_virHostdevReAttachPCIDevices(virHostdevManager *mgr G_GNUC_UNUSED,
                                         const char *drv_name G_GNUC_UNUSED,
                                         const char *dom_name G_GNUC_UNUSED,
                                         virDomainHostdevDef **hostdevs G_GNUC_UNUSED,
                                         int nhostdevs G_GNUC_UNUSED)
{
}

void __wrap_virHostdevReAttachUSBDevices(virHostdevManager *mgr G_GNUC_UNUSED,
                                         const char *drv_name G_GNUC_UNUSED,
                                         const char *dom_name G_GNUC_UNUSED,
                                         virDomainHostdevDef **hostdevs G_GNUC_UNUSED,
                                         int nhostdevs G_GNUC_UNUSED)
{
}

static virDomainHostdevDef *
make_pci_hostdev(unsigned int bus, unsigned int slot, unsigned int func, bool with_guest_addr)
{
    virDomainHostdevDef *h = virDomainHostdevDefNew();
    h->mode = VIR_DOMAIN_HOSTDEV_MODE_SUBSYS;
    h->source.subsys.type = VIR_DOMAIN_HOSTDEV_SUBSYS_TYPE_PCI;
    h->source.subsys.u.pci.addr.domain = 0;
    h->source.subsys.u.pci.addr.bus = bus;
    h->source.subsys.u.pci.addr.slot = slot;
    h->source.subsys.u.pci.addr.function = func;
    if (with_guest_addr) {
        h->info->type = VIR_DOMAIN_DEVICE_ADDRESS_TYPE_PCI;
        h->info->addr.pci.domain = 0;
        h->info->addr.pci.bus = 0;
        h->info->addr.pci.slot = slot;
        h->info->addr.pci.function = func;
    }
    return h;
}

static virDomainHostdevDef *
make_usb_hostdev(unsigned int bus, unsigned int device)
{
    virDomainHostdevDef *h = virDomainHostdevDefNew();
    h->mode = VIR_DOMAIN_HOSTDEV_MODE_SUBSYS;
    h->source.subsys.type = VIR_DOMAIN_HOSTDEV_SUBSYS_TYPE_USB;
    h->source.subsys.u.usb.bus = bus;
    h->source.subsys.u.usb.device = device;
    return h;
}

static virDomainControllerDef *
make_usb_ctrl(int idx)
{
    virDomainControllerDef *c = virDomainControllerDefNew(VIR_DOMAIN_CONTROLLER_TYPE_USB);
    c->idx = idx;
    c->model = VIR_DOMAIN_CONTROLLER_MODEL_USB_QUSB2;
    c->opts.usbopts.ports = 8;
    return c;
}

static libxlDriverPrivate *
setup_driver(void)
{
    libxlDriverPrivate *drv = g_new0(libxlDriverPrivate, 1);
    virMutexInit(&drv->lock);
    drv->config = libxlDriverConfigNew();
    drv->config->caps = virCapabilitiesNew(VIR_ARCH_X86_64, false, false);
    drv->xmlopt = libxlCreateXMLConf(drv);
    return drv;
}

static virDomainObj *
setup_vm(libxlDriverPrivate *drv)
{
    virDomainObj *vm = virDomainObjNew(drv->xmlopt);
    vm->def = virDomainDefNew(drv->xmlopt);
    vm->def->virtType = VIR_DOMAIN_VIRT_XEN;
    vm->def->os.type = VIR_DOMAIN_OSTYPE_HVM;
    vm->def->os.arch = VIR_ARCH_X86_64;
    vm->def->name = g_strdup("test-hvm");
    vm->def->id = 42;
    return vm;
}

static int
run_case(const char *name)
{
    libxlDriverPrivate *drv = setup_driver();
    virDomainObj *vm = setup_vm(drv);
    int rc = 0;

    printf("=== CASE: %s ===\n", name);
    fflush(stdout);

    if (STREQ(name, "pci-fail")) {
        virDomainHostdevDef *h = make_pci_hostdev(0, 0x1a, 0, true);
        virDomainHostdevDef *req = make_pci_hostdev(0, 0x1a, 0, false);
        VIR_APPEND_ELEMENT(vm->def->hostdevs, vm->def->nhostdevs, h);
        mock_pci_remove_rc = -1;

        rc = libxlDomainDetachHostPCIDevice(drv, vm, req);
        printf("detach rc=%d nhostdevs=%zu\n", rc, vm->def->nhostdevs);
        fflush(stdout);
        /* Access surviving vm->def->hostdevs[0] just like XMLDesc() / next detach */
        if (vm->def->nhostdevs == 1) {
            printf("hostdev[0] mode=%d bus=0x%x slot=0x%x func=%u\n",
                   vm->def->hostdevs[0]->mode,
                   vm->def->hostdevs[0]->source.subsys.u.pci.addr.bus,
                   vm->def->hostdevs[0]->source.subsys.u.pci.addr.slot,
                   vm->def->hostdevs[0]->source.subsys.u.pci.addr.function);
            fflush(stdout);
        }
        virDomainHostdevDefFree(req);
    } else if (STREQ(name, "pci-multifunc")) {
        virDomainHostdevDef *h0 = make_pci_hostdev(0, 0x02, 0, true);
        virDomainHostdevDef *h1 = make_pci_hostdev(0, 0x02, 1, true);
        virDomainHostdevDef *req = make_pci_hostdev(0, 0x02, 0, false);
        VIR_APPEND_ELEMENT(vm->def->hostdevs, vm->def->nhostdevs, h0);
        VIR_APPEND_ELEMENT(vm->def->hostdevs, vm->def->nhostdevs, h1);

        rc = libxlDomainDetachHostPCIDevice(drv, vm, req);
        printf("detach rc=%d nhostdevs=%zu\n", rc, vm->def->nhostdevs);
        fflush(stdout);
        if (vm->def->nhostdevs == 2) {
            printf("hostdev[0] mode=%d slot=0x%x func=%u\n",
                   vm->def->hostdevs[0]->mode,
                   vm->def->hostdevs[0]->source.subsys.u.pci.addr.slot,
                   vm->def->hostdevs[0]->source.subsys.u.pci.addr.function);
            fflush(stdout);
        }
        virDomainHostdevDefFree(req);
    } else if (STREQ(name, "usbctrl-fail")) {
        virDomainControllerDef *c = make_usb_ctrl(0);
        virDomainDeviceDef dev = { .type = VIR_DOMAIN_DEVICE_CONTROLLER,
                                   .data.controller = make_usb_ctrl(0) };
        VIR_APPEND_ELEMENT(vm->def->controllers, vm->def->ncontrollers, c);
        mock_usbctrl_remove_rc = -1;

        rc = libxlDomainDetachControllerDevice(drv, vm, &dev);
        printf("detach rc=%d ncontrollers=%zu\n", rc, vm->def->ncontrollers);
        fflush(stdout);
        if (vm->def->ncontrollers == 1) {
            printf("controller[0] type=%d idx=%d\n",
                   vm->def->controllers[0]->type,
                   vm->def->controllers[0]->idx);
            fflush(stdout);
        }
        virDomainControllerDefFree(dev.data.controller);
    } else if (STREQ(name, "usbdev-notfound") || STREQ(name, "usbdev-fail")) {
        virDomainHostdevDef *h = make_usb_hostdev(1, 2);
        virDomainHostdevDef *req = make_usb_hostdev(1, 2);
        VIR_APPEND_ELEMENT(vm->def->hostdevs, vm->def->nhostdevs, h);
        mock_usbdev_list_count = STREQ(name, "usbdev-fail") ? 1 : 0;
        mock_usbdev_remove_rc = -1;

        rc = libxlDomainDetachHostUSBDevice(drv, vm, req);
        printf("detach rc=%d nhostdevs=%zu\n", rc, vm->def->nhostdevs);
        fflush(stdout);
        if (vm->def->nhostdevs == 1) {
            printf("hostdev[0] mode=%d usb=%u:%u\n",
                   vm->def->hostdevs[0]->mode,
                   vm->def->hostdevs[0]->source.subsys.u.usb.bus,
                   vm->def->hostdevs[0]->source.subsys.u.usb.device);
            fflush(stdout);
        }
        virDomainHostdevDefFree(req);
    } else if (STREQ(name, "pci-ok")) {
        virDomainHostdevDef *h = make_pci_hostdev(0, 0x1a, 0, true);
        virDomainHostdevDef *req = make_pci_hostdev(0, 0x1a, 0, false);
        VIR_APPEND_ELEMENT(vm->def->hostdevs, vm->def->nhostdevs, h);
        mock_pci_remove_rc = 0;

        rc = libxlDomainDetachHostPCIDevice(drv, vm, req);
        printf("detach rc=%d nhostdevs=%zu\n", rc, vm->def->nhostdevs);
        virDomainHostdevDefFree(req);
        if (rc != 0 || vm->def->nhostdevs != 0)
            return 2;
    } else if (STREQ(name, "usbctrl-ok")) {
        virDomainControllerDef *c = make_usb_ctrl(0);
        virDomainDeviceDef dev = { .type = VIR_DOMAIN_DEVICE_CONTROLLER,
                                   .data.controller = make_usb_ctrl(0) };
        VIR_APPEND_ELEMENT(vm->def->controllers, vm->def->ncontrollers, c);
        mock_usbctrl_remove_rc = 0;

        rc = libxlDomainDetachControllerDevice(drv, vm, &dev);
        printf("detach rc=%d ncontrollers=%zu\n", rc, vm->def->ncontrollers);
        virDomainControllerDefFree(dev.data.controller);
        if (rc != 0 || vm->def->ncontrollers != 0)
            return 2;
    } else if (STREQ(name, "usbdev-ok")) {
        virDomainHostdevDef *h = make_usb_hostdev(1, 2);
        virDomainHostdevDef *req = make_usb_hostdev(1, 2);
        VIR_APPEND_ELEMENT(vm->def->hostdevs, vm->def->nhostdevs, h);
        mock_usbdev_list_count = 1;
        mock_usbdev_remove_rc = 0;

        rc = libxlDomainDetachHostUSBDevice(drv, vm, req);
        printf("detach rc=%d nhostdevs=%zu\n", rc, vm->def->nhostdevs);
        virDomainHostdevDefFree(req);
        if (rc != 0 || vm->def->nhostdevs != 0)
            return 2;
    } else {
        fprintf(stderr, "unknown case: %s\n", name);
        return 3;
    }

    /* Cleanup VM (also triggers double-free on stock if UAF survived) */
    virObjectUnref(vm);
    virObjectUnref(drv->xmlopt);
    virObjectUnref(drv->config);
    virMutexDestroy(&drv->lock);
    g_free(drv);
    printf("PASS: %s\n", name);
    return 0;
}

int
main(int argc, char **argv)
{
    if (virInitialize() < 0)
        return 1;
    if (argc < 2) {
        fprintf(stderr, "usage: %s <case>\n", argv[0]);
        return 1;
    }
    return run_case(argv[1]);
}

/*
 * Source-bound ASan/UBSan test for the libxl hot-detach paths of
 * PCI hostdevs, USB hostdevs and USB controllers.
 *
 * The device is found and removed by the real libxlDomainDetachDeviceLive()
 * (which reaches libxlDomainDetachHostPCIDevice(),
 * libxlDomainDetachControllerDevice() and
 * libxlDomainDetachHostUSBDevice()) from the libxl_driver.c object of the
 * libvirt tree under test. libvirt's definition handling (parser, formatter,
 * hostdev manager, domain object) is the real ASan/UBSan build of the same
 * tree. Only the Xen toolstack calls (libxl_*) are replaced by libxl_stubs.c.
 *
 * Usage: detach_test KIND MODE ACTION
 *   KIND   pci | usbctrl | usbdev
 *   MODE   remove-fail  the libxl remove call fails
 *          early-fail   a check before the libxl remove call fails
 *          ok           the detach succeeds
 *   ACTION xml    virDomainDefFormat() after the detach (virDomainGetXMLDesc)
 *          retry  the same detach again
 *          free   the domain object goes away (virDomainDefFree)
 */
#include <config.h>

#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <unistd.h>

#include "internal.h"
#include "libxl_conf.h"
#include "domain_conf.h"
#include "virhostdev.h"

#include "stub_ctl.h"

/* Static in libxl_driver.c, made global in the object under test. */
int libxlDomainDetachDeviceLive(libxlDriverPrivate *driver,
                                virDomainObj *vm,
                                virDomainDeviceDef *dev);

#define FAIL(...) \
    do { \
        fprintf(stderr, "RESULT FAIL: " __VA_ARGS__); \
        fputc('\n', stderr); \
        exit(2); \
    } while (0)

#define DOM_HEAD \
    "<domain type='xen'>\n" \
    "  <name>w16-1-01</name>\n" \
    "  <uuid>8c3d6b1e-2a40-4c8e-9d4e-000000000001</uuid>\n" \
    "  <memory unit='KiB'>131072</memory>\n" \
    "  <os><type arch='x86_64' machine='xenfv'>hvm</type></os>\n" \
    "  <devices>\n"
#define DOM_TAIL \
    "  </devices>\n" \
    "</domain>\n"

#define PCI_SRC(func) \
    "<source><address domain='0x0000' bus='0xfe' slot='0x1f' function='" func "'/></source>"

typedef enum { K_PCI, K_USBCTRL, K_USBDEV } Kind;
typedef enum { M_REMOVE_FAIL, M_EARLY_FAIL, M_OK } Mode;
typedef enum { A_XML, A_RETRY, A_FREE } Action;

typedef struct {
    const char *domxml;
    const char *devxml;
    const char *marker;   /* identifies the device in the formatted XML */
    bool controller;      /* counted in def->controllers, else def->hostdevs */
    size_t ndevs;         /* devices of that kind in the domain at the start */
} Fixture;

static const Fixture pci_fx = {
    DOM_HEAD
    "    <hostdev mode='subsystem' type='pci' managed='no'>" PCI_SRC("0x7")
    "</hostdev>\n"
    DOM_TAIL,
    "<hostdev mode='subsystem' type='pci' managed='no'>" PCI_SRC("0x7")
    "</hostdev>",
    "bus='0xfe'", false, 1
};

/* Two functions of one guest slot: libxlIsMultiFunctionDevice() refuses. */
static const Fixture pci_multifunction_fx = {
    DOM_HEAD
    "    <hostdev mode='subsystem' type='pci' managed='no'>" PCI_SRC("0x6")
    "<address type='pci' domain='0x0000' bus='0x00' slot='0x05' function='0x0'/>"
    "</hostdev>\n"
    "    <hostdev mode='subsystem' type='pci' managed='no'>" PCI_SRC("0x7")
    "<address type='pci' domain='0x0000' bus='0x00' slot='0x05' function='0x1'/>"
    "</hostdev>\n"
    DOM_TAIL,
    "<hostdev mode='subsystem' type='pci' managed='no'>" PCI_SRC("0x6")
    "<address type='pci' domain='0x0000' bus='0x00' slot='0x05' function='0x0'/>"
    "</hostdev>",
    "function='0x6'", false, 2
};

static const Fixture usbctrl_fx = {
    DOM_HEAD
    "    <controller type='usb' index='0' model='qusb2'/>\n"
    DOM_TAIL,
    "<controller type='usb' index='0' model='qusb2'/>",
    "type='usb' index='0'", true, 1
};

/* libxlMakeUSBController() rejects every model except qusb1 and qusb2. */
static const Fixture usbctrl_badmodel_fx = {
    DOM_HEAD
    "    <controller type='usb' index='0' model='ehci'/>\n"
    DOM_TAIL,
    "<controller type='usb' index='0' model='ehci'/>",
    "type='usb' index='0'", true, 1
};

static const Fixture usbdev_fx = {
    DOM_HEAD
    "    <hostdev mode='subsystem' type='usb' managed='no'>"
    "<source><address bus='127' device='126'/></source></hostdev>\n"
    DOM_TAIL,
    "<hostdev mode='subsystem' type='usb' managed='no'>"
    "<source><address bus='127' device='126'/></source></hostdev>",
    "device='126'", false, 1
};

static unsigned int
remove_calls(Kind kind)
{
    switch (kind) {
    case K_PCI:
        return stub_calls_pci_remove;
    case K_USBCTRL:
        return stub_calls_usbctrl_remove;
    case K_USBDEV:
        return stub_calls_usbdev_remove;
    }
    return 0;
}

static int
detach(libxlDriverPrivate *driver, virDomainObj *vm, const char *devxml)
{
    /* the parse flags libxlDomainDetachDeviceFlags() uses for a live detach */
    virDomainDeviceDef *dev = virDomainDeviceDefParse(devxml, vm->def,
                                                      driver->xmlopt, NULL,
                                                      VIR_DOMAIN_DEF_PARSE_INACTIVE |
                                                      VIR_DOMAIN_DEF_PARSE_SKIP_VALIDATE);
    int rc;

    if (!dev)
        FAIL("cannot parse the detach XML");

    rc = libxlDomainDetachDeviceLive(driver, vm, dev);
    virDomainDeviceDefFree(dev);
    return rc;
}

/* The fake devices must not exist on this host: the success paths hand
 * them to the real hostdev manager. */
static void
refuse_real_devices(void)
{
    if (access("/sys/bus/pci/devices/0000:fe:1f.6", F_OK) == 0 ||
        access("/sys/bus/pci/devices/0000:fe:1f.7", F_OK) == 0 ||
        access("/sys/bus/usb/devices/usb127", F_OK) == 0)
        FAIL("the fake PCI or USB device exists on this host");
}

int
main(int argc, char **argv)
{
    const Fixture *fx = NULL;
    Kind kind;
    Mode mode;
    Action action;
    libxlDriverPrivate *driver;
    virDomainDef *def;
    virDomainObj *vm;
    int rc1;
    int rc2 = 0;
    size_t before;
    size_t after;
    bool failing;
    char *xml;

    if (argc != 4)
        FAIL("usage: %s pci|usbctrl|usbdev remove-fail|early-fail|ok xml|retry|free", argv[0]);

    if (STREQ(argv[1], "pci"))
        kind = K_PCI;
    else if (STREQ(argv[1], "usbctrl"))
        kind = K_USBCTRL;
    else if (STREQ(argv[1], "usbdev"))
        kind = K_USBDEV;
    else
        FAIL("unknown kind %s", argv[1]);

    if (STREQ(argv[2], "remove-fail"))
        mode = M_REMOVE_FAIL;
    else if (STREQ(argv[2], "early-fail"))
        mode = M_EARLY_FAIL;
    else if (STREQ(argv[2], "ok"))
        mode = M_OK;
    else
        FAIL("unknown mode %s", argv[2]);

    if (STREQ(argv[3], "xml"))
        action = A_XML;
    else if (STREQ(argv[3], "retry"))
        action = A_RETRY;
    else if (STREQ(argv[3], "free"))
        action = A_FREE;
    else
        FAIL("unknown action %s", argv[3]);

    refuse_real_devices();

    switch (kind) {
    case K_PCI:
        fx = mode == M_EARLY_FAIL ? &pci_multifunction_fx : &pci_fx;
        stub_pci_remove_rc = mode == M_REMOVE_FAIL ? -1 : 0;
        break;
    case K_USBCTRL:
        fx = mode == M_EARLY_FAIL ? &usbctrl_badmodel_fx : &usbctrl_fx;
        stub_usbctrl_remove_rc = mode == M_REMOVE_FAIL ? -1 : 0;
        break;
    case K_USBDEV:
        fx = &usbdev_fx;
        stub_usbdev_remove_rc = mode == M_REMOVE_FAIL ? -1 : 0;
        stub_usbdev_listed = mode != M_EARLY_FAIL;
        break;
    }
    failing = mode != M_OK;

    if (virInitialize() < 0)
        FAIL("virInitialize");

    driver = g_new0(libxlDriverPrivate, 1);
    if (virMutexInit(&driver->lock) < 0)
        FAIL("virMutexInit");
    if (!(driver->config = libxlDriverConfigNew()))
        FAIL("libxlDriverConfigNew");
    if (!(driver->hostdevMgr = virHostdevManagerGetDefault()))
        FAIL("virHostdevManagerGetDefault");
    if (!(driver->xmlopt = virDomainXMLOptionNew(NULL, NULL, NULL, NULL, NULL, NULL)))
        FAIL("virDomainXMLOptionNew");

    if (!(def = virDomainDefParseString(fx->domxml, driver->xmlopt, NULL,
                                        VIR_DOMAIN_DEF_PARSE_INACTIVE |
                                        VIR_DOMAIN_DEF_PARSE_SKIP_VALIDATE)))
        FAIL("cannot parse the domain XML");
    def->id = 42;

    if (!(vm = virDomainObjNew(driver->xmlopt)))
        FAIL("virDomainObjNew");
    /* virDomainObjNew() returns the object locked, as the driver holds it */
    vm->def = def;

    before = fx->controller ? vm->def->ncontrollers : vm->def->nhostdevs;
    if (before != fx->ndevs)
        FAIL("the domain starts with %zu devices, expected %zu", before, fx->ndevs);

    printf("STAGE detach kind=%s mode=%s\n", argv[1], argv[2]);
    fflush(stdout);
    rc1 = detach(driver, vm, fx->devxml);

    after = fx->controller ? vm->def->ncontrollers : vm->def->nhostdevs;
    if (failing && rc1 >= 0)
        FAIL("the detach succeeded but must fail (rc=%d)", rc1);
    if (!failing && rc1 < 0)
        FAIL("the detach failed but must succeed (rc=%d)", rc1);
    if (failing && after != before)
        FAIL("a failed detach changed the device count (%zu -> %zu)", before, after);
    if (!failing && after != before - 1)
        FAIL("a successful detach left %zu devices of %zu", after, before);
    /* an early failure must not reach the libxl remove call, every other detach does, once */
    if (remove_calls(kind) != (mode == M_EARLY_FAIL ? 0 : 1))
        FAIL("the detach made %u libxl remove calls", remove_calls(kind));

    printf("STAGE action=%s after detach rc=%d devices %zu->%zu\n", argv[3], rc1, before, after);
    fflush(stdout);

    switch (action) {
    case A_XML:
        /* what virDomainGetXMLDesc() formats for the live definition */
        if (!(xml = virDomainDefFormat(vm->def, driver->xmlopt, 0)))
            FAIL("virDomainDefFormat");
        if (failing && !strstr(xml, fx->marker))
            FAIL("the device vanished from the XML after a failed detach");
        if (!failing && strstr(xml, fx->marker))
            FAIL("the device is still in the XML after a successful detach");
        g_free(xml);
        break;

    case A_RETRY:
        rc2 = detach(driver, vm, fx->devxml);
        if (rc2 >= 0)
            FAIL("the second detach succeeded (rc=%d)", rc2);
        /* a device that is still there reaches the libxl remove call again;
         * a device that is gone, or one refused before that call, does not */
        if (remove_calls(kind) != (mode == M_REMOVE_FAIL ? 2 : (mode == M_OK ? 1 : 0)))
            FAIL("the second detach left %u libxl remove calls", remove_calls(kind));
        break;

    case A_FREE:
        break;
    }

    /* The domain goes away: virDomainObjListRemove() -> virDomainDefFree(). */
    printf("STAGE free domain\n");
    fflush(stdout);
    virDomainObjEndAPI(&vm);

    virObjectUnref(driver->hostdevMgr);
    virObjectUnref(driver->xmlopt);
    virObjectUnref(driver->config);
    virMutexDestroy(&driver->lock);
    g_free(driver);

    printf("RESULT PASS kind=%s mode=%s action=%s rc1=%d rc2=%d remove_calls=%u/%u/%u\n",
           argv[1], argv[2], argv[3], rc1, rc2,
           stub_calls_pci_remove, stub_calls_usbctrl_remove, stub_calls_usbdev_remove);
    return 0;
}

/* Knobs and counters shared between the test program and the libxl stubs. */
#pragma once

#include <stdbool.h>

extern int stub_pci_remove_rc;
extern int stub_usbctrl_remove_rc;
extern int stub_usbdev_remove_rc;
extern bool stub_usbdev_listed;

extern unsigned int stub_calls_pci_remove;
extern unsigned int stub_calls_usbctrl_remove;
extern unsigned int stub_calls_usbdev_remove;
extern unsigned int stub_calls_usbdev_list;

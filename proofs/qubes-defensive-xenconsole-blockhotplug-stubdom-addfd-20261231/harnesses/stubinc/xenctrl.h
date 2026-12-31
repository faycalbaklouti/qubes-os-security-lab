#ifndef STUB_XENCTRL_H
#define STUB_XENCTRL_H
#include <stdint.h>
typedef struct xc_interface xc_interface;
typedef struct { uint32_t flags; } xc_domaininfo_t;
#define XEN_DOMINF_hvm_guest 2
xc_interface *xc_interface_open(void *a, void *b, unsigned int c);
int xc_interface_close(xc_interface *xch);
int xc_domain_getinfo_single(xc_interface *xch, unsigned int domid,
			     xc_domaininfo_t *info);
#endif

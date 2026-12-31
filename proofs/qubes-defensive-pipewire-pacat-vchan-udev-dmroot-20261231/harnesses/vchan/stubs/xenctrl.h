#pragma once
#include <stdint.h>
#include <stdbool.h>

typedef uint16_t domid_t;
#define DOMID_FIRST_RESERVED 0x7FF0U
#define DOMID_INVALID 0x7FFFU
#define DOMID_SELF 0x7FF0U
#define EVTCHNSTAT_interdomain 2

typedef struct xc_interface_core { int fd; } xc_interface;
typedef struct xc_dominfo { uint32_t domid; int dying; } xc_dominfo_t;
struct evtchn_status { domid_t dom; int port; int status; };

xc_interface *xc_interface_open(void *logger, void *dombuild_logger,
        unsigned open_flags);
int xc_interface_close(xc_interface *xch);
int xc_domain_getinfo(xc_interface *xch, uint32_t first_domid,
        unsigned int max_doms, xc_dominfo_t *info);
int xc_evtchn_status(xc_interface *xch, struct evtchn_status *status);
int xc_evtchn_notify(void *xce, int port);

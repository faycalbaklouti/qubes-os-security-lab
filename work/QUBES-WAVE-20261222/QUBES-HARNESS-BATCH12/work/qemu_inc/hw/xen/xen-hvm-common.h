#pragma once
#include <stdbool.h>
#include <stdint.h>
typedef struct xenforeignmemory_handle xenforeignmemory_handle;
typedef uint64_t xen_pfn_t;
extern uint32_t xen_domid;
extern xenforeignmemory_handle *xen_fmem;
static inline bool xen_enabled(void) { return true; }
bool xen_mr_is_grants(const MemoryRegion *mr);
void *xenforeignmemory_map2(xenforeignmemory_handle *fmem, uint32_t dom,
                            void *addr, int prot, int flags, size_t pages,
                            const xen_pfn_t arr[], int err[]);
void bdrv_drain_all(void);

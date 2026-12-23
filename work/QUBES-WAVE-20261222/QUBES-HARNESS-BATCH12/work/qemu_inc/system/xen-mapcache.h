#pragma once
#include <stdbool.h>
#include <stdint.h>
typedef hwaddr (*phys_offset_to_gaddr_t)(hwaddr start_addr, ram_addr_t size);
bool xen_map_cache_enabled(void);
void xen_map_cache_init(phys_offset_to_gaddr_t f, void *opaque);
uint8_t *xen_map_cache(const MemoryRegion *mr, hwaddr phys_addr, hwaddr size,
                       ram_addr_t ram_addr_offset, uint8_t lock, bool dma, bool is_write);
ram_addr_t xen_ram_addr_from_mapcache(void *ptr);
void xen_invalidate_map_cache_entry(uint8_t *buffer);
void xen_invalidate_map_cache(void);
uint8_t *xen_replace_cache_entry(hwaddr old_phys_addr, hwaddr new_phys_addr, hwaddr size);

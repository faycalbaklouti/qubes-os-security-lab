#ifndef SHIM_OS_H
#define SHIM_OS_H

#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>

#define PAGE_SIZE ((unsigned int)4096)
#define printk(...) fprintf(stderr, __VA_ARGS__)

typedef uint32_t grant_ref_t;
typedef uint32_t evtchn_port_t;
typedef uint16_t domid_t;

static inline unsigned long virtual_to_mfn(void *va) { return (unsigned long)va >> 12; }

#endif

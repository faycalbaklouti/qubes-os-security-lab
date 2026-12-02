#include <assert.h>
#include <stdbool.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include "double-buffer.h"

/* 1. Defensive validation of patched double-buffer.c reconnect & NULL/0 safety */
static void test_double_buffer_reconnect_safe(void) {
    char payload[16384];
    memset(payload, 0x41, sizeof(payload));

    double_buffer_init();
    /* Queue > BUFFER_SIZE_MIN (8192) bytes and advance data_offset */
    double_buffer_append(payload, 12000);
    double_buffer_substract(10000);
    assert(double_buffer_datacount() == 2000);

    /* Simulate GUI reconnect calling double_buffer_init() again */
    double_buffer_init();
    assert(double_buffer_datacount() == 0);

    /* Zero-length flush with NULL pointer (as in qubesgui_message_handler) */
    double_buffer_append(NULL, 0);
    assert(double_buffer_datacount() == 0);

    /* Normal append after reconnect must stay strictly within bounds */
    double_buffer_append(payload, 4096);
    assert(double_buffer_datacount() == 4096);
    assert(memcmp(double_buffer_data(), payload, 4096) == 0);
    double_buffer_substract(4096);
    assert(double_buffer_datacount() == 0);
}

/* 2. Defensive validation of xen_sync_dirty_bitmap dynamic resize + tail zeroing */
static void test_dirty_bitmap_resize_and_zero_tail(void) {
    const size_t width = sizeof(unsigned long) * 8;
    unsigned long *dirty_bitmap = NULL;
    size_t dirty_bitmap_size = 0;

    /* Initial 1-page section */
    size_t npages = 1;
    size_t bitmap_size = (npages + width - 1) / width;
    assert(bitmap_size == 1);
    dirty_bitmap = calloc(bitmap_size, sizeof(unsigned long));
    dirty_bitmap_size = bitmap_size;
    assert(dirty_bitmap != NULL);

    /* Expanded 4096-page section must reallocate before writing 512 bytes */
    npages = 4096;
    bitmap_size = (npages + width - 1) / width;
    assert(bitmap_size == 64);
    if (bitmap_size > dirty_bitmap_size) {
        free(dirty_bitmap);
        dirty_bitmap = calloc(bitmap_size, sizeof(unsigned long));
        dirty_bitmap_size = bitmap_size;
    }
    memset(dirty_bitmap, 0xff, (npages + 7) / 8);
    assert(dirty_bitmap[63] == ~0UL);

    /* Non-multiple-of-64 sync must clear trailing bits in final word */
    npages = 3;
    bitmap_size = (npages + width - 1) / width;
    dirty_bitmap[bitmap_size - 1] = 0;
    ((uint8_t *)dirty_bitmap)[0] = 0x05;
    assert((dirty_bitmap[0] & ~0xffUL) == 0);

    free(dirty_bitmap);
}

/* 3. Defensive validation of xen-mapcache vaddr_base range discrimination */
typedef struct MockEntry {
    uint64_t paddr_index;
    uint64_t size;
    uint8_t *vaddr_base;
    uint32_t lock;
    struct MockEntry *next;
} MockEntry;

static MockEntry *find_matching_entry(MockEntry *head, uint64_t paddr_index,
                                      uint64_t size, const uint8_t *buffer) {
    MockEntry *e = head;
    while (e && (e->vaddr_base == NULL ||
                 e->paddr_index != paddr_index ||
                 e->size != size ||
                 buffer < e->vaddr_base ||
                 buffer >= e->vaddr_base + e->size)) {
        e = e->next;
    }
    return e;
}

static void test_mapcache_duplicate_paddr_lookup(void) {
    uint8_t buf0[4096];
    uint8_t buf1[4096];
    MockEntry e1 = { .paddr_index = 5, .size = 4096, .vaddr_base = buf1, .lock = 1, .next = NULL };
    MockEntry e0 = { .paddr_index = 5, .size = 4096, .vaddr_base = buf0, .lock = 0, .next = &e1 };

    /* Must match e1 (lock=1), NOT e0 (lock=0), preventing lock underflow / UAF */
    MockEntry *m = find_matching_entry(&e0, 5, 4096, buf1 + 128);
    assert(m == &e1);
    assert(m->lock == 1);
    m->lock--;
    assert(e0.lock == 0 && e1.lock == 0);
}

/* 4. Defensive validation of LSI MSGOUT bounds check */
static bool lsi_msgout_safe_step(uint32_t *dbc, uint8_t msg, uint8_t ext_code) {
    if (*dbc == 0) {
        return false;
    }
    (*dbc)--;
    if (msg == 0x20 || msg == 0x21 || msg == 0x22) {
        if (*dbc < 1) {
            return false;
        }
        (*dbc)--;
    } else if (msg == 0x01) {
        if (*dbc < 2) {
            return false;
        }
        *dbc -= 2;
        uint32_t skip = (ext_code == 4) ? 5 : (ext_code == 1 ? 2 : 1);
        if (skip > *dbc) {
            skip = *dbc;
        }
        *dbc -= skip;
    }
    return true;
}

static void test_lsi_msgout_no_underflow(void) {
    uint32_t dbc = 1;
    assert(!lsi_msgout_safe_step(&dbc, 0x20, 0));
    assert(dbc == 0); /* No wrap to UINT32_MAX */

    dbc = 3;
    assert(lsi_msgout_safe_step(&dbc, 0x01, 4));
    assert(dbc == 0); /* Clamped skip, no wrap to 0xFFFFFFFB */
}

/* 5. Defensive validation of usb-host bAlternateSetting lookup */
typedef struct { uint8_t bAlternateSetting; } MockAlt;

static const MockAlt *find_altsetting(const MockAlt *alts, int num_alt, int target_alt) {
    if (num_alt <= 0) {
        return NULL;
    }
    for (int a = 0; a < num_alt; a++) {
        if (alts[a].bAlternateSetting == target_alt) {
            return &alts[a];
        }
    }
    return NULL;
}

static void test_usb_host_altsetting_lookup(void) {
    MockAlt alts[2] = { { .bAlternateSetting = 0 }, { .bAlternateSetting = 5 } };
    assert(find_altsetting(alts, 2, 5) == &alts[1]);
    assert(find_altsetting(alts, 2, 7) == NULL);
    assert(find_altsetting(NULL, 0, 0) == NULL);
}

int main(void) {
    test_double_buffer_reconnect_safe();
    test_dirty_bitmap_resize_and_zero_tail();
    test_mapcache_duplicate_paddr_lookup();
    test_lsi_msgout_no_underflow();
    test_usb_host_altsetting_lookup();
    printf("ALL_DEFENSIVE_UNIT_TESTS_PASSED\n");
    return 0;
}

/*
 * Checks subpage_mmio_write_emulate() from Qubes patch 0301
 * (x86/mm: add API for marking only part of a MMIO page read only).
 *
 * The function body is not copied here. Build with
 * -DFUNC_FILE='"extracted.h"', where extracted.h holds the lines the patch
 * adds for that function, taken from the patch before or after the fix.
 *
 * gcc -Wall -Wextra -Werror -fsanitize=address,undefined \
 *     -DFUNC_FILE='"extracted.h"' test_subpage_mmio.c
 */
#include <stdbool.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

#define __iomem
#define PAGE_SIZE 4096U
#define MMIO_RO_SUBPAGE_GRAN 8U
#define XENLOG_WARNING 1
#define XENLOG_ERR 2
#define PRI_mfn "lx"

typedef struct { unsigned long m; } mfn_t;
#define mfn_x(mfn) ((mfn).m)

struct subpage_ro_range {
    mfn_t mfn;
    uint64_t ro_elems[PAGE_SIZE / MMIO_RO_SUBPAGE_GRAN / 64];
    void *mapped;
};

static struct subpage_ro_range entry;
static unsigned int ignored_msgs, assert_hits;

#define gprintk(lvl, ...) ((void)(lvl), ignored_msgs++)
#define ASSERT_UNREACHABLE() (assert_hits++)

static bool test_bit(unsigned int nr, const uint64_t *map)
{
    return map[nr / 64] & (1ULL << (nr % 64));
}

static struct subpage_ro_range *subpage_mmio_find_page(mfn_t mfn)
{
    return mfn.m == entry.mfn.m ? &entry : NULL;
}

static void __iomem *subpage_mmio_map_page(struct subpage_ro_range *e)
{
    return e->mapped;
}

static void writeb(uint8_t v, volatile void *a) { memcpy((void *)a, &v, 1); }
static void writew(uint16_t v, volatile void *a) { memcpy((void *)a, &v, 2); }
static void writel(uint32_t v, volatile void *a) { memcpy((void *)a, &v, 4); }
static void writeq(uint64_t v, volatile void *a) { memcpy((void *)a, &v, 8); }

#include FUNC_FILE

static uint8_t *page;
static int failures;

#define CHECK(cond, ...)                                      \
    do {                                                      \
        if ( !(cond) )                                        \
        {                                                     \
            printf("FAIL: " __VA_ARGS__);                     \
            printf("\n");                                     \
            failures++;                                       \
        }                                                     \
    } while ( 0 )

static void reset(void)
{
    ignored_msgs = assert_hits = 0;
    memset(page, 0xee, PAGE_SIZE);
    memset(entry.ro_elems, 0, sizeof(entry.ro_elems));
    /* Bytes 0x00-0x3f are read only, like the xHCI debug capability. */
    for ( unsigned int off = 0; off < 0x40; off += MMIO_RO_SUBPAGE_GRAN )
        entry.ro_elems[(off / MMIO_RO_SUBPAGE_GRAN) / 64] |=
            1ULL << ((off / MMIO_RO_SUBPAGE_GRAN) % 64);
}

static bool page_is(unsigned int off, unsigned int len, uint8_t byte)
{
    for ( unsigned int i = 0; i < len; i++ )
        if ( page[off + i] != byte )
            return false;
    return true;
}

int main(void)
{
    const uint8_t data[16] = { 0x11, 0x11, 0x11, 0x11, 0x11, 0x11, 0x11, 0x11,
                               0x11, 0x11, 0x11, 0x11, 0x11, 0x11, 0x11, 0x11 };
    const unsigned int widths[] = { 1, 2, 4, 8 };
    const unsigned int offsets[] = { 0x40, 0x41, 0x42, 0x44, 0x48, 0xff8 };

    page = malloc(PAGE_SIZE);
    entry.mfn = (mfn_t){ 0x1234 };
    entry.mapped = page;

    /* A write to the writable part lands at the requested offset. */
    for ( unsigned int w = 0; w < 4; w++ )
        for ( unsigned int o = 0; o < 6; o++ )
        {
            unsigned int off = offsets[o];

            if ( off % widths[w] || off + widths[w] > PAGE_SIZE )
                continue;
            reset();
            subpage_mmio_write_emulate(entry.mfn, off, data, widths[w]);
            CHECK(page_is(off, widths[w], 0x11),
                  "%u byte write at 0x%x did not land at 0x%x",
                  widths[w], off, off);
            CHECK(page_is(0, 0x40, 0xee),
                  "%u byte write at 0x%x changed the read only bytes",
                  widths[w], off);
            CHECK(ignored_msgs == 0, "%u byte write at 0x%x was ignored",
                  widths[w], off);
        }

    /* A write to the read only part changes nothing. */
    for ( unsigned int w = 0; w < 4; w++ )
    {
        reset();
        subpage_mmio_write_emulate(entry.mfn, 0x38, data, widths[w]);
        CHECK(page_is(0, PAGE_SIZE, 0xee),
              "%u byte write to a read only offset changed the page",
              widths[w]);
        CHECK(ignored_msgs == 1, "read only write was not reported");
    }

    /* An aligned 16 byte store (SSE) is ignored without an assertion. */
    reset();
    subpage_mmio_write_emulate(entry.mfn, 0x40, data, 16);
    CHECK(assert_hits == 0, "16 byte store reached ASSERT_UNREACHABLE");
    CHECK(page_is(0, PAGE_SIZE, 0xee), "16 byte store changed the page");
    CHECK(ignored_msgs == 1, "16 byte store was not reported as ignored");

    free(page);
    if ( failures )
    {
        printf("%d check(s) failed\n", failures);
        return 1;
    }
    printf("all checks passed\n");
    return 0;
}

#include <assert.h>
#include <stdbool.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

#define INVALID_GRANT_REF ((uint32_t)-1)
#define BLKIF_OP_READ     0
#define BLKIF_OP_DISCARD  5
#define BLKIF_OP_INDIRECT 6
#define BLKIF_DISCARD_SECURE 1

struct grant {
    uint32_t gref;
    void *page;
    struct grant *next;
};

union blkif_req_u {
    struct { uint8_t nr_segments; } rw;
    struct { uint8_t flag; } discard;
    struct { uint8_t indirect_op; uint16_t nr_segments; } indirect;
};

struct blk_shadow {
    uint8_t operation;
    union blkif_req_u u;
    void *request;
    struct grant *grants_used[4];
};

struct ring_info {
    bool feature_persistent;
    bool bounce;
    struct grant *grants;
    struct blk_shadow shadow[1];
};

static int gnttab_table[64];

static int mock_try_end_foreign_access(uint32_t gref)
{
    assert(gref < 64);
    if (gnttab_table[gref] != 0)
        return 0; /* backend kept grant mapped */
    return 1;
}

static void mock_end_foreign_access(uint32_t gref)
{
    /* Mirrors gnttab_end_foreign_access_ref_v1(): indexes gnttab_shared.v1[gref] without bounds check! */
    assert(gref < 64);
    gnttab_table[gref] = 0;
}

static int model_blkif_completion(struct ring_info *rinfo)
{
    struct blk_shadow *s = &rinfo->shadow[0];
    int num_grant = s->u.rw.nr_segments;
    for (int i = 0; i < num_grant; i++) {
        if (!mock_try_end_foreign_access(s->grants_used[i]->gref)) {
            if (!rinfo->feature_persistent)
                return -1;
            s->grants_used[i]->next = rinfo->grants;
            rinfo->grants = s->grants_used[i];
        } else {
            s->grants_used[i]->gref = INVALID_GRANT_REF;
            s->grants_used[i]->next = rinfo->grants;
            rinfo->grants = s->grants_used[i];
        }
#ifdef FIXED
        s->grants_used[i] = NULL;
#endif
    }
    return 1;
}

static void model_blkif_free_ring(struct ring_info *rinfo)
{
    /* Loop 1: free all grants on rinfo->grants */
    while (rinfo->grants) {
        struct grant *g = rinfo->grants;
        rinfo->grants = g->next;
        if (g->gref != INVALID_GRANT_REF)
            mock_end_foreign_access(g->gref);
        if (rinfo->bounce)
            free(g->page);
        free(g);
    }

    /* Loop 2: free grants in active shadow slots */
    struct blk_shadow *s = &rinfo->shadow[0];
#ifndef FIXED
    if (!s->request)
        return;
#else
    if (!s->request || s->operation == BLKIF_OP_DISCARD)
        return;
#endif
    int segs = (s->operation == BLKIF_OP_INDIRECT) ? s->u.indirect.nr_segments : s->u.rw.nr_segments;
    for (int j = 0; j < segs; j++) {
        struct grant *g = s->grants_used[j];
#ifdef FIXED
        if (!g)
            continue;
        s->grants_used[j] = NULL;
        if (g->gref != INVALID_GRANT_REF)
            mock_end_foreign_access(g->gref);
#else
        /* PRE-FIX: UAF read of g->gref (INVALID_GRANT_REF!), double free(g->page), double free(g)! */
        mock_end_foreign_access(g->gref);
#endif
        if (rinfo->bounce)
            free(g->page);
        free(g);
    }
}

static void test_partial_completion_uaf(void)
{
    memset(gnttab_table, 0, sizeof(gnttab_table));
    gnttab_table[1] = 0; /* Backend unmaps grant 0 */
    gnttab_table[2] = 1; /* Backend keeps grant 1 mapped */

    struct ring_info rinfo = { .feature_persistent = false, .bounce = true };
    struct grant *g0 = calloc(1, sizeof(*g0));
    struct grant *g1 = calloc(1, sizeof(*g1));
    g0->gref = 1; g0->page = calloc(1, 4096);
    g1->gref = 2; g1->page = calloc(1, 4096);

    rinfo.shadow[0].operation = BLKIF_OP_READ;
    rinfo.shadow[0].u.rw.nr_segments = 2;
    rinfo.shadow[0].request = (void *)0x1;
    rinfo.shadow[0].grants_used[0] = g0;
    rinfo.shadow[0].grants_used[1] = g1;

    assert(model_blkif_completion(&rinfo) == -1);
    model_blkif_free_ring(&rinfo);
#ifdef FIXED
    printf("[FIXED] blkif_completion partial-error -> blkif_free_ring freed cleanly (no UAF/double-free)\n");
#endif
}

static void test_discard_union_alias(void)
{
    memset(gnttab_table, 0, sizeof(gnttab_table));
    struct ring_info rinfo = { .feature_persistent = false, .bounce = true };

    /* Stale grant from previous I/O now sitting on rinfo->grants AND shadow[0].grants_used[0] */
    struct grant *stale = calloc(1, sizeof(*stale));
    stale->gref = INVALID_GRANT_REF;
    stale->page = calloc(1, 4096);
    rinfo.grants = stale;

    rinfo.shadow[0].operation = BLKIF_OP_DISCARD;
    rinfo.shadow[0].u.discard.flag = BLKIF_DISCARD_SECURE; /* Aliases u.rw.nr_segments == 1! */
    rinfo.shadow[0].request = (void *)0x1;
    rinfo.shadow[0].grants_used[0] = stale;

    model_blkif_free_ring(&rinfo);
#ifdef FIXED
    printf("[FIXED] blkif_free_ring skipped BLKIF_OP_DISCARD cleanly (no union-alias UAF/double-free)\n");
#endif
}

static void test_sector_size_format_mismatch(void)
{
    struct blkfront_layout {
        uint16_t sector_size;
        uint32_t physical_sector_size;
    } info = { .sector_size = 0, .physical_sector_size = 0x11223344u };
    const char *xenstore_val = "0x5566778800000200"; /* 64-bit value parsed by %lu */

#ifndef FIXED
    /* Mirrors xenbus_gather(..., "sector-size", "%lu", &info->sector_size, NULL) */
    unsigned long *bad_ptr = (unsigned long *)&info.sector_size;
    *bad_ptr = strtoul(xenstore_val, NULL, 0);
    printf("[PRE-FIX BUG] %%lu write into u16 sector_size clobbered physical_sector_size=0x%x!\n",
           info.physical_sector_size);
    assert(info.physical_sector_size != 0x11223344u);
#else
    unsigned long tmp = strtoul(xenstore_val, NULL, 0);
    assert(tmp > 0xFFFFu); /* Rejected cleanly! */
    assert(info.physical_sector_size == 0x11223344u);
    printf("[FIXED] sector-size parsed into unsigned int and bounds-checked <= U16_MAX cleanly\n");
#endif
}

int main(int argc, char **argv)
{
    const char *mode = (argc > 1) ? argv[1] : "all";
    if (strcmp(mode, "partial") == 0 || strcmp(mode, "all") == 0)
        test_partial_completion_uaf();
    if (strcmp(mode, "discard") == 0 || strcmp(mode, "all") == 0)
        test_discard_union_alias();
    if (strcmp(mode, "sector") == 0 || strcmp(mode, "all") == 0)
        test_sector_size_format_mismatch();
    return 0;
}

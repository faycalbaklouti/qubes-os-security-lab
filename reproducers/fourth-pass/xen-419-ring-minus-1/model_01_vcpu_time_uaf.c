/*
 * Defensive ASan/UBSan C regression model for XEN-419-W22-01:
 * Ring -1 Use-After-Free in VCPUOP_register_vcpu_time_memory_area /
 * map_guest_area() calling force_update_vcpu_system_time(v) without
 * v == current or domain_lock(d).
 *
 * Build pre-fix:  gcc -O1 -g -Wall -Wextra -Werror -fsanitize=address,undefined -pthread -DVULNERABLE model_01_vcpu_time_uaf.c -o model_01_vuln
 * Build post-fix: gcc -O1 -g -Wall -Wextra -Werror -fsanitize=address,undefined -pthread -DPATCHED    model_01_vcpu_time_uaf.c -o model_01_fixed
 */
#include <assert.h>
#include <pthread.h>
#include <stdatomic.h>
#include <stdbool.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

struct vcpu_time_info {
    uint32_t version;
    uint32_t pad0;
    uint64_t tsc_timestamp;
    uint64_t system_time;
    uint32_t tsc_to_system_mul;
    int8_t   tsc_shift;
    uint8_t  flags;
    uint8_t  pad[2];
};

struct page_info {
    uint8_t data[4096];
    atomic_int type_refs;
};

struct guest_area {
    struct page_info *pg;
    void *map;
};

struct domain;

struct vcpu {
    unsigned int vcpu_id;
    struct domain *domain;
    struct guest_area vcpu_info_area;
    struct guest_area time_guest_area;
    uint64_t time_info_guest;
    pthread_mutex_t run_lock;
    atomic_int pause_count;
};

struct domain {
    pthread_mutex_t domain_lock;
    struct vcpu vcpus[3];
};

static _Thread_local struct vcpu *tl_current = NULL;

/* Deterministic race orchestration barriers (active only in race test). */
static atomic_int race_enable = 0;
static atomic_int vcpu0_loaded_map = 0;
static atomic_int vcpu1_freed_page = 0;

static void vcpu_pause(struct vcpu *v)
{
    atomic_fetch_add(&v->pause_count, 1);
    pthread_mutex_lock(&v->run_lock);
}

static void vcpu_unpause(struct vcpu *v)
{
    pthread_mutex_unlock(&v->run_lock);
    atomic_fetch_sub(&v->pause_count, 1);
}

static void write_time_guest_area(struct vcpu_time_info *map,
                                  const struct vcpu_time_info *src)
{
    map->version = src->version;
    *map = *src;
    map->version = src->version + 1;
}

static bool update_secondary_system_time(struct vcpu *v,
                                         struct vcpu_time_info *u)
{
    struct vcpu_time_info *map = v->time_guest_area.map;

    if ( map )
    {
        if ( atomic_load(&race_enable) && v != tl_current )
        {
            /* Signal vcpu1 that vcpu0 has already read the stale pointer. */
            atomic_store(&vcpu0_loaded_map, 1);
            /* Wait until vcpu1 finishes unregister + free(pg). */
            while ( !atomic_load(&vcpu1_freed_page) )
                ;
        }
        write_time_guest_area(map, u);
        return true;
    }
    return true;
}

static void force_update_vcpu_system_time(struct vcpu *v)
{
    struct vcpu_time_info _u = {
        .version = 2,
        .tsc_timestamp = 0x12345678ULL,
        .system_time = 0x87654321ULL,
        .tsc_to_system_mul = 0x80000000U,
    };

    if ( !v->vcpu_info_area.map )
        return;

    update_secondary_system_time(v, &_u);
}

static void put_page_and_type(struct page_info *pg)
{
    if ( atomic_fetch_sub(&pg->type_refs, 1) == 1 )
    {
        /* Models XENMEM_decrease_reservation / free_domheap_page(pg). */
        free(pg);
    }
}

static int map_guest_area(struct vcpu *v, uint64_t gaddr,
                          struct page_info *new_pg, struct guest_area *area)
{
    struct domain *d = v->domain;
    struct page_info *pg = NULL;
    void *map = NULL;

    if ( ~gaddr )
    {
        pg = new_pg;
        atomic_fetch_add(&pg->type_refs, 1);
        map = pg->data + (gaddr & 0xfff);
    }

    if ( v != tl_current )
        vcpu_pause(v);

    pthread_mutex_lock(&d->domain_lock);
    {
        struct page_info *tmp_pg = area->pg;
        void *tmp_map = area->map;
        area->pg = pg;
        area->map = map;
        pg = tmp_pg;
        map = tmp_map;
    }
    pthread_mutex_unlock(&d->domain_lock);

    if ( area == &v->vcpu_info_area )
    {
#ifdef PATCHED
        if ( v == tl_current )
            force_update_vcpu_system_time(v);
#else
        force_update_vcpu_system_time(v);
#endif
    }

    if ( v != tl_current )
        vcpu_unpause(v);

    if ( pg )
        put_page_and_type(pg);

    return 0;
}

static void do_vcpu_op_register_time_memory_area(struct vcpu *v, uint64_t addr)
{
    v->time_info_guest = addr;
#ifdef PATCHED
    if ( v == tl_current )
        force_update_vcpu_system_time(v);
#else
    force_update_vcpu_system_time(v);
#endif
}

struct thread_args {
    struct domain *d;
    struct vcpu *self;
    struct vcpu *target;
};

static void *vcpu0_thread(void *arg)
{
    struct thread_args *a = arg;
    tl_current = a->self;
    pthread_mutex_lock(&a->self->run_lock);
    do_vcpu_op_register_time_memory_area(a->target, 0xdeadbeef0000ULL);
    pthread_mutex_unlock(&a->self->run_lock);
    return NULL;
}

static void *vcpu1_thread(void *arg)
{
    struct thread_args *a = arg;
    tl_current = a->self;
    pthread_mutex_lock(&a->self->run_lock);
#ifdef VULNERABLE
    while ( !atomic_load(&vcpu0_loaded_map) )
        ;
#endif
    /* v == current: skips vcpu_pause(v), unregisters and frees pg. */
    map_guest_area(a->self, ~0ULL, NULL, &a->self->time_guest_area);
    atomic_store(&vcpu1_freed_page, 1);
    pthread_mutex_unlock(&a->self->run_lock);
    return NULL;
}

int main(void)
{
    struct domain d;
    memset(&d, 0, sizeof(d));
    pthread_mutex_init(&d.domain_lock, NULL);

    for ( unsigned int i = 0; i < 3; i++ )
    {
        d.vcpus[i].vcpu_id = i;
        d.vcpus[i].domain = &d;
        pthread_mutex_init(&d.vcpus[i].run_lock, NULL);
        struct page_info *vi_pg = calloc(1, sizeof(*vi_pg));
        assert(vi_pg != NULL);
        atomic_init(&vi_pg->type_refs, 1);
        d.vcpus[i].vcpu_info_area.pg = vi_pg;
        d.vcpus[i].vcpu_info_area.map = vi_pg->data;
    }

    /* Register time_guest_area for vCPU 1 using a heap-allocated page. */
    struct page_info *time_pg = calloc(1, sizeof(*time_pg));
    assert(time_pg != NULL);
    atomic_init(&time_pg->type_refs, 0);
    tl_current = &d.vcpus[1];
    map_guest_area(&d.vcpus[1], 0x1000, time_pg, &d.vcpus[1].time_guest_area);
    assert(d.vcpus[1].time_guest_area.map != NULL);

    /* Sanity check: v == current update still works properly. */
    do_vcpu_op_register_time_memory_area(&d.vcpus[1], 0x1000);
    struct vcpu_time_info *ti = d.vcpus[1].time_guest_area.map;
    assert(ti->tsc_timestamp == 0x12345678ULL);

    /* Now exercise the concurrent 2-vCPU race (vCPU 0 targets vCPU 1). */
    atomic_store(&race_enable, 1);
    pthread_t t0, t1;
    struct thread_args a0 = { .d = &d, .self = &d.vcpus[0], .target = &d.vcpus[1] };
    struct thread_args a1 = { .d = &d, .self = &d.vcpus[1], .target = &d.vcpus[1] };
    assert(pthread_create(&t0, NULL, vcpu0_thread, &a0) == 0);
    assert(pthread_create(&t1, NULL, vcpu1_thread, &a1) == 0);
    pthread_join(t0, NULL);
    pthread_join(t1, NULL);

    /* Cleanup vcpu_info pages. */
    for ( unsigned int i = 0; i < 3; i++ )
        free(d.vcpus[i].vcpu_info_area.pg);

    printf("model_01_vcpu_time_uaf: PASS (zero UAF)\n");
    return 0;
}

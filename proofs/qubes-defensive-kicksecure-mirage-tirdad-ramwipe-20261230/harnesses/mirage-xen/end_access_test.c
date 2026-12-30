/* Runs the real gnttab_end_access() of mirage-xen against a grant table in which
 * the remote domain maps the grant right after the function has read the flags.
 * The hypervisor sets GTF_reading with a compare and swap of its own, so the
 * function must see the new flags, give up and return false. */
#include <assert.h>
#include <stdbool.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>

#define GNTTAB_NR_RESERVED_ENTRIES 8
#define NR_GRANT_TABLE_ENTRIES 64
#define GTF_permit_access 1
#define GTF_reading (1 << 3)
#define GTF_writing (1 << 4)
#define DPRINTF(...) do { } while (0)
typedef uint32_t grant_ref_t;

static struct { uint16_t flags; } gnttab_table[NR_GRANT_TABLE_ENTRIES];
static int calls;
static bool race;

/* Same contract as the one in bindings.h: returns the previous value. */
static inline uint16_t atomic_sync_cmpxchgw(volatile uint16_t *ptr,
        uint16_t expected, uint16_t desired)
{
    uint16_t prev = expected;
    if (++calls > 1000) {
        printf("gnttab_end_access() still spins after %d compare and swap calls\n", calls - 1);
        exit(1);
    }
    if (race && calls == 1)
        *ptr |= GTF_reading;
    (void)__atomic_compare_exchange_n(ptr, &prev, desired,
            false, __ATOMIC_SEQ_CST, __ATOMIC_SEQ_CST);
    return prev;
}

#include GNTTAB_END_ACCESS_C

int main(void)
{
    int failed = 0;
    bool rc;

    gnttab_table[10].flags = GTF_permit_access;
    race = true;
    calls = 0;
    rc = gnttab_end_access(10);
    printf("%s: a grant mapped during the call is reported busy (returned %d after %d calls, flags 0x%x)\n",
            rc == false ? "ok" : "FAIL", rc, calls, gnttab_table[10].flags);
    failed |= rc != false;

    gnttab_table[11].flags = GTF_permit_access;
    race = false;
    calls = 0;
    rc = gnttab_end_access(11);
    printf("%s: an unused grant is ended (returned %d, flags 0x%x)\n",
            rc == true && gnttab_table[11].flags == 0 ? "ok" : "FAIL", rc, gnttab_table[11].flags);
    failed |= !(rc == true && gnttab_table[11].flags == 0);

    gnttab_table[12].flags = GTF_permit_access | GTF_writing;
    calls = 0;
    rc = gnttab_end_access(12);
    printf("%s: a grant that is mapped before the call is reported busy (returned %d)\n",
            rc == false ? "ok" : "FAIL", rc);
    failed |= rc != false;

    puts(failed ? "checks failed" : "all checks passed");
    return failed;
}

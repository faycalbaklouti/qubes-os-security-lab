/*
 * Checks for shmoverride.c. The real source is compiled into this program.
 * Only shm_segsz_mfns() is called, never the interposed mmap() or shmat().
 */
#include "shmoverride.c"

static int failures;

static void check(int ok, const char *name)
{
    printf("%s: %s\n", ok ? "PASS" : "FAIL", name);
    if (!ok)
        failures++;
}

static size_t segsz(uint32_t count, uint32_t off)
{
    _Alignas(8) uint8_t buf[64] = { 0 };
    struct shm_args_hdr hdr = { .domid = 1, .type = SHM_ARGS_TYPE_MFNS };
    struct shm_args_mfns mfns = { .count = count, .off = off };

    memcpy(buf, &hdr, sizeof(hdr));
    memcpy(buf + sizeof(hdr), &mfns, sizeof(mfns));
    return shm_segsz_mfns((struct shm_args_hdr *)buf);
}

int main(void)
{
    check(segsz(0, 16) == 0, "an empty MFN list has size 0");
    check(segsz(1, 5000) == 0, "an offset past the last page gives size 0");
    check(segsz(2, 100) == 2 * XC_PAGE_SIZE - 100, "a valid offset keeps its size");
    return failures != 0;
}

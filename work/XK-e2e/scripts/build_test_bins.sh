set -euo pipefail
LANE=/srv/qubes-lab/runs/completion-20261212/XK-e2e
mkdir -p "$LANE/scripts/tests"

sed -n "443,472p" "$LANE/wt-xen/xen/include/public/grant_table.h"

# 1. Userspace ASan macro test for xen-vtd-fault-regs-rmrr Patch 2/2 (pre vs post exact dmar.h macro)
cat << 'CEOF' > "$LANE/scripts/tests/rmrr_asan.c"
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>

struct list_head { struct list_head *next, *prev; };
#define INIT_LIST_HEAD(ptr) do { (ptr)->next = (ptr); (ptr)->prev = (ptr); } while (0)
#define container_of(ptr, type, member) ((type *)((char *)(ptr) - __builtin_offsetof(type, member)))
#define list_entry(ptr, type, member) container_of(ptr, type, member)
#define list_for_each_entry(pos, head, member) \
    for ((pos) = list_entry((head)->next, typeof(*(pos)), member); \
         &(pos)->member != (head); \
         (pos) = list_entry((pos)->member.next, typeof(*(pos)), member))

struct dmar_scope {
    uint16_t *devices;
    int devices_cnt;
};
struct acpi_rmrr_unit {
    struct dmar_scope scope;
    struct list_head list;
};

static struct list_head acpi_rmrr_units;

#ifdef PATCHED
#define for_each_rmrr_device(rmrr, bdf, idx)            \
    list_for_each_entry(rmrr, &acpi_rmrr_units, list)   \
        /* assume there never is a bdf == 0 */          \
        for ( (idx) = 0; (idx) < (rmrr)->scope.devices_cnt && \
              ((bdf) = (rmrr)->scope.devices[idx]); (idx)++ )
#else
#define for_each_rmrr_device(rmrr, bdf, idx)            \
    list_for_each_entry(rmrr, &acpi_rmrr_units, list)   \
        /* assume there never is a bdf == 0 */          \
        for (idx = 0; (bdf = rmrr->scope.devices[idx]) && \
                 idx < rmrr->scope.devices_cnt; idx++)
#endif

int main(void)
{
    INIT_LIST_HEAD(&acpi_rmrr_units);
    struct acpi_rmrr_unit u;
    u.scope.devices_cnt = 1;
    u.scope.devices = malloc(sizeof(uint16_t) * 1); /* exact 2-byte allocation */
    u.scope.devices[0] = 0x0010; /* 00:02.0 */
    u.list.next = &acpi_rmrr_units;
    u.list.prev = &acpi_rmrr_units;
    acpi_rmrr_units.next = &u.list;
    acpi_rmrr_units.prev = &u.list;

    struct acpi_rmrr_unit *rmrr;
    uint16_t bdf;
    int i, seen = 0;
    for_each_rmrr_device ( rmrr, bdf, i )
    {
        printf("visited RMRR bdf=0x%04x (idx=%d)\n", bdf, i);
        seen++;
    }
    free(u.scope.devices);
    printf("walk complete: seen=%d\n", seen);
    return (seen == 1) ? 0 : 1;
}
CEOF

gcc -Wall -Wextra -Werror -O1 -g -fsanitize=address,undefined "$LANE/scripts/tests/rmrr_asan.c" -o "$LANE/scripts/tests/rmrr_asan_stock"
gcc -Wall -Wextra -Werror -O1 -g -fsanitize=address,undefined -DPATCHED "$LANE/scripts/tests/rmrr_asan.c" -o "$LANE/scripts/tests/rmrr_asan_patched"
echo "=== Running rmrr_asan_stock ==="
"$LANE/scripts/tests/rmrr_asan_stock" > "$LANE/logs/rmrr_asan_stock.log" 2>&1 || true
head -n 20 "$LANE/logs/rmrr_asan_stock.log"
echo "=== Running rmrr_asan_patched ==="
"$LANE/scripts/tests/rmrr_asan_patched" > "$LANE/logs/rmrr_asan_patched.log" 2>&1
cat "$LANE/logs/rmrr_asan_patched.log"

# 2. Dom0 SMP hypfs_op race test (for xen-hypfs-path-buffer)
cat << 'CEOF' > "$LANE/scripts/tests/hypfs_race.c"
#define _GNU_SOURCE
#include <errno.h>
#include <fcntl.h>
#include <pthread.h>
#include <sched.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/ioctl.h>
#include <unistd.h>

#define __HYPERVISOR_hypfs_op 39
#define XEN_HYPFS_OP_read 1

struct privcmd_hypercall {
    uint64_t op;
    uint64_t arg[5];
};
#define IOCTL_PRIVCMD_HYPERCALL _IOC(_IOC_NONE, 'P', 0, sizeof(struct privcmd_hypercall))

struct hypfs_entry_hdr {
    uint16_t type;
    uint16_t encoding;
    uint32_t size;
    uint32_t max_write_len;
    uint16_t flags;
    uint16_t pad;
};

static int pfd;
static volatile int start_flag = 0;
static int iters = 100000;

struct worker_arg {
    int cpu;
    const char *path;
    char expected[256];
    size_t expected_len;
    unsigned long mismatches;
    unsigned long bad_rc;
    char sample_wrong[256];
    long sample_rc;
};

static long hypfs_read_raw(const char *path, size_t path_arg_len, void *outbuf, size_t outlen)
{
    struct privcmd_hypercall hc = {
        .op = __HYPERVISOR_hypfs_op,
        .arg = { XEN_HYPFS_OP_read, (uintptr_t)path, path_arg_len, (uintptr_t)outbuf, outlen }
    };
    long rc = ioctl(pfd, IOCTL_PRIVCMD_HYPERCALL, &hc);
    if (rc < 0)
        return -errno;
    return rc;
}

static void *worker(void *argp)
{
    struct worker_arg *w = argp;
    cpu_set_t cs;
    CPU_ZERO(&cs);
    CPU_SET(w->cpu, &cs);
    pthread_setaffinity_np(pthread_self(), sizeof(cs), &cs);

    /* Pad path buffer to 1024 bytes so copy_from_guest touches full static buffer */
    char pbuf[1024];
    memset(pbuf, 'X', sizeof(pbuf));
    size_t plen = strlen(w->path) + 1;
    memcpy(pbuf, w->path, plen);

    unsigned char out[512];
    while (!start_flag)
        __asm__ volatile("pause");

    for (int i = 0; i < iters; i++) {
        memset(out, 0, sizeof(out));
        /* Alternate exact plen and 512-byte copy length so concurrent copies overlap NUL and payload */
        size_t ask_len = (i & 1) ? 512 : plen;
        pbuf[plen - 1] = '\0';
        long rc = hypfs_read_raw(pbuf, ask_len, out, sizeof(out));
        if (rc != 0) {
            w->bad_rc++;
            if (w->sample_rc == 0)
                w->sample_rc = rc;
            continue;
        }
        struct hypfs_entry_hdr *hdr = (struct hypfs_entry_hdr *)out;
        const char *val = (const char *)(out + sizeof(*hdr));
        if (hdr->size != w->expected_len || memcmp(val, w->expected, w->expected_len) != 0) {
            w->mismatches++;
            if (w->sample_wrong[0] == '\0') {
                snprintf(w->sample_wrong, sizeof(w->sample_wrong), "%.*s (size=%u)",
                         (int)(hdr->size < 200 ? hdr->size : 200), val, hdr->size);
            }
        }
    }
    return NULL;
}

int main(int argc, char **argv)
{
    if (argc > 1)
        iters = atoi(argv[1]);
    pfd = open("/dev/xen/privcmd", O_RDWR);
    if (pfd < 0)
        pfd = open("/proc/xen/privcmd", O_RDWR);
    if (pfd < 0) {
        perror("open privcmd");
        return 2;
    }

    struct worker_arg w0 = { .cpu = 0, .path = "/buildinfo/changeset" };
    struct worker_arg w1 = { .cpu = 1, .path = "/buildinfo/compile_date" };
    struct worker_arg *ws[2] = { &w0, &w1 };

    for (int k = 0; k < 2; k++) {
        unsigned char out[512] = {0};
        long rc = hypfs_read_raw(ws[k]->path, strlen(ws[k]->path) + 1, out, sizeof(out));
        if (rc != 0) {
            fprintf(stderr, "baseline read %s failed: rc=%ld\n", ws[k]->path, rc);
            return 2;
        }
        struct hypfs_entry_hdr *hdr = (struct hypfs_entry_hdr *)out;
        ws[k]->expected_len = hdr->size;
        memcpy(ws[k]->expected, out + sizeof(*hdr), hdr->size);
        printf("baseline[%d] %s -> '%s' (len=%zu)\n", k, ws[k]->path, ws[k]->expected, ws[k]->expected_len);
    }

    pthread_t t0, t1;
    pthread_create(&t0, NULL, worker, &w0);
    pthread_create(&t1, NULL, worker, &w1);
    usleep(10000);
    start_flag = 1;
    pthread_join(t0, NULL);
    pthread_join(t1, NULL);

    printf("RESULT iters=%d:\n", iters);
    printf("  thread0 (%s): mismatches=%lu bad_rc=%lu sample_wrong='%s' sample_rc=%ld\n",
           w0.path, w0.mismatches, w0.bad_rc, w0.sample_wrong, w0.sample_rc);
    printf("  thread1 (%s): mismatches=%lu bad_rc=%lu sample_wrong='%s' sample_rc=%ld\n",
           w1.path, w1.mismatches, w1.bad_rc, w1.sample_wrong, w1.sample_rc);

    unsigned long total_err = w0.mismatches + w0.bad_rc + w1.mismatches + w1.bad_rc;
    printf("TOTAL_ERRORS=%lu\n", total_err);
    return total_err ? 1 : 0;
}
CEOF
gcc -Wall -Wextra -Werror -O2 -pthread "$LANE/scripts/tests/hypfs_race.c" -o "$LANE/scripts/tests/hypfs_race"
echo "Built hypfs_race OK"

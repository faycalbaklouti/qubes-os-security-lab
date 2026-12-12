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

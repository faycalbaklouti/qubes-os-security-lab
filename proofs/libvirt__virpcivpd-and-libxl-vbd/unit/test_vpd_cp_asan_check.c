#include <config.h>
#include <stdio.h>
#include <stdlib.h>
#include <stdint.h>
#include <string.h>
#include <stdarg.h>
#include <unistd.h>
#include <sys/syscall.h>
#include <linux/memfd.h>

#define LIBVIRT_VIRPCIVPDPRIV_H_ALLOW
#include "virpcivpdpriv.h"
#include "virlog.h"
#include "libvirt/libvirt.h"

/* Intercept g_strdup_vprintf with ASAN-instrumented vsnprintf to verify exact %s bounds passed by virLogVMessage */
char *g_strdup_vprintf(const char *fmt, va_list args)
{
    va_list copy;
    va_copy(copy, args);
    int len = vsnprintf(NULL, 0, fmt, copy);
    va_end(copy);
    char *buf = g_malloc((size_t)len + 1);
    vsnprintf(buf, (size_t)len + 1, fmt, args);
    return buf;
}

static int make_memfd(const uint8_t *buf, size_t len)
{
    int fd = (int)syscall(SYS_memfd_create, "vpd", 0);
    if (fd < 0) return -1;
    if (write(fd, buf, len) != (ssize_t)len) { close(fd); return -1; }
    lseek(fd, 0, SEEK_SET);
    return fd;
}

static uint8_t calc_rv_csum(const uint8_t *buf, size_t n)
{
    uint8_t s = 0;
    for (size_t i = 0; i < n; i++) s = (uint8_t)(s + buf[i]);
    return (uint8_t)(0 - s);
}

int main(void)
{
    if (virInitialize() < 0) return 1;
    uint8_t vpd[] = {
        0x82, 0x04, 0x00, 'd', 'e', 'v', '1',
        0x90, 0x04, 0x00, 'R', 'V', 0x01, 0x00,
        0x91, 0x07, 0x00, 'C', 'P', 0x04, 'A', 'B', 'C', 'D',
        0x78
    };
    vpd[13] = calc_rv_csum(vpd, 13);
    virLogSetDefaultPriority(VIR_LOG_DEBUG);
    int fd = make_memfd(vpd, sizeof(vpd));
    virPCIVPDResource *res = virPCIVPDParse(fd);
    close(fd);
    if (!res) return 2;
    printf("parsed name=%s\n", res->name);
    virPCIVPDResourceFree(res);
    return 0;
}

#include <config.h>
#include <stdio.h>
#include <stdlib.h>
#include <stdint.h>
#include <string.h>
#include <unistd.h>
#include <sys/syscall.h>
#include <linux/memfd.h>

#define LIBVIRT_VIRPCIVPDPRIV_H_ALLOW
#include "virpcivpdpriv.h"
#include "virlog.h"
#include "libvirt/libvirt.h"

static int
make_memfd(const uint8_t *buf, size_t len)
{
    int fd = (int)syscall(SYS_memfd_create, "vpd", 0);
    if (fd < 0)
        return -1;
    if (write(fd, buf, len) != (ssize_t)len) {
        close(fd);
        return -1;
    }
    lseek(fd, 0, SEEK_SET);
    return fd;
}

static uint8_t
calc_rv_csum(const uint8_t *buf, size_t len_before_csum_byte)
{
    uint8_t sum = 0;
    size_t i;
    for (i = 0; i < len_before_csum_byte; i++)
        sum = (uint8_t)(sum + buf[i]);
    return (uint8_t)(0 - sum);
}

/* Case 1: VPD-W (0x91) containing binary keyword "CP" with non-NUL bytes,
 * parsed with VIR_LOG_DEBUG enabled (simulating virtnodedevd debug logging). */
static int
test_cp_rw_debug(void)
{
    uint8_t vpd[] = {
        /* 0x82 String resource: "dev1" (len 4) */
        0x82, 0x04, 0x00, 'd', 'e', 'v', '1',
        /* 0x90 VPD-R: RV (len 1, csum filled below) -> total 4 bytes */
        0x90, 0x04, 0x00, 'R', 'V', 0x01, 0x00,
        /* 0x91 VPD-W: CP (len 4, "ABCD" - no NUL) -> total 7 bytes */
        0x91, 0x07, 0x00, 'C', 'P', 0x04, 'A', 'B', 'C', 'D',
        /* 0x78 End tag */
        0x78
    };
    /* Checksum byte is at index 13 (covers bytes 0..12) */
    vpd[13] = calc_rv_csum(vpd, 13);

    virLogSetDefaultPriority(VIR_LOG_DEBUG);
    int fd = make_memfd(vpd, sizeof(vpd));
    if (fd < 0)
        return 2;

    printf("=== CASE: vpd-cp-rw-debug ===\n");
    fflush(stdout);
    virPCIVPDResource *res = virPCIVPDParse(fd);
    close(fd);
    if (!res) {
        fprintf(stderr, "virPCIVPDParse returned NULL\n");
        return 1;
    }
    printf("parsed name=%s\n", res->name ? res->name : "(null)");
    virPCIVPDResourceFree(res);
    printf("PASS: vpd-cp-rw-debug\n");
    return 0;
}

/* Case 2: Two 0x82 String resources in one VPD blob -> tests memory leak of first res->name */
static int
test_dup_0x82_leak(void)
{
    uint8_t vpd[] = {
        /* First 0x82 String resource: "FirstName" (len 9) */
        0x82, 0x09, 0x00, 'F', 'i', 'r', 's', 't', 'N', 'a', 'm', 'e',
        /* Second 0x82 String resource: "SecondName" (len 10) */
        0x82, 0x0a, 0x00, 'S', 'e', 'c', 'o', 'n', 'd', 'N', 'a', 'm', 'e',
        /* 0x90 VPD-R: RV (len 1, csum filled below) */
        0x90, 0x04, 0x00, 'R', 'V', 0x01, 0x00,
        /* 0x78 End tag */
        0x78
    };
    /* First 0x82 is 12 bytes (0..11), second is 13 bytes (12..24), 0x90 hdr+RV+len is 25..30, csum at 31 */
    vpd[31] = calc_rv_csum(vpd, 31);

    int fd = make_memfd(vpd, sizeof(vpd));
    if (fd < 0)
        return 2;

    printf("=== CASE: vpd-dup-0x82-leak ===\n");
    fflush(stdout);
    virPCIVPDResource *res = virPCIVPDParse(fd);
    close(fd);
    if (!res) {
        fprintf(stderr, "virPCIVPDParse returned NULL\n");
        return 1;
    }
    printf("parsed name=%s\n", res->name ? res->name : "(null)");
    virPCIVPDResourceFree(res);
    printf("PASS: vpd-dup-0x82-leak\n");
    return 0;
}

int
main(int argc, char **argv)
{
    if (virInitialize() < 0)
        return 1;
    if (argc < 2) {
        fprintf(stderr, "usage: %s <vpd-cp-rw-debug|vpd-dup-0x82-leak>\n", argv[0]);
        return 1;
    }
    if (strcmp(argv[1], "vpd-cp-rw-debug") == 0)
        return test_cp_rw_debug();
    if (strcmp(argv[1], "vpd-dup-0x82-leak") == 0)
        return test_dup_0x82_leak();
    return 3;
}

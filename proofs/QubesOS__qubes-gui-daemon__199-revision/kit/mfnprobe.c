/* mfnprobe: live check of the installed shmoverride.so with an MFN request.
 *
 * usage: LD_PRELOAD=/usr/lib64/qubes-gui-daemon/shmoverride.so mfnprobe :<display>
 *
 * shmoverride.so takes the display number from the command line and maps
 * /var/run/qubes/shm.id.<display>. The probe writes one MFN request there
 * (a domain that doesn't exist, so nothing is ever mapped) and maps
 * /dev/xen/gntdev the way the X server does for a qube window.
 */
#define _GNU_SOURCE
#include <errno.h>
#include <fcntl.h>
#include <stdint.h>
#include <stdio.h>
#include <string.h>
#include <sys/mman.h>
#include <unistd.h>
#include <qubes-gui-protocol.h>
#include "shm-args.h"

int main(int argc, char **argv)
{
    char path[SHMID_FILENAME_LEN];
    struct shm_args_hdr *hdr;
    struct shm_args_mfns *mfns;
    void *p;
    int fd, gfd;

    if (argc != 2 || argv[1][0] != ':')
        return 2;
    snprintf(path, sizeof(path), SHMID_FILENAME_PREFIX "%s", argv[1] + 1);
    fd = open(path, O_RDWR | O_CLOEXEC);
    if (fd < 0) {
        printf("RESULT no %s (%s): the override is not active\n", path, strerror(errno));
        return 0;
    }
    hdr = mmap(NULL, SHM_ARGS_SIZE, PROT_READ | PROT_WRITE, MAP_SHARED, fd, 0);
    if (hdr == MAP_FAILED) {
        printf("RESULT mmap %s failed: %s\n", path, strerror(errno));
        return 1;
    }
    hdr->domid = 32000;
    hdr->type = SHM_ARGS_TYPE_MFNS;
    mfns = (struct shm_args_mfns *)(hdr + 1);
    mfns->count = 1;
    mfns->off = 0;
    mfns->mfns[0] = 0;

    gfd = open("/dev/xen/gntdev", O_RDONLY | O_CLOEXEC);
    if (gfd < 0) {
        printf("RESULT open /dev/xen/gntdev: %s\n", strerror(errno));
        return 1;
    }
    errno = 0;
    p = mmap(NULL, 4096, PROT_READ, MAP_SHARED, gfd, 0);
    if (p == MAP_FAILED)
        printf("RESULT MFN request: MAP_FAILED, errno %d (%s)\n", errno, strerror(errno));
    else
        printf("RESULT MFN request: mapped at %p\n", p);
    return 0;
}

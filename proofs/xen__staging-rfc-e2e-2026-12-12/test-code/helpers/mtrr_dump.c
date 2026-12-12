#include <fcntl.h>
#include <stdint.h>
#include <stdio.h>
#include <unistd.h>

static int rdmsr(int fd, uint32_t reg, uint64_t *val)
{
    return pread(fd, val, sizeof(*val), reg) == sizeof(*val) ? 0 : -1;
}

int main(void)
{
    int fd = open("/dev/cpu/0/msr", O_RDONLY);
    if (fd < 0) {
        perror("open /dev/cpu/0/msr");
        return 1;
    }
    uint64_t cap = 0, deft = 0;
    rdmsr(fd, 0xfe, &cap);
    rdmsr(fd, 0x2ff, &deft);
    unsigned int vcnt = cap & 0xff;
    printf("MTRRcap=0x%016llx (vcnt=%u) MTRRdefType=0x%016llx\n",
           (unsigned long long)cap, vcnt, (unsigned long long)deft);
    for (unsigned int i = 0; i < vcnt && i < 16; i++) {
        uint64_t base = 0, mask = 0;
        rdmsr(fd, 0x200 + i * 2, &base);
        rdmsr(fd, 0x200 + i * 2 + 1, &mask);
        printf("var[%u]: base=0x%016llx mask=0x%016llx (valid=%d)\n",
               i, (unsigned long long)base, (unsigned long long)mask,
               (int)((mask >> 11) & 1));
    }
    close(fd);
    return 0;
}

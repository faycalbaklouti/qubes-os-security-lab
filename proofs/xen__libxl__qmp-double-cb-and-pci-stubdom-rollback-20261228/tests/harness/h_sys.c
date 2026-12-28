#include "h_internal.h"

#include <dirent.h>
#include <errno.h>
#include <fcntl.h>
#include <stdarg.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/stat.h>
#include <unistd.h>

#define SYS_PCI_PREFIX "/sys/bus/pci/"
#define SYS_PCI_EXACT  "/sys/bus/pci"

extern FILE *__real_fopen(const char *pathname, const char *mode);
extern int __real_open(const char *pathname, int flags, ...);
extern DIR *__real_opendir(const char *name);
extern int __real_lstat(const char *pathname, struct stat *statbuf);
extern int __real_access(const char *pathname, int mode);

static const char *map_pci_path(const char *path, char *buf, size_t bufsz)
{
    if (!path)
        return NULL;
    size_t plen = strlen(SYS_PCI_PREFIX);
    if (strncmp(path, SYS_PCI_PREFIX, plen) == 0) {
        snprintf(buf, bufsz, "%s/%s", H_FAKESYS_PCI, path + plen);
        return buf;
    }
    if (strcmp(path, SYS_PCI_EXACT) == 0) {
        snprintf(buf, bufsz, "%s", H_FAKESYS_PCI);
        return buf;
    }
    return path;
}

FILE *__wrap_fopen(const char *pathname, const char *mode);
FILE *__wrap_fopen(const char *pathname, const char *mode)
{
    char buf[PATH_MAX];
    const char *p = map_pci_path(pathname, buf, sizeof(buf));
    return __real_fopen(p, mode);
}

int __wrap_open(const char *pathname, int flags, ...);
int __wrap_open(const char *pathname, int flags, ...)
{
    char buf[PATH_MAX];
    const char *p = map_pci_path(pathname, buf, sizeof(buf));
    if (flags & (O_CREAT
#ifdef O_TMPFILE
                 | O_TMPFILE
#endif
                 )) {
        va_list ap;
        va_start(ap, flags);
        mode_t mode = (mode_t)va_arg(ap, int);
        va_end(ap);
        return __real_open(p, flags, mode);
    }
    return __real_open(p, flags);
}

DIR *__wrap_opendir(const char *name);
DIR *__wrap_opendir(const char *name)
{
    char buf[PATH_MAX];
    const char *p = map_pci_path(name, buf, sizeof(buf));
    return __real_opendir(p);
}

int __wrap_lstat(const char *pathname, struct stat *statbuf);
int __wrap_lstat(const char *pathname, struct stat *statbuf)
{
    char buf[PATH_MAX];
    const char *p = map_pci_path(pathname, buf, sizeof(buf));
    return __real_lstat(p, statbuf);
}

int __wrap_access(const char *pathname, int mode);
int __wrap_access(const char *pathname, int mode)
{
    char buf[PATH_MAX];
    const char *p = map_pci_path(pathname, buf, sizeof(buf));
    return __real_access(p, mode);
}

static void mkdir_p(const char *path)
{
    char tmp[PATH_MAX];
    snprintf(tmp, sizeof(tmp), "%s", path);
    for (char *p = tmp + 1; *p; p++) {
        if (*p == '/') {
            *p = '\0';
            mkdir(tmp, 0755);
            *p = '/';
        }
    }
    if (mkdir(tmp, 0755) < 0 && errno != EEXIST) {
        fprintf(stderr, "h_sys: mkdir(%s) failed: %s\n", tmp, strerror(errno));
        abort();
    }
}

static void write_file(const char *path, const char *content)
{
    FILE *f = __real_fopen(path, "w");
    if (!f) {
        fprintf(stderr, "h_sys: fopen(%s) failed: %s\n", path, strerror(errno));
        abort();
    }
    if (content && content[0])
        fputs(content, f);
    fclose(f);
}

static void setup_pci_dev(const char *bdf, const char *resource,
                          unsigned int irq, const char *cls,
                          const char *vendor, const char *device)
{
    char dir[PATH_MAX - 64];
    char path[PATH_MAX];
    char linkpath[PATH_MAX];
    char target[256];

    snprintf(dir, sizeof(dir), "%s/devices/%s", H_FAKESYS_PCI, bdf);
    mkdir_p(dir);

    snprintf(path, sizeof(path), "%s/resource", dir);
    write_file(path, resource);

    char irqbuf[32];
    snprintf(irqbuf, sizeof(irqbuf), "%u\n", irq);
    snprintf(path, sizeof(path), "%s/irq", dir);
    write_file(path, irqbuf);

    snprintf(path, sizeof(path), "%s/class", dir);
    write_file(path, cls);

    snprintf(path, sizeof(path), "%s/vendor", dir);
    write_file(path, vendor);

    snprintf(path, sizeof(path), "%s/device", dir);
    write_file(path, device);

    snprintf(path, sizeof(path), "%s/reset", dir);
    write_file(path, "");

    snprintf(linkpath, sizeof(linkpath), "%s/driver", dir);
    unlink(linkpath);
    if (symlink("../../drivers/pciback", linkpath) < 0) {
        fprintf(stderr, "h_sys: symlink(%s) failed: %s\n", linkpath, strerror(errno));
        abort();
    }

    snprintf(linkpath, sizeof(linkpath), "%s/drivers/pciback/%s", H_FAKESYS_PCI, bdf);
    snprintf(target, sizeof(target), "../../devices/%s", bdf);
    unlink(linkpath);
    if (symlink(target, linkpath) < 0) {
        fprintf(stderr, "h_sys: symlink(%s) failed: %s\n", linkpath, strerror(errno));
        abort();
    }
}

void h_sys_setup(void)
{
    mkdir_p(XEN_RUN_DIR);
    mkdir_p(XEN_LIB_DIR);
    mkdir_p(XEN_LOCK_DIR);
    mkdir_p(XEN_LOG_DIR);
    mkdir_p(XEN_DUMP_DIR);

    mkdir_p(H_FAKESYS_PCI "/devices");
    mkdir_p(H_FAKESYS_PCI "/drivers/pciback");

    const char *p2_res =
        "0x00000000fe000000 0x00000000fe00ffff 0x0000000000040200\n"
        "0x000000000000e000 0x000000000000e03f 0x0000000000040101\n"
        "0x0000000000000000 0x0000000000000000 0x0000000000000000\n"
        "0x0000000000000000 0x0000000000000000 0x0000000000000000\n"
        "0x0000000000000000 0x0000000000000000 0x0000000000000000\n"
        "0x0000000000000000 0x0000000000000000 0x0000000000000000\n"
        "0x0000000000000000 0x0000000000000000 0x0000000000000000\n";

    const char *p1_res =
        "0x00000000fd000000 0x00000000fd003fff 0x0000000000040200\n"
        "0x000000000000d000 0x000000000000d01f 0x0000000000040101\n"
        "0x0000000000000000 0x0000000000000000 0x0000000000000000\n"
        "0x0000000000000000 0x0000000000000000 0x0000000000000000\n"
        "0x0000000000000000 0x0000000000000000 0x0000000000000000\n"
        "0x0000000000000000 0x0000000000000000 0x0000000000000000\n"
        "0x0000000000000000 0x0000000000000000 0x0000000000000000\n";

    const char *m0_res =
        "0x00000000ff000000 0x00000000ff00ffff 0x0000000000040200\n"
        "0x000000000000f000 0x000000000000f01f 0x0000000000040101\n"
        "0x0000000000000000 0x0000000000000000 0x0000000000000000\n"
        "0x0000000000000000 0x0000000000000000 0x0000000000000000\n"
        "0x0000000000000000 0x0000000000000000 0x0000000000000000\n"
        "0x0000000000000000 0x0000000000000000 0x0000000000000000\n"
        "0x0000000000000000 0x0000000000000000 0x0000000000000000\n";

    const char *m1_res =
        "0x00000000ff100000 0x00000000ff10ffff 0x0000000000040200\n"
        "0x000000000000f100 0x000000000000f11f 0x0000000000040101\n"
        "0x0000000000000000 0x0000000000000000 0x0000000000000000\n"
        "0x0000000000000000 0x0000000000000000 0x0000000000000000\n"
        "0x0000000000000000 0x0000000000000000 0x0000000000000000\n"
        "0x0000000000000000 0x0000000000000000 0x0000000000000000\n"
        "0x0000000000000000 0x0000000000000000 0x0000000000000000\n";

    setup_pci_dev(H_P2_BDF, p2_res, H_P2_IRQ, "0x020000\n", "0x8086\n", "0x100e\n");
    setup_pci_dev(H_P1_BDF, p1_res, H_P1_IRQ, "0x020000\n", "0x8086\n", "0x100f\n");
    setup_pci_dev(H_M0_BDF, m0_res, H_M0_IRQ, "0x020000\n", "0x8086\n", "0x1010\n");
    setup_pci_dev(H_M1_BDF, m1_res, H_M1_IRQ, "0x020000\n", "0x8086\n", "0x1011\n");

    const char *ctrl_files[] = {
        "new_slot", "remove_slot", "bind", "unbind", "permissive",
        "allow_interrupt_control", "allow_msi_enable", "do_flr", NULL
    };
    for (int i = 0; ctrl_files[i]; i++) {
        char path[PATH_MAX];
        snprintf(path, sizeof(path), "%s/drivers/pciback/%s", H_FAKESYS_PCI, ctrl_files[i]);
        write_file(path, "");
    }

    char slots_path[PATH_MAX];
    snprintf(slots_path, sizeof(slots_path), "%s/drivers/pciback/slots", H_FAKESYS_PCI);
    write_file(slots_path, H_P1_BDF "\n" H_P2_BDF "\n" H_M0_BDF "\n" H_M1_BDF "\n");
}

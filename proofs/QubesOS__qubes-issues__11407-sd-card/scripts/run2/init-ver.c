#include <dirent.h>
#include <fcntl.h>
#include <stdarg.h>
#include <stdio.h>
#include <string.h>
#include <sys/mount.h>
#include <sys/reboot.h>
#include <sys/stat.h>
#include <sys/sysmacros.h>
#include <unistd.h>

static int kmsg = -1;

static void say(const char *fmt, ...) {
    char line[2048];
    va_list ap;
    va_start(ap, fmt);
    vsnprintf(line, sizeof(line), fmt, ap);
    va_end(ap);
    fputs(line, stdout);
    fflush(stdout);
    if (kmsg >= 0) {
        char rec[2100];
        int n = snprintf(rec, sizeof(rec), "<2>%s", line);
        if (n > 0 && write(kmsg, rec, (size_t)n) < 0)
            kmsg = -1;
    }
}

static void cat_one(const char *label, const char *path) {
    char buf[1024];
    int fd = open(path, O_RDONLY);
    if (fd < 0) {
        say("%s: (unreadable %s)\n", label, path);
        return;
    }
    ssize_t n = read(fd, buf, sizeof(buf) - 1);
    close(fd);
    if (n < 0) n = 0;
    buf[n] = 0;
    for (char *p = strtok(buf, "\n"); p; p = strtok(NULL, "\n"))
        say("%s: %s\n", label, p);
}

static void show_root_slaves(void) {
    struct stat st;
    if (stat("/", &st) != 0) {
        say("U32VER-ROOT-SLAVES: stat(/) failed\n");
        return;
    }
    unsigned int maj = major(st.st_dev), min = minor(st.st_dev);
    say("U32VER-ROOT-DEV: %u:%u\n", maj, min);
    char spath[256];
    snprintf(spath, sizeof(spath), "/sys/dev/block/%u:%u/slaves", maj, min);
    DIR *d = opendir(spath);
    if (!d) {
        say("U32VER-ROOT-SLAVES: cannot open %s\n", spath);
        return;
    }
    struct dirent *de;
    while ((de = readdir(d)) != NULL) {
        if (de->d_name[0] == '.') continue;
        char dmname_path[1024], dmname[128] = "(none)";
        snprintf(dmname_path, sizeof(dmname_path), "%s/%s/dm/name", spath, de->d_name);
        int fd = open(dmname_path, O_RDONLY);
        if (fd >= 0) {
            ssize_t n = read(fd, dmname, sizeof(dmname) - 1);
            if (n > 0) {
                dmname[n] = 0;
                char *nl = strchr(dmname, '\n');
                if (nl) *nl = 0;
            }
            close(fd);
        }
        say("U32VER-ROOT-SLAVE: %s dm_name=%s\n", de->d_name, dmname);
    }
    closedir(d);
}

static void show_mapper(void) {
    DIR *d = opendir("/dev/mapper");
    if (!d) {
        say("U32VER-MAPPER: (none)\n");
        return;
    }
    struct dirent *de;
    while ((de = readdir(d)) != NULL) {
        if (de->d_name[0] == '.' || strcmp(de->d_name, "control") == 0)
            continue;
        char path[512];
        snprintf(path, sizeof(path), "/dev/mapper/%s", de->d_name);
        if (strncmp(de->d_name, "luks-", 5) == 0) {
            unsigned char buf[1088];
            int fd = open(path, O_RDONLY);
            if (fd >= 0 && read(fd, buf, sizeof(buf)) == (ssize_t)sizeof(buf)) {
                say("U32VER-MAPPER: %s (readable, sector1=\"%.8s\", type=\"%.8s\")\n",
                    de->d_name, (const char *)(buf + 512), (const char *)(buf + 536));
            } else {
                say("U32VER-MAPPER: %s (open/read failed)\n", de->d_name);
            }
            if (fd >= 0) close(fd);
        } else {
            say("U32VER-MAPPER: %s\n", de->d_name);
        }
    }
    closedir(d);
}

int main(void) {
    mkdir("/dev", 0755);
    mount("devtmpfs", "/dev", "devtmpfs", 0, NULL);
    mkdir("/proc", 0755);
    mount("proc", "/proc", "proc", 0, NULL);
    mkdir("/sys", 0755);
    mount("sysfs", "/sys", "sysfs", 0, NULL);
    kmsg = open("/dev/kmsg", O_WRONLY);
    int fd = open("/dev/console", O_RDWR);
    if (fd >= 0) {
        dup2(fd, 0);
        dup2(fd, 1);
        dup2(fd, 2);
    }
    say("\n=== U32VER-INIT: PID %d is /sbin/init from verifier SD card qubes_dom0/root ===\n", (int)getpid());
    cat_one("U32VER-CMDLINE", "/proc/cmdline");
    cat_one("U32VER-HYPERVISOR", "/sys/hypervisor/type");
    cat_one("U32VER-BOOTID", "/proc/sys/kernel/random/boot_id");
    show_root_slaves();
    show_mapper();
    say("=== U32VER-INIT: done, powering off in 45s ===\n");
    fflush(stdout);
    sync();
    sleep(45);
    reboot(RB_POWER_OFF);
    return 0;
}

/*
 * Benign diagnostic /sbin/init for the run 1 "card left in at boot" test.
 * If dom0's initramfs switches root into the SD card, this program runs as dom0's PID 1.
 * It only prints what it can see (markers, kernel command line, device-mapper names,
 * the first bytes of an unlocked LUKS mapping) to the console and the kernel log, waits two minutes
 * so the screen can be captured, and powers the machine off.
 */
#include <dirent.h>
#include <fcntl.h>
#include <stdio.h>
#include <string.h>
#include <sys/mount.h>
#include <sys/reboot.h>
#include <sys/stat.h>
#include <stdarg.h>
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

static void cat_file(const char *label, const char *path) {
    char buf[1024];
    int fd = open(path, O_RDONLY);
    if (fd < 0) {
        say("%s: (cannot open %s)\n", label, path);
        return;
    }
    ssize_t n = read(fd, buf, sizeof(buf) - 1);
    close(fd);
    if (n < 0)
        n = 0;
    buf[n] = 0;
    for (char *line = strtok(buf, "\n"); line; line = strtok(NULL, "\n"))
        say("%s: %s\n", label, line);
    if (n == 0)
        say("%s: (empty)\n", label);
}

static void show_mapper(void) {
    DIR *d = opendir("/dev/mapper");
    struct dirent *de;
    if (!d) {
        say("U32-MAPPER: (no /dev/mapper)\n");
        return;
    }
    while ((de = readdir(d)) != NULL) {
        char path[512];
        unsigned char head[1088];
        if (de->d_name[0] == '.' || strcmp(de->d_name, "control") == 0)
            continue;
        snprintf(path, sizeof(path), "/dev/mapper/%s", de->d_name);
        say("U32-MAPPER: %s", de->d_name);
        if (strncmp(de->d_name, "luks-", 5) == 0) {
            int fd = open(path, O_RDONLY);
            if (fd >= 0 && read(fd, head, sizeof(head)) == (ssize_t)sizeof(head)) {
                /* An LVM2 PV label ("LABELONE" ... "LVM2 001") at sector 1 shows the mapping is decrypted. */
                say(" (readable, sector 1 starts with \"%.8s\", type \"%.8s\")",
                       (const char *)head + 512, (const char *)head + 536);
            }
            if (fd >= 0)
                close(fd);
        }
        say("\n");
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
    say("\n=== U32-INIT: PID %d is /sbin/init from the SD card's qubes_dom0/root ===\n", (int)getpid());
    cat_file("U32-CMDLINE", "/proc/cmdline");
    cat_file("U32-HYPERVISOR", "/sys/hypervisor/type");
    cat_file("U32-BOOTID", "/proc/sys/kernel/random/boot_id");
    cat_file("U32-ROOT-MOUNT", "/proc/self/mountinfo");
    show_mapper();
    say("=== U32-INIT: done, powering off ===\n");
    fflush(stdout);
    sync();
    sleep(120);
    reboot(RB_POWER_OFF);
    return 0;
}

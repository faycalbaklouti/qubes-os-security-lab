/* Test init for a root filesystem on a test disk: writes the text of /marker,
 * the device its root is mounted from and the device-mapper table to the
 * kernel log, then powers the machine off. */
#include <dirent.h>
#include <fcntl.h>
#include <stdio.h>
#include <string.h>
#include <sys/mount.h>
#include <sys/reboot.h>
#include <unistd.h>

static int kmsg = -1;

static void say(const char *text)
{
    char line[900];
    int n = snprintf(line, sizeof(line), "<1>TEST-INIT: %s\n", text);

    if (kmsg >= 0 && n > 0 && write(kmsg, line, (size_t)n) < 0)
        return;
}

static void read_line(const char *path, char *buf, size_t size)
{
    int fd = open(path, O_RDONLY);
    ssize_t n = fd < 0 ? -1 : read(fd, buf, size - 1);

    if (fd >= 0)
        close(fd);
    buf[n > 0 ? n : 0] = 0;
    buf[strcspn(buf, "\n")] = 0;
}

int main(void)
{
    char marker[200], name[200], uuid[300], path[300], text[800], buf[8192];
    struct dirent *entry, *slave;
    DIR *block, *slaves;
    ssize_t n;
    char *line;
    int fd, i;

    mount("proc", "/proc", "proc", 0, NULL);
    mount("sysfs", "/sys", "sysfs", 0, NULL);
    kmsg = open("/dev/kmsg", O_WRONLY);
    read_line("/marker", marker, sizeof(marker));
    for (i = 0; i < 3; i++) {
        snprintf(text, sizeof(text), "running as init from %s", marker);
        say(text);
        sleep(1);
    }
    fd = open("/proc/self/mountinfo", O_RDONLY);
    if (fd >= 0 && (n = read(fd, buf, sizeof(buf) - 1)) > 0) {
        buf[n] = 0;
        for (line = strtok(buf, "\n"); line; line = strtok(NULL, "\n"))
            if (strstr(line, " / / ")) {
                snprintf(text, sizeof(text), "root mount: %.700s", line);
                say(text);
            }
    }
    block = opendir("/sys/block");
    while (block && (entry = readdir(block))) {
        if (strncmp(entry->d_name, "dm-", 3))
            continue;
        snprintf(path, sizeof(path), "/sys/block/%s/dm/name", entry->d_name);
        read_line(path, name, sizeof(name));
        snprintf(path, sizeof(path), "/sys/block/%s/dm/uuid", entry->d_name);
        read_line(path, uuid, sizeof(uuid));
        n = snprintf(text, sizeof(text), "%s is %s (%.120s) on", entry->d_name, name, uuid);
        snprintf(path, sizeof(path), "/sys/block/%s/slaves", entry->d_name);
        slaves = opendir(path);
        while (slaves && (slave = readdir(slaves)))
            if (slave->d_name[0] != '.' && n < (ssize_t)sizeof(text) - 40)
                n += snprintf(text + n, sizeof(text) - (size_t)n, " %.30s", slave->d_name);
        if (slaves)
            closedir(slaves);
        say(text);
    }
    say("done, powering off");
    sync();
    sleep(3);
    reboot(RB_POWER_OFF);
    return 0;
}

/* REV-255-UKI test init for the conflicting root LV on the second disk:
 * logs a marker and the mounted root to the kernel log, then powers off. */
#include <fcntl.h>
#include <stdio.h>
#include <string.h>
#include <sys/mount.h>
#include <sys/reboot.h>
#include <unistd.h>

static void kmsg(int fd, const char *s)
{
    if (fd >= 0 && write(fd, s, strlen(s)) < 0)
        return;
}

int main(void)
{
    char buf[8192], line[700];
    ssize_t n;
    int fd, mi, i;

    mount("proc", "/proc", "proc", 0, NULL);
    fd = open("/dev/kmsg", O_WRONLY);
    for (i = 0; i < 3; i++) {
        kmsg(fd, "<1>R255-TEST-ROOT-INIT: /sbin/init of the unencrypted qubes_dom0/root on the test disk is running as dom0 init\n");
        sleep(1);
    }
    mi = open("/proc/self/mountinfo", O_RDONLY);
    if (mi >= 0 && (n = read(mi, buf, sizeof(buf) - 1)) > 0) {
        char *l;
        buf[n] = 0;
        for (l = strtok(buf, "\n"); l; l = strtok(NULL, "\n"))
            if (strstr(l, " / / ")) {
                snprintf(line, sizeof(line), "<1>R255-TEST-ROOT-MOUNT: %.600s\n", l);
                kmsg(fd, line);
            }
    }
    sync();
    sleep(5);
    reboot(RB_POWER_OFF);
    return 0;
}

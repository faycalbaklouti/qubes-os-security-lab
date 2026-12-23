#define _GNU_SOURCE
#include <stdio.h>
#include <stdint.h>
#include <stdlib.h>
#include <string.h>
#include <unistd.h>
#include <sys/socket.h>
#include <sys/wait.h>
#include <linux/input.h>

int process_events(int fd);

static void send_ev(int fd, uint16_t type, uint16_t code, int32_t value) {
    struct input_event ev;
    memset(&ev, 0, sizeof(ev));
    ev.type = type;
    ev.code = code;
    ev.value = value;
    ssize_t n = write(fd, &ev, sizeof(ev));
    if (n != (ssize_t)sizeof(ev)) {
        perror("write ev");
        exit(2);
    }
}

int main(void) {
    int in_pipe[2];
    int dev_sv[2];
    if (pipe(in_pipe) != 0 || socketpair(AF_UNIX, SOCK_STREAM, 0, dev_sv) != 0) {
        perror("pipe/socketpair");
        return 2;
    }

    pid_t pid = fork();
    if (pid == 0) {
        close(in_pipe[1]);
        close(dev_sv[1]);
        if (dup2(in_pipe[0], 0) < 0) _exit(3);
        close(in_pipe[0]);
        int rc = process_events(dev_sv[0]);
        close(dev_sv[0]);
        _exit(rc == 0 ? 0 : 1);
    }

    close(in_pipe[0]);
    close(dev_sv[0]);

    struct { const char *name; uint16_t type; uint16_t code; int32_t val; } cases[] = {
        { "EV_KEY/KEY_POWER_DOWN", EV_KEY, KEY_POWER, 1 },
        { "EV_KEY/KEY_A_DOWN",     EV_KEY, KEY_A,     1 },
        { "EV_REP/REP_DELAY",      EV_REP, REP_DELAY, 10 },
        { "EV_REP/REP_PERIOD",     EV_REP, REP_PERIOD, 5 },
        { "EV_SND/SND_BELL",       EV_SND, SND_BELL,  1 },
        { "EV_LED/LED_CAPSL_CTRL", EV_LED, LED_CAPSL, 1 },
    };
    size_t ncases = sizeof(cases) / sizeof(cases[0]);
    for (size_t i = 0; i < ncases; i++) {
        send_ev(in_pipe[1], cases[i].type, cases[i].code, cases[i].val);
    }
    close(in_pipe[1]);

    size_t received = 0;
    struct input_event got;
    while (read(dev_sv[1], &got, sizeof(got)) == (ssize_t)sizeof(got)) {
        const char *label = received < ncases ? cases[received].name : "EXTRA";
        int exact = received < ncases &&
            got.type == cases[received].type &&
            got.code == cases[received].code &&
            got.value == cases[received].val;
        printf("FORWARDED[%zu] %-22s | type=0x%02x code=%u value=%d | exact_verbatim=%d\n",
               received, label, got.type, got.code, got.value, exact);
        received++;
    }
    close(dev_sv[1]);

    int st = 0;
    waitpid(pid, &st, 0);
    printf("SUMMARY: sent=%zu forwarded_unfiltered=%zu child_exit=%d\n",
           ncases, received, WIFEXITED(st) ? WEXITSTATUS(st) : -1);
    return (received == ncases) ? 0 : 1;
}

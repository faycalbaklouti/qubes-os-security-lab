/* l2pa_guest: test stand-in for the qube side of the Qubes audio vchans
 * (ports 4713 playback, 4714 record/control), used to drive dom0's
 * pacat-simple-vchan the way a compromised qube can.
 *
 * usage:
 *   l2pa_guest mic <slow_secs> <fast_secs> [chunk]   (chunk 0 = stalled reader)
 *      send SOURCE_START, read recorded PCM at 64 B per 100 ms for slow_secs
 *      (stalled reader), then read as fast as possible for fast_secs.
 *      Prints a line every 0.5 s: bytes received in total, of 0x11, of 0x5A.
 *   l2pa_guest flood <n_uncork> [rounds] [pause_secs]
 *      send n UNCORK commands per round, wait pause_secs after each round
 *      (prints "ROUND <r> SENT <n> UNCORK at <t> s"), then wait 5 s.
 *   l2pa_guest postdrain [cork|uncork]
 *      write 1 s of silence on playback, close the playback vchan, then send
 *      only CORK, only UNCORK, or (default) both alternately on the record
 *      vchan for 3 s.
 */
#include <libvchan.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <stdint.h>
#include <unistd.h>
#include <time.h>

#define SRC_START 0x00010001u
#define SRC_STOP  0x00010000u
#define CORK      0x00020000u
#define UNCORK    0x00020001u

static double now(void) { struct timespec t; clock_gettime(CLOCK_MONOTONIC, &t); return t.tv_sec + t.tv_nsec / 1e9; }
static double t0;

static void wait_conn(libvchan_t *v, const char *n) {
    while (libvchan_is_open(v) == VCHAN_WAITING)
        libvchan_wait(v);
    printf("CONNECTED %s state=%d\n", n, libvchan_is_open(v)); fflush(stdout);
}

static int send_cmd(libvchan_t *rec, uint32_t c) {
    return libvchan_send(rec, &c, sizeof(c)) == sizeof(c) ? 0 : -1;
}

int main(int argc, char **argv) {
    if (argc < 2) return 2;
    setvbuf(stdout, NULL, _IOLBF, 0);
    libvchan_t *play = libvchan_server_init(0, 4713, 128, 65536);
    libvchan_t *rec = libvchan_server_init(0, 4714, 65536, 4096);
    if (!play || !rec) { perror("libvchan_server_init"); return 1; }
    printf("VCHAN_SERVERS_READY mode=%s\n", argv[1]);
    wait_conn(play, "play");
    wait_conn(rec, "rec");
    t0 = now();

    if (!strcmp(argv[1], "mic") && argc >= 4) {
        double slow = atof(argv[2]), fast = atof(argv[3]);
        int chunk = argc >= 5 ? atoi(argv[4]) : 64;
        unsigned long tot = 0, n11 = 0, n5a = 0;
        static unsigned char buf[65536];
        double next = 0.5;
        send_cmd(rec, SRC_START);
        printf("SENT SOURCE_START\n");
        while (now() - t0 < slow + fast) {
            int fastp = now() - t0 >= slow;
            int avail = libvchan_data_ready(rec);
            if (avail < 0) { printf("vchan closed\n"); break; }
            int want = fastp ? (avail > (int)sizeof(buf) ? (int)sizeof(buf) : avail) : (avail > chunk ? chunk : avail);
            if (want > 0) {
                int r = libvchan_read(rec, buf, want);
                if (r < 0) { printf("read error\n"); break; }
                for (int i = 0; i < r; i++) { if (buf[i] == 0x11) n11++; else if (buf[i] == 0x5a) n5a++; }
                tot += r;
            }
            if (now() - t0 >= next) {
                printf("T %.1f %s total=%lu x11=%lu x5a=%lu ring=%d\n", now() - t0, fastp ? "fast" : "slow", tot, n11, n5a, libvchan_data_ready(rec));
                next += 0.5;
            }
            usleep(fastp ? 2000 : 100000);
        }
        send_cmd(rec, SRC_STOP);
        printf("RESULT total=%lu x11=%lu x5a=%lu\n", tot, n11, n5a);
    } else if (!strcmp(argv[1], "flood") && argc >= 3) {
        long n = atol(argv[2]), total = 0;
        int rounds = argc >= 4 ? atoi(argv[3]) : 1;
        double pause = argc >= 5 ? atof(argv[4]) : 0;
        static uint32_t cmds[1024];
        for (int i = 0; i < 1024; i++) cmds[i] = UNCORK;
        for (int r = 1; r <= rounds; r++) {
            long sent = 0;
            while (sent < n) {
                long k = n - sent > 1024 ? 1024 : n - sent;
                if (libvchan_send(rec, cmds, k * 4) != k * 4) { printf("send failed at %ld\n", sent); break; }
                sent += k;
            }
            total += sent;
            printf("ROUND %d SENT %ld UNCORK at %.2f s\n", r, sent, now() - t0);
            if (pause > 0)
                usleep((useconds_t)(pause * 1e6));
        }
        printf("SENT %ld UNCORK in %.2f s\n", total, now() - t0);
        sleep(5);
    } else if (!strcmp(argv[1], "postdrain")) {
        const char *which = argc >= 3 ? argv[2] : "both";
        static char silence[176400];
        memset(silence, 0, sizeof(silence));
        send_cmd(rec, UNCORK);
        int w = libvchan_send(play, silence, 65536);
        printf("WROTE playback %d bytes\n", w);
        usleep(300000);
        libvchan_close(play);
        printf("CLOSED playback vchan at %.2f s\n", now() - t0);
        int k = 0;
        while (now() - t0 < 4.0) {
            uint32_t c = !strcmp(which, "cork") ? CORK : !strcmp(which, "uncork") ? UNCORK : (k & 1) ? UNCORK : CORK;
            k++;
            if (send_cmd(rec, c) < 0) { printf("record vchan closed after %d commands at %.2f s\n", k, now() - t0); break; }
            usleep(2000);
        }
        printf("SENT %d %s commands after close\n", k, which);
    }
    printf("EXIT\n");
    return 0;
}

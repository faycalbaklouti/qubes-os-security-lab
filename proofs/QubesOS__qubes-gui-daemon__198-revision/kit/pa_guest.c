/* pa_guest: test stand-in for the qube side of the Qubes audio vchans
 * (ports 4713 playback, 4714 record/control), driving dom0's pacat-simple-vchan.
 *
 * usage:
 *   pa_guest mic <slow_secs> <fast_secs> [chunk]
 *      send SOURCE_START, read recorded audio at <chunk> bytes per 100 ms for
 *      slow_secs (chunk 0 = no reads at all), then as fast as possible for
 *      fast_secs. Counts bytes of value 0x11 and 0x5A.
 *   pa_guest ramp <slow_secs> <stall_secs> <fast_secs> <chunk>
 *      like mic, with a phase that reads nothing between the slow and the
 *      fast phase. Checks the left channel of the s16le stereo stream, which
 *      dom0 fills with a triangle wave: a step larger than 64 between two
 *      frames means lost or repeated audio. Prints the bytes per 0.5 s.
 *   PA_GUEST_RINGS=legacy in the environment: the vchan ring sizes of the
 *   PulseAudio agent (pulse/module-vchan-sink.c: record ring 8192 bytes)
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

static double now(void) { struct timespec t; clock_gettime(CLOCK_MONOTONIC, &t); return t.tv_sec + t.tv_nsec / 1e9; }

static void wait_conn(libvchan_t *v, const char *n) {
    while (libvchan_is_open(v) == VCHAN_WAITING)
        libvchan_wait(v);
    printf("CONNECTED %s state=%d\n", n, libvchan_is_open(v));
}

static int send_cmd(libvchan_t *rec, uint32_t c) {
    return libvchan_send(rec, &c, sizeof(c)) == sizeof(c) ? 0 : -1;
}

int main(int argc, char **argv) {
    if (argc < 2) return 2;
    setvbuf(stdout, NULL, _IOLBF, 0);
    const char *rings = getenv("PA_GUEST_RINGS");
    int legacy = rings && !strcmp(rings, "legacy");
    libvchan_t *play = libvchan_server_init(0, 4713, 128, legacy ? 8192 : 65536);
    libvchan_t *rec = libvchan_server_init(0, 4714, legacy ? 8192 : 65536, legacy ? 128 : 4096);
    if (!play || !rec) { perror("libvchan_server_init"); return 1; }
    printf("VCHAN_SERVERS_READY mode=%s rings=%s\n", argv[1], legacy ? "legacy" : "default");
    wait_conn(play, "play");
    wait_conn(rec, "rec");
    double t0 = now();
    int ramp = !strcmp(argv[1], "ramp");
    if (!(ramp && argc >= 6) && !(!strcmp(argv[1], "mic") && argc >= 4))
        return 2;
    double slow = atof(argv[2]);
    double stall = ramp ? atof(argv[3]) : 0;
    double fast = atof(argv[ramp ? 4 : 3]);
    int chunk = ramp ? atoi(argv[5]) : (argc >= 5 ? atoi(argv[4]) : 64);
    unsigned long tot = 0, n11 = 0, n5a = 0, frames = 0, jumps = 0, last_tot = 0;
    static unsigned char buf[65536];
    unsigned char fr[4];
    int frn = 0, have_prev = 0;
    int16_t prev = 0;
    double next = 0.5;
    send_cmd(rec, SRC_START);
    printf("SENT SOURCE_START\n");
    while (now() - t0 < slow + stall + fast) {
        double t = now() - t0;
        const char *ph = t < slow ? "slow" : t < slow + stall ? "stall" : "fast";
        int avail = libvchan_data_ready(rec);
        if (avail < 0) { printf("vchan closed\n"); break; }
        int want = 0;
        if (ph[0] == 'f')
            want = avail > (int)sizeof(buf) ? (int)sizeof(buf) : avail;
        else if (ph[1] == 'l')
            want = avail > chunk ? chunk : avail;
        if (want > 0) {
            int r = libvchan_read(rec, buf, want);
            if (r < 0) { printf("read error\n"); break; }
            for (int i = 0; i < r; i++) {
                if (buf[i] == 0x11) n11++; else if (buf[i] == 0x5a) n5a++;
                fr[frn++] = buf[i];
                if (frn == 4) {
                    int16_t l = (int16_t)(fr[0] | fr[1] << 8);
                    int d = l - prev;
                    if (have_prev && (d > 64 || d < -64)) {
                        jumps++;
                        if (ramp && jumps <= 10)
                            printf("JUMP at frame %lu (%.2f s, %s): %d -> %d\n", frames, t, ph, prev, l);
                    }
                    prev = l; have_prev = 1; frames++; frn = 0;
                }
            }
            tot += r;
        }
        if (t >= next) {
            printf("T %.1f %s total=%lu (+%lu) x11=%lu x5a=%lu ring=%d\n", t, ph, tot, tot - last_tot, n11, n5a, libvchan_data_ready(rec));
            last_tot = tot;
            next += 0.5;
        }
        usleep(ph[0] == 'f' ? 2000 : 100000);
    }
    send_cmd(rec, SRC_STOP);
    printf("RESULT total=%lu x11=%lu x5a=%lu frames=%lu jumps=%lu\n", tot, n11, n5a, frames, jumps);
    libvchan_close(rec);
    libvchan_close(play);
    printf("EXIT\n");
    return 0;
}

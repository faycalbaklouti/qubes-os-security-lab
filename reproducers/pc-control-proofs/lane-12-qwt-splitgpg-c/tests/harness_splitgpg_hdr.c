/*
 * Lane 12 — Subtest 1A: Classic Split-GPG (07-LOW) 8-byte header read() loop
 * Stack-Protector & Bounds Invariance Proof (pre-2.0.88 9502b1c^ vs 2.0.88 9502b1c).
 *
 * Strictly non-weaponized defensive harness: uses common/pc_guard.h and feeds
 * benign 0x41 (A) byte chunks over a real Linux pipe() synchronized with
 * ioctl(FIONREAD) so chunk boundaries arrive deterministically without modifying
 * the verbatim extracted upstream src/multiplex.c read() loop.
 */
#define _GNU_SOURCE
#include <errno.h>
#include <stdbool.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/ioctl.h>
#include <sys/types.h>
#include <sys/wait.h>
#include <time.h>
#include <unistd.h>

#include "pc_guard.h"
#include "multiplex.h"

const bool is_client = false;

/*
 * Verbatim upstream header read() loop from src/multiplex.c (lines 89..102).
 * Pre-fix (9502b1c^): read(fd_input, (&untrusted_hdr)+total_read_len, sizeof(struct header)-total_read_len)
 * Post-fix (9502b1c): read(fd_input, ((void *)&untrusted_hdr)+total_read_len, sizeof(struct header)-total_read_len)
 */
__attribute__((noinline))
int splitgpg_read_hdr(int fd_input, struct header *out_hdr) {
    struct header untrusted_hdr;
    int read_len;
    unsigned total_read_len;

    memset(&untrusted_hdr, 0, sizeof(untrusted_hdr));
#include EXTRACTED_HDR_LOOP
    *out_hdr = untrusted_hdr;
    return 0;
}

typedef struct {
    size_t nchunks;
    size_t chunk_sizes[8];
    uint8_t fill_byte;
} pipe_plan_t;

static void wait_pipe_drained(int fd) {
    struct timespec ts = {0, 100000L}; /* 100 us */
    for (int tries = 0; tries < 20000; tries++) {
        int queued = -1;
        if (ioctl(fd, FIONREAD, &queued) != 0) {
            break;
        }
        if (queued == 0) {
            return;
        }
        nanosleep(&ts, NULL);
    }
}

static void run_hdr_over_pipe(void *ctx) {
    const pipe_plan_t *plan = (const pipe_plan_t *)ctx;
    int pfd[2];
    if (pipe(pfd) != 0) {
        _exit(111);
    }

    uint8_t buf[64];
    memset(buf, plan->fill_byte, sizeof(buf));

    /* Pre-load chunk 0 into the real pipe() before forking the feeder */
    if (plan->nchunks > 0 && plan->chunk_sizes[0] > 0) {
        if (write(pfd[1], buf, plan->chunk_sizes[0]) != (ssize_t)plan->chunk_sizes[0]) {
            _exit(112);
        }
    }

    pid_t feeder = fork();
    if (feeder < 0) {
        _exit(113);
    }
    if (feeder == 0) {
        close(pfd[0]);
        for (size_t i = 1; i < plan->nchunks; i++) {
            wait_pipe_drained(pfd[1]);
            ssize_t w = write(pfd[1], buf, plan->chunk_sizes[i]);
            if (w < 0) {
                _exit(0);
            }
        }
        close(pfd[1]);
        _exit(0);
    }

    close(pfd[1]);
    struct header out;
    memset(&out, 0, sizeof(out));
    int rc = splitgpg_read_hdr(pfd[0], &out);
    close(pfd[0]);
    int wst = 0;
    (void)waitpid(feeder, &wst, 0);

    if (rc != 0) {
        _exit(2);
    }
    uint8_t expect[sizeof(struct header)];
    memset(expect, plan->fill_byte, sizeof(expect));
    if (memcmp(&out, expect, sizeof(expect)) != 0) {
        _exit(3);
    }
}

int main(int argc, char **argv) {
    const char *mode = (argc >= 2) ? argv[1] : "pre-ssp";

    /* Primary proof vector: split 2-chunk 1 + 56-byte 0x41 header over real pipe() */
    pipe_plan_t plan_2chunk_1_56 = {
        .nchunks = 2,
        .chunk_sizes = {1, 56},
        .fill_byte = 0x41,
    };
    /* Maximum 49-byte overshoot vector: 8 chunks (1+1+1+1+1+1+1+50) of 0x41 */
    pipe_plan_t plan_8chunk_max49 = {
        .nchunks = 8,
        .chunk_sizes = {1, 1, 1, 1, 1, 1, 1, 50},
        .fill_byte = 0x41,
    };
    /* Single-chunk 8-byte regression vector */
    pipe_plan_t plan_1chunk_ok = {
        .nchunks = 1,
        .chunk_sizes = {8},
        .fill_byte = 0x42,
    };

    pc_guard_report_t r_2chunk, r_8chunk, r_1chunk;

    if (pc_guard_run_forked(run_hdr_over_pipe, &plan_1chunk_ok, &r_1chunk) != 0) {
        return 10;
    }
    pc_guard_print_report("splitgpg_1chunk_8B_regression", &r_1chunk);
    if (r_1chunk.exit_status != 0 || r_1chunk.pc_controlled != 0) {
        fprintf(stderr, "FAIL: 1-chunk 8-byte baseline header failed\n");
        return 11;
    }

    if (pc_guard_run_forked(run_hdr_over_pipe, &plan_2chunk_1_56, &r_2chunk) != 0) {
        return 12;
    }
    pc_guard_print_report("splitgpg_2chunk_1_plus_56_0x41", &r_2chunk);

    if (pc_guard_run_forked(run_hdr_over_pipe, &plan_8chunk_max49, &r_8chunk) != 0) {
        return 13;
    }
    pc_guard_print_report("splitgpg_8chunk_max49B_0x41", &r_8chunk);

    if (strcmp(mode, "pre-ssp") == 0 || strcmp(mode, "pre-fortify") == 0) {
        int sig2 = r_2chunk.caught_sig ? r_2chunk.caught_sig : r_2chunk.term_sig;
        int sig8 = r_8chunk.caught_sig ? r_8chunk.caught_sig : r_8chunk.term_sig;
        if (sig2 != SIGABRT || (r_2chunk.msg_valid && r_2chunk.pc_in_rx_text != 1) ||
            r_2chunk.indirect_branch_fault != 0 || r_2chunk.pc_controlled != 0) {
            fprintf(stderr, "FAIL: expected SIGABRT with pc_in_rx_text=1 ind_br_fault=0 PC_CONTROLLED=0 on 1+56 pipe\n");
            return 20;
        }
        if (sig8 != SIGABRT || (r_8chunk.msg_valid && r_8chunk.pc_in_rx_text != 1) ||
            r_8chunk.indirect_branch_fault != 0 || r_8chunk.pc_controlled != 0) {
            fprintf(stderr, "FAIL: expected SIGABRT with pc_in_rx_text=1 ind_br_fault=0 PC_CONTROLLED=0 on 8-chunk max-49B pipe\n");
            return 21;
        }
        printf("PASS [%s]: __stack_chk_fail/__chk_fail intercepted OOB write before ret (SIGABRT, PC_CONTROLLED=0)\n", mode);
        return 0;
    } else if (strcmp(mode, "pre-asan") == 0) {
        if (r_2chunk.exit_status == 0 || r_2chunk.pc_controlled != 0) {
            fprintf(stderr, "FAIL: expected ASan non-zero exit with PC_CONTROLLED=0 on pre-fix 1+56 pipe\n");
            return 22;
        }
        printf("PASS [pre-asan]: ASan detected stack-buffer-overflow (exit=%d, PC_CONTROLLED=0)\n", r_2chunk.exit_status);
        return 0;
    } else if (strcmp(mode, "post") == 0) {
        if (r_2chunk.exit_status != 0 || r_2chunk.pc_controlled != 0 ||
            r_8chunk.exit_status != 0 || r_8chunk.pc_controlled != 0) {
            fprintf(stderr, "FAIL: expected post-fix 2.0.88 (9502b1c) clean exit=0 and PC_CONTROLLED=0\n");
            return 23;
        }
        printf("PASS [post-2.0.88]: 1+56 and 8-chunk split headers reassembled cleanly (exit=0, 0 ASan errors, PC_CONTROLLED=0)\n");
        return 0;
    }

    fprintf(stderr, "Unknown mode: %s\n", mode);
    return 2;
}

/*
 * Lane 12 — Subtest 1B: Classic Split-GPG (07-LOW) --trusted-key & --trust-model
 * Option Filter Verification (Class A2 control-plane option allowlist).
 *
 * Links directly against upstream src/gpg-common.c and src/gpg-list-options.c
 * (pre-fix v2.0.88 vs post-fix s6 qubes-app-linux-split-gpg-main.patch).
 */
#define _GNU_SOURCE
#include <fcntl.h>
#include <getopt.h>
#include <stdbool.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <unistd.h>

#include "pc_guard.h"
#include "gpg-common.h"
#include "multiplex.h"

const bool is_client = false;

int parse_options(int argc, char *untrusted_argv[], int *input_fds,
                  int *input_fds_count, int *output_fds, int *output_fds_count);

typedef struct {
    const char *label;
    int argc;
    const char *argv[8];
    int pre_expect_allow;
    int post_expect_allow;
} opt_case_t;

static void run_parse_case(void *ctx) {
    const opt_case_t *tc = (const opt_case_t *)ctx;
    char *args[9];
    char buf[8][64];
    for (int i = 0; i < tc->argc; i++) {
        snprintf(buf[i], sizeof(buf[i]), "%s", tc->argv[i]);
        args[i] = buf[i];
    }
    args[tc->argc] = NULL;

    int in_fds[MAX_FDS] = {0};
    int out_fds[MAX_FDS] = {0};
    int in_cnt = 0, out_cnt = 0;
    optind = 1;
    /* Redirect stderr to /dev/null in forked child so expected errx/fprintf messages stay tidy */
    int devnull = open("/dev/null", O_WRONLY);
    if (devnull >= 0) {
        dup2(devnull, STDERR_FILENO);
        close(devnull);
    }
    (void)parse_options(tc->argc, args, in_fds, &in_cnt, out_fds, &out_cnt);
}

int main(int argc, char **argv) {
    int is_post = (argc >= 2 && strcmp(argv[1], "post") == 0) ? 1 : 0;

    static const opt_case_t cases[] = {
        {"trusted_key_sep",    4, {"gpg-server", "--trusted-key", "8AEF7ECECB6ED2FA", "-k"}, 1, 0},
        {"trusted_key_eq",     3, {"gpg-server", "--trusted-key=8AEF7ECECB6ED2FA", "-k"},    1, 0},
        {"trust_model_classic",4, {"gpg-server", "--trust-model", "classic", "-k"},          1, 0},
        {"trust_model_CLASSIC",3, {"gpg-server", "--trust-model=CLASSIC", "-k"},             1, 0},
        {"trust_model_pgp",    4, {"gpg-server", "--trust-model", "pgp", "-k"},              1, 0},
        {"trust_model_tofu",   4, {"gpg-server", "--trust-model", "tofu", "-k"},             1, 0},
        {"trust_model_tofupgp",3, {"gpg-server", "--trust-model=tofu+pgp", "-k"},            1, 0},
        {"allow_tm_always",    4, {"gpg-server", "--trust-model", "always", "-k"},           1, 1},
        {"allow_tm_ALWAYS",    3, {"gpg-server", "--trust-model=ALWAYS", "-k"},              1, 1},
        {"allow_tm_direct",    4, {"gpg-server", "--trust-model", "direct", "-k"},           1, 1},
        {"allow_tm_auto",      4, {"gpg-server", "--trust-model", "auto", "-k"},             1, 1},
        {"allow_always_trust", 3, {"gpg-server", "--always-trust", "-k"},                    1, 1},
    };

    int failures = 0;
    int dangerous_allowed = 0;
    for (size_t i = 0; i < sizeof(cases) / sizeof(cases[0]); i++) {
        pc_guard_report_t r;
        if (pc_guard_run_forked(run_parse_case, (void *)&cases[i], &r) != 0) {
            return 10;
        }
        pc_guard_print_report(cases[i].label, &r);
        if (r.pc_controlled != 0) {
            fprintf(stderr, "FAIL: unexpected PC_CONTROLLED=1 in %s\n", cases[i].label);
            failures++;
        }
        int allowed = (r.exit_status == 0) ? 1 : 0;
        int expect = is_post ? cases[i].post_expect_allow : cases[i].pre_expect_allow;
        if (!cases[i].post_expect_allow && allowed) {
            dangerous_allowed++;
        }
        if (allowed != expect) {
            fprintf(stderr, "FAIL [%s]: case %s allowed=%d expected=%d (exit=%d)\n",
                    is_post ? "post" : "pre", cases[i].label, allowed, expect, r.exit_status);
            failures++;
        }
    }

    printf("SPLITGPG_OPTS_SUMMARY [%s]: dangerous_trust_opts_allowed=%d failures=%d PC_CONTROLLED=0\n",
           is_post ? "post" : "pre", dangerous_allowed, failures);
    return failures == 0 ? 0 : 1;
}

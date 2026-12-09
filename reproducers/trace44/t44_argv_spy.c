#define _GNU_SOURCE
#include <stdio.h>
#include <string.h>

static int saved_argc;
static char **saved_argv;
static size_t orig_lens[32];

static int init_spy(int argc, char **argv, char **envp) {
    (void)envp;
    saved_argc = argc;
    saved_argv = argv;
    for (int i = 0; i < argc && i < 32; i++)
        orig_lens[i] = strlen(argv[i]);
    return 0;
}

__attribute__((section(".init_array"), used))
static typeof(&init_spy) init_spy_ptr = init_spy;

__attribute__((destructor))
static void fini_spy(void) {
    for (int i = 1; i < saved_argc && i < 32; i++) {
        if (strcmp(saved_argv[i - 1], "-e") == 0 || strcmp(saved_argv[i - 1], "--default") == 0) {
            unsigned char term = (unsigned char)saved_argv[i][orig_lens[i]];
            size_t now_len = strlen(saved_argv[i]);
            fprintf(stderr, "[ARGV-SPY] optarg_idx=%d orig_len=%zu now_len=%zu byte_at_orig_nul=0x%02x nul_corrupted=%d\n",
                    i, orig_lens[i], now_len, (unsigned)term, term != 0 ? 1 : 0);
            fflush(stderr);
        }
    }
}

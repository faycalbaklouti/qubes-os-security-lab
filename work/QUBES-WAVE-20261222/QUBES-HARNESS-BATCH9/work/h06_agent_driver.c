#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <unistd.h>

#include "h06_xenvchan_ring.h"

#define main qrexec_agent_orig_main
#include "qrexec-agent.c"
#undef main

static void h06_agent_on_exit(void) {
    if (ctrl_vchan) {
        h06_mark_peer_closed(ctrl_vchan);
    }
}

int main(int argc, char **argv) {
    if (argc < 5) {
        fprintf(stderr, "Usage: %s <shm_path> <order> <rfd> <wfd>\n", argv[0]);
        return 2;
    }
    const char *shm_path = argv[1];
    int order = atoi(argv[2]);
    int rfd = atoi(argv[3]);
    int wfd = atoi(argv[4]);

    atexit(h06_agent_on_exit);
    ctrl_vchan = h06_attach_shm_vchan(shm_path, order, true, rfd, wfd);
    printf("VICTIM_AGENT_READY order=%d ring=%u\n", order, 1U << order);
    fflush(stdout);

    handle_server_cmd();
    printf("VICTIM_AGENT_SURVIVED\n");
    fflush(stdout);
    libvchan_close(ctrl_vchan);
    ctrl_vchan = NULL;
    return 0;
}

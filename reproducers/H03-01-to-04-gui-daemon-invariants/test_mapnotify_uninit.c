#include <assert.h>
#include <fcntl.h>
#include <stdbool.h>
#include <stdint.h>
#include <stdio.h>
#include <string.h>
#include <unistd.h>

struct msg_hdr {
    uint32_t type;
    uint32_t window;
    uint32_t untrusted_len;
};

struct msg_map_info {
    uint32_t transient_for;
    uint32_t override_redirect;
} __attribute__((may_alias));

#define MSG_MAP 132

static int sink_fd = -1;

static void mock_real_write_message(const char *hdr, size_t hsize, const char *data, size_t dsize) {
    /* write() syscall checks MSan shadow of every transmitted byte */
    ssize_t r1 = write(sink_fd, hdr, hsize);
    ssize_t r2 = write(sink_fd, data, dsize);
    assert(r1 == (ssize_t)hsize && r2 == (ssize_t)dsize);
}

/* Leave realistic caller stack residue before process_xevent_mapnotify runs */
__attribute__((noinline)) static void prior_stack_frame(uint64_t secret_ptr) {
    volatile uint64_t residue[8];
    for (int i = 0; i < 8; i++) residue[i] = secret_ptr + (uint64_t)i;
    (void)residue;
}

/* Verbatim message serialization from gui-daemon/xside.c:2747-2753 */
__attribute__((noinline)) static void mapnotify_send_unpatched(uint32_t remote_winid, uint32_t ovr) {
    struct msg_hdr hdr;
    struct msg_map_info map_info;
    map_info.override_redirect = ovr;
    hdr.type = MSG_MAP;
    hdr.window = remote_winid;
    hdr.untrusted_len = sizeof(map_info);
    mock_real_write_message((const char *)&hdr, sizeof(hdr), (const char *)&map_info, sizeof(map_info));
}

__attribute__((noinline)) static void mapnotify_send_fixed(uint32_t remote_winid, uint32_t ovr) {
    struct msg_hdr hdr;
    struct msg_map_info map_info = {
        .transient_for = 0,
        .override_redirect = ovr,
    };
    hdr.type = MSG_MAP;
    hdr.window = remote_winid;
    hdr.untrusted_len = sizeof(map_info);
    mock_real_write_message((const char *)&hdr, sizeof(hdr), (const char *)&map_info, sizeof(map_info));
}

int main(int argc, char **argv) {
    int pipefd[2];
    assert(pipe(pipefd) == 0);
    sink_fd = pipefd[1];

    bool run_fixed = (argc > 1 && strcmp(argv[1], "fixed") == 0);
    prior_stack_frame(0xdeadbeefcafebabeULL);
    if (run_fixed) {
        mapnotify_send_fixed(0x42, 0);
    } else {
        mapnotify_send_unpatched(0x42, 0);
    }

    uint8_t wire[sizeof(struct msg_hdr) + sizeof(struct msg_map_info)] = {0};
    ssize_t n = read(pipefd[0], wire, sizeof(wire));
    assert(n == (ssize_t)sizeof(wire));
    struct msg_map_info rx;
    memcpy(&rx, wire + sizeof(struct msg_hdr), sizeof(rx));
    printf("[%s] wire transient_for = 0x%08x, override_redirect = 0x%08x\n",
           run_fixed ? "POST-FIX" : "PRE-FIX ", rx.transient_for, rx.override_redirect);
    close(pipefd[0]);
    close(pipefd[1]);
    return 0;
}

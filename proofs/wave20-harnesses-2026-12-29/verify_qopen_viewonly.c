#define _GNU_SOURCE
#include "./repos/qubes-core-agent-linux/qubes-rpc/dvm2.h"
#include <assert.h>
#include <stdio.h>
#include <string.h>
#include <sys/stat.h>

static void build_dvm_header(char sendbuf[DVM_FILENAME_SIZE], const char *fname, int view_only)
{
    const char *base;
    size_t sendbuf_size = DVM_FILENAME_SIZE;
    memset(sendbuf, 0, DVM_FILENAME_SIZE);

    if (view_only) {
        strncpy(sendbuf, DVM_VIEW_ONLY_PREFIX, sendbuf_size);
        sendbuf_size -= strlen(DVM_VIEW_ONLY_PREFIX);
    }
    base = strrchr(fname, '/');
    base = base ? base + 1 : fname;
    if (strlen(base) >= sendbuf_size)
        base += strlen(base) - sendbuf_size + 1;
    strncat(sendbuf, base, sendbuf_size - 1);
    sendbuf[DVM_FILENAME_SIZE - 1] = '\0';
}

static int parse_dvm_header_and_mode(const char buf[DVM_FILENAME_SIZE], mode_t *out_mode)
{
    size_t prefix_len = strlen(DVM_VIEW_ONLY_PREFIX);
    int view_only = 0;
    if (strncmp(buf, DVM_VIEW_ONLY_PREFIX, prefix_len) == 0) {
        view_only = 1;
    }
    *out_mode = view_only ? 0400 : 0600;
    return view_only;
}

int main(void)
{
    char wire[DVM_FILENAME_SIZE];
    mode_t dispvm_mode_without_flag = 0;
    mode_t dispvm_mode_with_flag = 0;

    build_dvm_header(wire, "/tmp/qubes-attachment-abc123/report.docx", 0);
    int vo0 = parse_dvm_header_and_mode(wire, &dispvm_mode_without_flag);
    assert(vo0 == 0);
    assert(dispvm_mode_without_flag == 0600);

    build_dvm_header(wire, "/tmp/qubes-attachment-abc123/report.docx", 1);
    int vo1 = parse_dvm_header_and_mode(wire, &dispvm_mode_with_flag);
    assert(vo1 == 1);
    assert(dispvm_mode_with_flag == 0400);

    printf("C_VERIFY_QOPEN_VIEWONLY: PASS (prefix=%s vo0=%d mode0=0%o, vo1=%d mode1=0%o)\n",
           DVM_VIEW_ONLY_PREFIX, vo0, (unsigned)dispvm_mode_without_flag, vo1, (unsigned)dispvm_mode_with_flag);
    return 0;
}

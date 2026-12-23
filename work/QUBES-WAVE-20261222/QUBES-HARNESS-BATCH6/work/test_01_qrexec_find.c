#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <stdbool.h>
#include <libqrexec-utils.h>
#include "private.h"

int main(int argc, char **argv) {
    if (argc < 3) {
        fprintf(stderr, "usage: %s <rpc_dir> <cmdline>\n", argv[0]);
        return 2;
    }
    setenv("QREXEC_SERVICE_PATH", argv[1], 1);
    struct qrexec_parsed_command *cmd = parse_qubes_rpc_command(argv[2], true);
    if (!cmd) {
        printf("PARSE_FAILED\n");
        return 1;
    }
    char path_data[512];
    memset(path_data, 0, sizeof(path_data));
    struct buffer path_buf = { .data = path_data, .buflen = (int)sizeof(path_data) };
    struct buffer stdin_buf = { .data = NULL, .buflen = 0 };
    int sock_fd = -1;
    int rc = find_qrexec_service(cmd, &sock_fd, &stdin_buf, &path_buf);
    printf("find_rc=%d service_name='%s' arg='%s' resolved_exec_basename='%s'\n",
           rc,
           cmd->service_name ? cmd->service_name : "(null)",
           cmd->arg ? cmd->arg : "(null)",
           rc == 0 ? (strrchr(path_data, '/') ? strrchr(path_data, '/') + 1 : path_data) : "(none)");
    destroy_qrexec_parsed_command(cmd);
    return rc == 0 ? 0 : 1;
}

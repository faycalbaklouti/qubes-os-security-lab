
#include <assert.h>
#include <stdbool.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include "libqrexec-utils.h"

int main(void) {
    const char *normal_cmdline = "testuser:QUBESRPC benign.Service+ caller-vm";
    struct qrexec_parsed_command *ok = parse_qubes_rpc_command(normal_cmdline, true);
    assert(ok != NULL);
    printf("[control] username=%s command=%s service_descriptor=%s\n",
           ok->username ? ok->username : "(null)",
           ok->command ? ok->command : "(null)",
           ok->service_descriptor ? ok->service_descriptor : "(null)");
    assert(strcmp(ok->username, "testuser") == 0);
    assert(ok->service_descriptor != NULL);
    assert(strcmp(ok->service_descriptor, "benign.Service+") == 0);
    destroy_qrexec_parsed_command(ok);

    const char *colon_cmdline = "testuser:echo_probe:QUBESRPC benign.Service+ caller-vm";
    struct qrexec_parsed_command *bad = parse_qubes_rpc_command(colon_cmdline, true);
    assert(bad != NULL);
    printf("[colon-user] username=%s command=%s service_descriptor=%s\n",
           bad->username ? bad->username : "(null)",
           bad->command ? bad->command : "(null)",
           bad->service_descriptor ? bad->service_descriptor : "(null)");
    assert(strcmp(bad->username, "testuser") == 0);
    assert(strcmp(bad->command, "echo_probe:QUBESRPC benign.Service+ caller-vm") == 0);
    assert(bad->service_descriptor == NULL);
    destroy_qrexec_parsed_command(bad);

    printf("PASS: parse_qubes_rpc_command splits colon-bearing user= into legacy shell path (service_descriptor=NULL)\n");
    return 0;
}

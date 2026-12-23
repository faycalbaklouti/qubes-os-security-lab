#include <stdio.h>
#include <getopt.h>
#include <string.h>

static int sim_getopt(int argc, char **argv) {
    struct option longopts[] = {
        { "help", no_argument, 0, 'h' },
        { "local-program", required_argument, 0, 'l' },
        { 0, 0, 0, 0 }
    };
    optind = 0;
    opterr = 0;
    int opt;
    char *local_prog = NULL;
    char *domname = NULL;
    while ((opt = getopt_long(argc, argv, "hd:l:eEc:p:tTw:Wk", longopts, NULL)) != -1) {
        switch (opt) {
            case 'd': domname = optarg; break;
            case 'l': local_prog = optarg; break;
            case 'h':
            default:
                printf("  -> getopt hit '%c' -> usage(0) [FALSE EXIT 0, no exec]\n", opt == '?' ? '?' : opt);
                return 0;
        }
    }
    if (optind >= argc) {
        printf("  -> optind(%d) >= argc(%d), local_prog=%s -> usage(1) [ABORT, no RCE]\n",
               optind, argc, local_prog ? local_prog : "NULL");
        return 1;
    }
    printf("  -> OK dom=%s remote_cmd=%s local_prog=%s\n",
           domname ? domname : "NULL", argv[optind], local_prog ? local_prog : "NULL");
    return 99;
}

int main(void) {
    char *a1[] = {"qrexec-client", "-d", "vm1", "-h:QUBESRPC qubes.SuspendPre dom0", NULL};
    char *a2[] = {"qrexec-client", "-d", "vm1", "-z:QUBESRPC qubes.SuspendPre dom0", NULL};
    char *a3[] = {"qrexec-client", "-d", "vm1", "-l/bin/id:QUBESRPC qubes.SuspendPre dom0", NULL};
    char *a4[] = {"qrexec-client", "-d", "vm1", "--", "-h:QUBESRPC qubes.SuspendPre dom0", NULL};
    printf("case1 (-h without --):\n"); sim_getopt(4, a1);
    printf("case2 (-z without --):\n"); sim_getopt(4, a2);
    printf("case3 (-l without --):\n"); sim_getopt(4, a3);
    printf("case4 (-h WITH --):\n");    sim_getopt(5, a4);
    return 0;
}

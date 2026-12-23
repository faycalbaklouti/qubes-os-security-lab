#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <unistd.h>
#include <sys/socket.h>
#include <sys/un.h>

#define main qrexec_daemon_orig_main
#include "qrexec-daemon.c"
#undef main

struct libvchan { int dummy; };
libvchan_t *libvchan_server_init(int d, int p, size_t r, size_t w) { (void)d;(void)p;(void)r;(void)w; return NULL; }
libvchan_t *libvchan_client_init(int d, int p) { (void)d;(void)p; return NULL; }
libvchan_t *libvchan_client_init_async(int d, int p, int *w) { (void)d;(void)p;(void)w; return NULL; }
int libvchan_client_init_async_finish(libvchan_t *c, bool b) { (void)c;(void)b; return -1; }
int libvchan_recv(libvchan_t *c, void *d, size_t s) { (void)c;(void)d;(void)s; return -1; }
int libvchan_send(libvchan_t *c, const void *d, size_t s) { (void)c;(void)d;(void)s; return -1; }
int libvchan_read(libvchan_t *c, void *d, size_t s) { (void)c;(void)d;(void)s; return -1; }
int libvchan_write(libvchan_t *c, const void *d, size_t s) { (void)c;(void)d;(void)s; return -1; }
int libvchan_wait(libvchan_t *c) { (void)c; return -1; }
void libvchan_close(libvchan_t *c) { (void)c; }
int libvchan_fd_for_select(libvchan_t *c) { (void)c; return -1; }
int libvchan_is_open(libvchan_t *c) { (void)c; return 0; }
int libvchan_data_ready(libvchan_t *c) { (void)c; return 0; }
int libvchan_buffer_space(libvchan_t *c) { (void)c; return 0; }

int __real_connect(int sockfd, const struct sockaddr *addr, socklen_t addrlen);
int __wrap_connect(int sockfd, const struct sockaddr *addr, socklen_t addrlen) {
    if (addr && addr->sa_family == AF_UNIX) {
        const struct sockaddr_un *un = (const struct sockaddr_un *)addr;
        if (strcmp(un->sun_path, QREXEC_SOCKET_PATH) == 0) {
            const char *override_sock = getenv("H02_POLICY_SOCK");
            if (override_sock) {
                struct sockaddr_un alt;
                memset(&alt, 0, sizeof(alt));
                alt.sun_family = AF_UNIX;
                snprintf(alt.sun_path, sizeof(alt.sun_path), "%s", override_sock);
                return __real_connect(sockfd, (const struct sockaddr *)&alt, sizeof(alt));
            }
        }
    }
    return __real_connect(sockfd, addr, addrlen);
}

bool __wrap_qrexec_execute_vm(
    const char *target, bool autostart, int remote_domain_id_arg,
    const char *cmdline, size_t cmdline_len, const char *ident,
    bool just_exec, bool replace_chars, bool use_uuid)
{
    (void)autostart; (void)remote_domain_id_arg; (void)cmdline_len;
    (void)ident; (void)just_exec; (void)replace_chars; (void)use_uuid;
    const char *last_space = strrchr(cmdline, ' ');
    const char *source_tail = last_space ? last_space + 1 : "(none)";
    printf("EXEC_VM target=%s cmd_len=%zu source_tail=%s\n",
           target ? target : "(null)", strlen(cmdline), source_tail);
    if (strlen(cmdline) < 120) {
        printf("EXEC_VM_CMD=%s\n", cmdline);
    } else {
        printf("EXEC_VM_CMD_PREFIX=%.60s...%s\n", cmdline, cmdline + strlen(cmdline) - 30);
    }
    fflush(stdout);
    return true;
}

int __wrap_run_qrexec_to_dom0(
    const struct service_params *svc_params,
    int src_domain_id,
    const char *src_domain_name,
    const char *remote_cmdline,
    int connection_timeout,
    bool exit_with_code,
    const char *prefix_data)
{
    (void)svc_params; (void)src_domain_id; (void)connection_timeout;
    (void)exit_with_code; (void)prefix_data;
    printf("EXEC_DOM0 src_domain_name=%s cmd=%s\n",
           src_domain_name ? src_domain_name : "(null)",
           remote_cmdline ? remote_cmdline : "(null)");
    fflush(stdout);
    return 0;
}

int main(int argc, char **argv) {
    if (argc < 6) {
        fprintf(stderr, "Usage: %s <remote_domain_name> <requested_source> <target_domain> <service_name> <policy_prog>\n", argv[0]);
        return 2;
    }
    remote_domain_id = 7;
    remote_domain_name = argv[1];
    const char *req_src = argv[2];
    const char *target_dom = argv[3];
    const char *svc_name = argv[4];
    policy_program = argv[5];

    struct service_params req_id;
    memset(&req_id, 0, sizeof(req_id));
    snprintf(req_id.ident, sizeof(req_id.ident), "SOCKET42");

#ifdef H02_R43
    handle_execute_service_child(
        remote_domain_id, remote_domain_name,
        req_src, target_dom, svc_name, &req_id);
#else
    handle_execute_service_child(
        req_src, target_dom, svc_name, &req_id);
#endif
    return 0;
}

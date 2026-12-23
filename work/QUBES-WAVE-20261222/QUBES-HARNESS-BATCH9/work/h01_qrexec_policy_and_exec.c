#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <unistd.h>
#include <sys/wait.h>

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

int main(int argc, char **argv) {
    if (argc < 3) {
        fprintf(stderr, "Usage: %s <mode:parse|exec> <policy_response_file>\n", argv[0]);
        return 2;
    }
    const char *mode = argv[1];
    const char *resp_file = argv[2];

    FILE *fp = fopen(resp_file, "rb");
    if (!fp) {
        perror("fopen");
        return 2;
    }
    char raw[8192];
    size_t n = fread(raw, 1, sizeof(raw) - 1, fp);
    fclose(fp);
    raw[n] = '\0';

    char *buf_copy = strdup(raw);
    char *user = NULL, *target_uuid = NULL, *target = NULL;
    char *requested_target = NULL, *service_name = NULL, *policy_source = NULL;
    int autostart = -1;

    int rc = parse_policy_response(
        buf_copy, n, true,
        &user, &target_uuid, &target, &requested_target,
        &service_name, &autostart, &policy_source);

    const char *effective_source = policy_source ? policy_source : "work";
    const char *effective_service = service_name ? service_name : "(null)";
    const char *trailer = (service_name && strchr(service_name, '+')) ? "" : "+";

    printf("PARSE_RC=%d (RESPONSE_ALLOW=%d)\n", rc, RESPONSE_ALLOW);
    printf("PARSED_USER=%s\n", user ? user : "(null)");
    printf("PARSED_TARGET=%s\n", target ? target : "(null)");
    printf("PARSED_REQUESTED_TARGET=%s\n", requested_target ? requested_target : "(null)");
    printf("PARSED_SERVICE=%s\n", effective_service);
    printf("PARSED_POLICY_SOURCE=%s\n", policy_source ? policy_source : "(null)");
    printf("EFFECTIVE_SOURCE_DOMAIN=%s\n", effective_source);

    if (rc == RESPONSE_ALLOW && strcmp(mode, "exec") == 0) {
        char *rpc_cmdline = NULL;
        if (asprintf(&rpc_cmdline, "%s:QUBESRPC %s%s %s",
                     strcmp(user, "DEFAULT") == 0 ? "user" : user,
                     service_name, trailer, effective_source) < 0) {
            abort();
        }
        printf("FORMATTED_CMDLINE=%s\n", rpc_cmdline);

        register_exec_func(&do_exec);
        struct qrexec_parsed_command *cmd = parse_qubes_rpc_command(rpc_cmdline, true);
        if (!cmd) {
            printf("PARSE_QUBES_RPC_CMD=NULL\n");
            free(rpc_cmdline);
            goto out;
        }
        printf("CMD_SERVICE_DESCRIPTOR=%s\n", cmd->service_descriptor ? cmd->service_descriptor : "(null)");
        printf("CMD_SERVICE_NAME=%s\n", cmd->service_name ? cmd->service_name : "(null)");
        printf("CMD_SOURCE_DOMAIN=%s\n", cmd->source_domain ? cmd->source_domain : "(null)");

        int cfg_rc = load_service_config_v2(cmd);
        printf("LOAD_SERVICE_CONFIG_V2_RC=%d\n", cfg_rc);

        int pid = -1, infd = -1, outfd = -1, errfd = -1;
        struct buffer stdin_buf;
        buffer_init(&stdin_buf);
        int exec_rc = execute_parsed_qubes_rpc_command(
            cmd, &pid, &infd, &outfd, &errfd, &stdin_buf);
        printf("EXECUTE_PARSED_RC=%d CHILD_PID=%d\n", exec_rc, pid);
        if (exec_rc == 0 && pid > 0) {
            close(infd);
            char outbuf[1024] = {0};
            ssize_t r = read(outfd, outbuf, sizeof(outbuf) - 1);
            if (r > 0) {
                while (r > 0 && (outbuf[r - 1] == '\n' || outbuf[r - 1] == '\r'))
                    outbuf[--r] = '\0';
            }
            close(outfd);
            if (errfd >= 0) close(errfd);
            int st = 0;
            waitpid(pid, &st, 0);
            printf("CHILD_STDOUT=%s\n", outbuf);
            printf("CHILD_EXIT=%d\n", WIFEXITED(st) ? WEXITSTATUS(st) : -1);
        }
        destroy_qrexec_parsed_command(cmd);
        free(rpc_cmdline);
    }

out:
    free(user);
    free(target_uuid);
    free(target);
    free(requested_target);
    free(service_name);
    free(policy_source);
    free(buf_copy);
    return 0;
}

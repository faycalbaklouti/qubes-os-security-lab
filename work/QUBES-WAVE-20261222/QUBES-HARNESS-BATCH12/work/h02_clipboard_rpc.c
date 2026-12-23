#define _GNU_SOURCE 1
#include <errno.h>
#include <fcntl.h>
#include <pthread.h>
#include <signal.h>
#include <stdbool.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/socket.h>
#include <sys/stat.h>
#include <sys/un.h>
#include <sys/wait.h>
#include <unistd.h>

#define main xside_orig_main
#include "xside.c"
#undef main

struct libvchan { int dummy; };
libvchan_t *libvchan_client_init(int domain, int port) {
    (void)domain; (void)port; return NULL;
}
int libvchan_is_open(libvchan_t *ctrl) { (void)ctrl; return 0; }
int libvchan_wait(libvchan_t *ctrl) { (void)ctrl; return 0; }
int libvchan_data_ready(libvchan_t *ctrl) { (void)ctrl; return 0; }
int libvchan_buffer_space(libvchan_t *ctrl) { (void)ctrl; return 0; }
int libvchan_fd_for_select(libvchan_t *ctrl) { (void)ctrl; return -1; }
int libvchan_recv(libvchan_t *ctrl, void *data, size_t size) {
    (void)ctrl; (void)data; (void)size; return -1;
}
int libvchan_send(libvchan_t *ctrl, const void *data, size_t size) {
    (void)ctrl; (void)data; (void)size; return -1;
}
void libvchan_close(libvchan_t *ctrl) { (void)ctrl; }
int libvchan_write(libvchan_t *ctrl, const void *data, size_t size) { (void)ctrl; (void)data; (void)size; return -1; }
int libvchan_read(libvchan_t *ctrl, void *data, size_t size) { (void)ctrl; (void)data; (void)size; return -1; }

static char seen_policy_src[64];
static char seen_policy_dst[64];
static int policy_srv_fd = -1;

static void *policy_server_thread(void *arg) {
    (void)arg;
    int c = accept(policy_srv_fd, NULL, NULL);
    if (c < 0) return NULL;
    char req[256];
    memset(req, 0, sizeof(req));
    ssize_t n = 0;
    while (n < (ssize_t)sizeof(req) - 1) {
        ssize_t r = recv(c, req + n, sizeof(req) - 1 - (size_t)n, 0);
        if (r <= 0) break;
        n += r;
    }
    const char *p = req;
    const char *end = req + n;
    const char *s1 = memchr(p, '\0', (size_t)(end - p));
    if (s1 && s1 + 1 < end) {
        const char *src = s1 + 1;
        const char *s2 = memchr(src, '\0', (size_t)(end - src));
        if (s2 && s2 + 1 < end) {
            const char *dst = s2 + 1;
            snprintf(seen_policy_src, sizeof(seen_policy_src), "%s", src);
            snprintf(seen_policy_dst, sizeof(seen_policy_dst), "%.*s", (int)(end - dst), dst);
        }
    }
    const char *verdict = (!strcmp(seen_policy_src, "personal") && !strcmp(seen_policy_dst, "vault"))
        ? QUBES_POLICY_ACCESS_ALLOWED : QUBES_POLICY_ACCESS_DENIED;
    ssize_t w = send(c, verdict, strlen(verdict), 0);
    (void)w;
    close(c);
    return NULL;
}

static void read_file_str(const char *path, char *buf, size_t sz) {
    memset(buf, 0, sz);
    int fd = open(path, O_RDONLY);
    if (fd < 0) { snprintf(buf, sz, "<missing:%s>", strerror(errno)); return; }
    ssize_t n = read(fd, buf, sz - 1);
    close(fd);
    if (n >= 0) buf[n] = '\0';
}

int main(void) {
    int lock_fd = open("/run/qubes/appviewer.lock", O_RDWR | O_CREAT, 0660);
    if (lock_fd < 0) { perror("open appviewer.lock"); return 2; }

    Ghandles g_personal;
    memset(&g_personal, 0, sizeof(g_personal));
    snprintf(g_personal.vmname, sizeof(g_personal.vmname), "personal");
    g_personal.in_dom0 = 1;
    g_personal.clipboard_buffer_size = 64000;
    g_personal.inter_appviewer_lock_fd = lock_fd;

    int fd = open(QUBES_CLIPBOARD_FILENAME, O_WRONLY | O_CREAT | O_TRUNC, 0660);
    const char *trusted = "TRUSTED_PERSONAL_TEXT";
    if (write(fd, trusted, strlen(trusted)) != (ssize_t)strlen(trusted)) { perror("write"); return 2; }
    close(fd);
    save_clipboard_source_vmname("personal");
    save_clipboard_file_xevent_timestamp(1000);
    struct clipboard_metadata meta = {0};
    strcpy(meta.vmname, "personal");
    meta.copy_action = true;
    meta.xevent_timestamp = 1000;
    meta.successful = true;
    meta.cleared = false;
    save_clipboard_metadata(&meta);

    char b_bin[256], b_src[64], b_meta[512];
    read_file_str(QUBES_CLIPBOARD_FILENAME, b_bin, sizeof(b_bin));
    read_file_str(QUBES_CLIPBOARD_FILENAME ".source", b_src, sizeof(b_src));
    printf("BEFORE_RPC: .bin='%s' .source='%s'\n", b_bin, b_src);

    Ghandles g_untrusted;
    memset(&g_untrusted, 0, sizeof(g_untrusted));
    snprintf(g_untrusted.vmname, sizeof(g_untrusted.vmname), "untrusted-hvm");
    g_untrusted.in_dom0 = 1;
    g_untrusted.target_domid = 42;
    g_untrusted.qrexec_clipboard = 1;
    g_untrusted.clipboard_buffer_size = 64000;
    g_untrusted.last_copy_xevent_time = 1500;
    g_untrusted.inter_appviewer_lock_fd = lock_fd;

    unlink("/run/qubes/fake_qrexec.pid");
    pid_t guid_pid = fork();
    if (guid_pid == 0) {
        signal(SIGTERM, dummy_signal_handler);
        fetch_qubes_clipboard_using_qrexec(&g_untrusted);
        _exit(99);
    }

    pid_t qclient_pid = -1;
    for (int i = 0; i < 200; i++) {
        FILE *f = fopen("/run/qubes/fake_qrexec.pid", "r");
        if (f) {
            if (fscanf(f, "%d", &qclient_pid) == 1 && qclient_pid > 0) {
                fclose(f);
                break;
            }
            fclose(f);
        }
        usleep(10000);
    }
    if (qclient_pid <= 0) {
        fprintf(stderr, "fake qrexec-client never started\n");
        kill(guid_pid, SIGKILL);
        return 3;
    }

    read_file_str(QUBES_CLIPBOARD_FILENAME, b_bin, sizeof(b_bin));
    read_file_str(QUBES_CLIPBOARD_FILENAME ".source", b_src, sizeof(b_src));
    printf("MID_RPC: .bin='%s' .source='%s' guid_pid=%d qclient_pid=%d\n",
           b_bin, b_src, guid_pid, qclient_pid);

    kill(guid_pid, SIGTERM);
    int st = 0;
    waitpid(guid_pid, &st, 0);
    kill(qclient_pid, SIGKILL);
    usleep(50000);

    read_file_str(QUBES_CLIPBOARD_FILENAME, b_bin, sizeof(b_bin));
    read_file_str(QUBES_CLIPBOARD_FILENAME ".source", b_src, sizeof(b_src));
    read_file_str(QUBES_CLIPBOARD_FILENAME ".metadata", b_meta, sizeof(b_meta));
    printf("AFTER_SIGTERM: guid_exited=%d guid_status=%d .bin='%s' .source='%s'\n",
           WIFEXITED(st), WIFEXITED(st) ? WEXITSTATUS(st) : -1, b_bin, b_src);
    printf("AFTER_SIGTERM_META_HAS_PERSONAL=%d CLEARED_ZERO=%d\n",
           strstr(b_meta, "\"vmname\":\"personal\"") != NULL,
           strstr(b_meta, "\"cleared\":0") != NULL);

    unlink(QUBES_POLICY_EVAL_SIMPLE_SOCKET);
    policy_srv_fd = socket(AF_UNIX, SOCK_STREAM, 0);
    struct sockaddr_un addr;
    memset(&addr, 0, sizeof(addr));
    addr.sun_family = AF_UNIX;
    strncpy(addr.sun_path, QUBES_POLICY_EVAL_SIMPLE_SOCKET, sizeof(addr.sun_path) - 1);
    if (bind(policy_srv_fd, (struct sockaddr *)&addr, sizeof(addr)) < 0 ||
        listen(policy_srv_fd, 4) < 0) {
        perror("bind policy socket");
        return 4;
    }
    pthread_t th;
    pthread_create(&th, NULL, policy_server_thread, NULL);

    Ghandles g_vault;
    memset(&g_vault, 0, sizeof(g_vault));
    snprintf(g_vault.vmname, sizeof(g_vault.vmname), "vault");
    g_vault.in_dom0 = 1;
    g_vault.clipboard_buffer_size = 64000;
    g_vault.inter_appviewer_lock_fd = lock_fd;

    #ifdef TARGET_R44
    int allowed = evaluate_clipboard_policy(&g_vault, false);
#else
    int allowed = evaluate_clipboard_policy(&g_vault);
#endif
    pthread_join(th, NULL);
    close(policy_srv_fd);

    char *pasted = NULL;
    int pasted_len = 0;
    if (allowed) {
        get_qubes_clipboard(&g_vault, &pasted, &pasted_len, 2000);
    }
    printf("PASTE_IN_VAULT: policy_queried_src='%s' policy_queried_dst='%s' allowed=%d pasted_len=%d pasted='%.*s'\n",
           seen_policy_src, seen_policy_dst, allowed, pasted_len,
           pasted_len > 0 ? pasted_len : 0, pasted ? pasted : "");
    free(pasted);
    close(lock_fd);
    return 0;
}

#define _GNU_SOURCE
#include <errno.h>
#include <fcntl.h>
#include <pthread.h>
#include <signal.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/socket.h>
#include <sys/types.h>
#include <sys/wait.h>
#include <unistd.h>

static volatile int stop_thief = 0;
static int shared_read_fd = -1;
static volatile unsigned long stolen_bytes = 0;

static void *thief_thread(void *arg)
{
    (void)arg;
    char c;
    while (!stop_thief) {
        ssize_t n = recv(shared_read_fd, &c, 1, MSG_DONTWAIT);
        if (n == 1)
            stolen_bytes++;
    }
    return NULL;
}

int main(int argc, char **argv)
{
    if (argc < 4) {
        fprintf(stderr, "usage: %s <vchan-socket-proxy-bin> <peer-domid> <xs-path>\n", argv[0]);
        return 2;
    }
    const char *proxy_bin = argv[1];
    const char *domid_str = argv[2];
    const char *xs_path   = argv[3];

    int in_sv[2], out_sv[2];
    if (socketpair(AF_UNIX, SOCK_STREAM | SOCK_NONBLOCK, 0, in_sv) < 0 ||
        socketpair(AF_UNIX, SOCK_STREAM, 0, out_sv) < 0) {
        perror("socketpair");
        return 2;
    }

    pid_t pid = fork();
    if (pid < 0) { perror("fork"); return 2; }
    if (pid == 0) {
        dup2(in_sv[0], 0);
        dup2(out_sv[1], 1);
        close(in_sv[0]); close(in_sv[1]);
        close(out_sv[0]); close(out_sv[1]);
        execl(proxy_bin, proxy_bin, "--mode=server", domid_str, xs_path, "-", (char *)NULL);
        perror("execl");
        _exit(127);
    }
    close(out_sv[1]);

    /* Wait up to 15s for client handshake byte on out_sv[0], proving proxy is inside data_loop()! */
    fcntl(out_sv[0], F_SETFL, O_NONBLOCK);
    char hbuf[64] = {0};
    int connected = 0;
    for (int w = 0; w < 150; w++) {
        ssize_t n = read(out_sv[0], hbuf, sizeof(hbuf) - 1);
        if (n > 0) {
            printf("handshake received from client (%zd bytes): %s", n, hbuf);
            fflush(stdout);
            connected = 1;
            break;
        }
        usleep(100000);
    }
    if (!connected) {
        printf("ERROR: vchan client never sent handshake!\n");
        kill(pid, SIGKILL);
        waitpid(pid, NULL, 0);
        return 2;
    }

    shared_read_fd = in_sv[0];
    pthread_t th;
    pthread_create(&th, NULL, thief_thread, NULL);

    int proxy_died = 0;
    int wstatus = 0;
    for (int i = 0; i < 4000; i++) {
        char b = 'Z';
        if (send(in_sv[1], &b, 1, MSG_DONTWAIT) < 0 && errno != EAGAIN) {
            proxy_died = 1;
            break;
        }
        usleep(200);
        pid_t r = waitpid(pid, &wstatus, WNOHANG);
        if (r == pid) {
            proxy_died = 1;
            break;
        }
    }

    stop_thief = 1;
    pthread_join(th, NULL);
    close(in_sv[0]);

    if (!proxy_died) {
        const char *marker = "\nCLEAN_MARKER_OK\n";
        if (write(in_sv[1], marker, strlen(marker)) < 0) {}
        usleep(300000);
    }
    close(in_sv[1]);

    if (!proxy_died) {
        for (int k = 0; k < 20; k++) {
            if (waitpid(pid, &wstatus, WNOHANG) == pid)
                break;
            usleep(100000);
        }
        if (waitpid(pid, &wstatus, WNOHANG) == 0) {
            kill(pid, SIGTERM);
            waitpid(pid, &wstatus, 0);
        }
    }

    printf("stolen_bytes=%lu proxy_died_during_eagain=%d exited=%d exit_code=%d signaled=%d term_sig=%d\n",
           stolen_bytes, proxy_died,
           WIFEXITED(wstatus), WIFEXITED(wstatus) ? WEXITSTATUS(wstatus) : -1,
           WIFSIGNALED(wstatus), WIFSIGNALED(wstatus) ? WTERMSIG(wstatus) : 0);
    close(out_sv[0]);
    return (WIFSIGNALED(wstatus) && WTERMSIG(wstatus) != SIGTERM) ? 1 : 0;
}

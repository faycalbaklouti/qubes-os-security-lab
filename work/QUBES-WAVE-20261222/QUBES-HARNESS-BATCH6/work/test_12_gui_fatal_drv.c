#define _GNU_SOURCE
#include <errno.h>
#include <stdarg.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/wait.h>
#include <unistd.h>
#include <gui-fatal.h>
#include <libqubes-rpc-filecopy.h>

int __wrap_execlp(const char *file, const char *arg, ...) {
    const char *skip_zenity = getenv("MOCK_ZENITY_ENOENT");
    if (skip_zenity && strcmp(skip_zenity, "1") == 0 && strcmp(file, "/usr/bin/zenity") == 0) {
        errno = ENOENT;
        return -1;
    }
    printf("EXEC_INTERCEPT file='%s'", file);
    va_list ap;
    va_start(ap, arg);
    const char *cur = arg;
    int idx = 0;
    int has_no_markup = 0;
    while (cur != NULL) {
        if (strcmp(cur, "--no-markup") == 0)
            has_no_markup = 1;
        printf(" argv[%d]=<<%s>>", idx++, cur);
        cur = va_arg(ap, const char *);
    }
    va_end(ap);
    printf(" has_no_markup=%d\n", has_no_markup);
    fflush(stdout);
    _exit(0);
}

int main(void) {
    setenv("PROGRESS_TYPE", "gui", 1);
    register_error_handler(qfile_gui_fatal);

    int pfd[2];
    if (pipe(pfd) != 0)
        return 2;

    const char *payload = "<span foreground='red'>SPOOF</span> <a href='https://example.invalid'>link</a>";
    struct result_header hdr;
    memset(&hdr, 0, sizeof(hdr));
    hdr.error_code = EEXIST;
    struct result_header_ext ext;
    ext.last_namelen = (uint32_t)strlen(payload);

    if (write(pfd[1], &hdr, sizeof(hdr)) != (ssize_t)sizeof(hdr))
        return 2;
    if (write(pfd[1], &ext, sizeof(ext)) != (ssize_t)sizeof(ext))
        return 2;
    if (write(pfd[1], payload, ext.last_namelen) != (ssize_t)ext.last_namelen)
        return 2;
    close(pfd[1]);

    if (dup2(pfd[0], STDIN_FILENO) < 0)
        return 2;
    close(pfd[0]);

    pid_t pid = fork();
    if (pid == 0) {
        wait_for_result();
        _exit(0);
    }
    int st = 0;
    while (wait(&st) > 0) {}
    return 0;
}

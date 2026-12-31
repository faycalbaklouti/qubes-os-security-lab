/* Sanitizer harness for qrexec-lib: unpack, copy_file and the display
 * sanitizer.  Reads its test case from argv[1]; the file data comes on
 * stdin and the receiver's answer goes to stdout like in the real use. */
#define _GNU_SOURCE
#include <errno.h>
#include <fcntl.h>
#include <signal.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/stat.h>
#include <sys/wait.h>
#include <unistd.h>
#include "libqubes-rpc-filecopy.h"
#include "pure.h"

static void on_alarm(int sig)
{
    (void)sig;
}

/* copy_file() must survive a signal that interrupts read() */
static int test_copy_eintr(void)
{
    int src[2], dst[2];
    char data[] = "0123456789";
    char out[sizeof data];
    struct sigaction sa;
    pid_t pid;
    int rc;

    if (pipe(src) || pipe(dst))
        return 2;
    memset(&sa, 0, sizeof sa);
    sa.sa_handler = on_alarm; /* no SA_RESTART */
    sigaction(SIGALRM, &sa, NULL);
    pid = fork();
    if (pid == 0) {
        /* write the data only after the parent got stuck in read() */
        usleep(200 * 1000);
        if (write(src[1], data, sizeof data) < 0)
            _exit(1);
        _exit(0);
    }
    alarm(1);
    ualarm(50 * 1000, 0);
    rc = copy_file(dst[1], src[0], sizeof data, NULL);
    waitpid(pid, NULL, 0);
    if (rc == COPY_FILE_OK &&
            read(dst[0], out, sizeof out) == (ssize_t)sizeof out &&
            !memcmp(out, data, sizeof data)) {
        printf("copy_file: OK\n");
        return 0;
    }
    printf("copy_file: rc=%d (%s) errno=%d\n", rc,
           copy_file_status_to_str(rc), errno);
    return 1;
}

/* a character that exactly fills the buffer must be kept */
static int test_sanitize_exact_fit(void)
{
    char out[4];
    size_t len = qubes_pure_sanitize_string_safe_for_display(
        "\xE2\x82\xAC", out, sizeof out);
    printf("sanitize: len=%zu text_len=%zu\n", len, strlen(out));
    return len == 4 && strlen(out) == 3 ? 0 : 1;
}

/* the unpacker's reply for a directory: report the code, then leak check
 * happens at exit (LeakSanitizer) */
static int test_unpack_dir(int valid)
{
    struct file_header hdr;
    const char *name = valid ? "dir" : "bad\x07" "dir";
    char tmpl[] = "/tmp/qrexec-lib-harness.XXXXXX";
    char *dir = mkdtemp(tmpl);
    int pipe_in[2], pipe_out[2];
    struct result_header res;
    pid_t pid;
    int status;
    ssize_t got;

    if (!dir || chdir(dir) || pipe(pipe_in) || pipe(pipe_out))
        return 2;
    memset(&hdr, 0, sizeof hdr);
    hdr.namelen = strlen(name) + 1;
    hdr.mode = S_IFDIR | 0755;
    if (write(pipe_in[1], &hdr, sizeof hdr) != sizeof hdr ||
            write(pipe_in[1], name, hdr.namelen) != (ssize_t)hdr.namelen)
        return 2;
    memset(&hdr, 0, sizeof hdr); /* namelen 0: end of transfer */
    if (write(pipe_in[1], &hdr, sizeof hdr) != sizeof hdr)
        return 2;
    close(pipe_in[1]);
    pid = fork();
    if (pid == 0) {
        dup2(pipe_in[0], 0);
        dup2(pipe_out[1], 1);
        close(pipe_out[0]);
        set_size_limit(0, 0);
        exit(do_unpack() ? 1 : 0);
    }
    close(pipe_out[1]);
    got = read(pipe_out[0], &res, sizeof res);
    waitpid(pid, &status, 0);
    if (rmdir("dir") && errno != ENOENT)
        perror("rmdir");
    if (chdir("/") || rmdir(dir))
        perror("rmdir tmp");
    if (got != sizeof res)
        return 2;
    printf("unpack %s directory: wire error_code=%u\n",
           valid ? "valid" : "invalid", res.error_code);
    if (valid) {
        /* a leak found by LeakSanitizer changes the child's exit status */
        printf("unpack valid directory: child status=%d\n", status);
        return res.error_code == 0 && status == 0 ? 0 : 1;
    }
    return res.error_code == EILSEQ ? 0 : 1;
}

int main(int argc, char **argv)
{
    if (argc != 2)
        return 2;
    if (!strcmp(argv[1], "copy-eintr"))
        return test_copy_eintr();
    if (!strcmp(argv[1], "sanitize-exact-fit"))
        return test_sanitize_exact_fit();
    if (!strcmp(argv[1], "unpack-invalid-dir"))
        return test_unpack_dir(0);
    if (!strcmp(argv[1], "unpack-valid-dir"))
        return test_unpack_dir(1);
    return 2;
}

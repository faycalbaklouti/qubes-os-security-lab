#define main xside_original_main
#include XSIDE_C_PATH
#undef main

#include <fcntl.h>
#include <stdbool.h>
#include <stdint.h>
#include <string.h>

struct pipe_vchan {
    int read_fd;
};

int read_data(libvchan_t *vchan, char *buf, int size)
{
    struct pipe_vchan *pv = (struct pipe_vchan *)vchan;
    int got = 0;
    while (got < size) {
        ssize_t n = read(pv->read_fd, buf + got, (size_t)(size - got));
        if (n < 0) {
            if (errno == EINTR)
                continue;
            perror("pipe_vchan read");
            exit(2);
        }
        if (n == 0) {
            fprintf(stderr, "pipe_vchan unexpected EOF after %d/%d bytes\n", got, size);
            exit(2);
        }
        got += (int)n;
    }
    return got;
}

int write_data(libvchan_t *vchan, char *buf, int size)
{
    (void)vchan; (void)buf;
    return size;
}

int real_write_message(libvchan_t *vchan, char *hdr, int size, char *data, int datasize)
{
    (void)vchan; (void)hdr; (void)size; (void)data; (void)datasize;
    return 0;
}

int wait_for_vchan_or_argfd_once(libvchan_t *vchan, int fd, int timeout)
{
    (void)vchan; (void)fd; (void)timeout;
    return 0;
}

void vchan_register_at_eof(void (*new_vchan_at_eof)(void))
{
    (void)new_vchan_at_eof;
}

libvchan_t *libvchan_client_init(int domain, int port)
{
    (void)domain; (void)port;
    abort();
}

void libvchan_close(libvchan_t *ctrl)
{
    (void)ctrl;
    abort();
}

int libvchan_data_ready(libvchan_t *ctrl)
{
    (void)ctrl;
    abort();
}

static void write_pipe_all(int fd, const void *buf, size_t len)
{
    const char *p = (const char *)buf;
    size_t off = 0;
    while (off < len) {
        ssize_t n = write(fd, p + off, len - off);
        if (n < 0) {
            if (errno == EINTR)
                continue;
            perror("pipe write");
            exit(2);
        }
        off += (size_t)n;
    }
}

static void init_ghandle(Ghandles *g, const char *vmname, int lock_fd, struct pipe_vchan *pv)
{
    memset(g, 0, sizeof(*g));
    strncpy(g->vmname, vmname, sizeof(g->vmname) - 1);
    g->inter_appviewer_lock_fd = lock_fd;
    g->vchan = (libvchan_t *)pv;
    g->clipboard_buffer_size = 64 * 1024;
#if HAS_CLIPBOARD_IMAGE
    g->clipboard_image_buffer_size = 256 * 1024;
    g->protocol_version = PROTOCOL_VERSION(PROTOCOL_VERSION_MAJOR, PROTOCOL_VERSION_MINOR);
#else
    g->protocol_version = QUBES_GUID_PROTOCOL_VERSION_MAJOR << 16;
#endif
    g->log_level = 1;
}

static void reset_clipboard_dir(void)
{
    unlink(QUBES_CLIPBOARD_FILENAME);
    unlink(QUBES_CLIPBOARD_FILENAME ".source");
    unlink(QUBES_CLIPBOARD_FILENAME ".xevent");
    unlink(QUBES_CLIPBOARD_FILENAME ".metadata");
#if HAS_CLIPBOARD_IMAGE
    unlink(QUBES_CLIPBOARD_IMAGE_FILENAME);
#endif
    unlink("/var/run/qubes/.filler");
}

static void dump_file_state(const char *label, const char *path, bool hex_preview)
{
    struct stat st;
    if (stat(path, &st) != 0) {
        printf("  %s (%s): MISSING (errno=%d: %s)\n", label, path, errno, strerror(errno));
        return;
    }
    FILE *f = fopen(path, "rb");
    if (!f) {
        printf("  %s (%s): size=%lld (fopen failed: %s)\n", label, path, (long long)st.st_size, strerror(errno));
        return;
    }
    unsigned char buf[64];
    size_t n = fread(buf, 1, sizeof(buf), f);
    fclose(f);
    printf("  %s (%s): size=%lld bytes, preview=", label, path, (long long)st.st_size);
    if (hex_preview) {
        for (size_t i = 0; i < (n < 16 ? n : 16); i++)
            printf("%02x", buf[i]);
        printf("\n");
    } else {
        printf("\"");
        for (size_t i = 0; i < (n < 48 ? n : 48); i++) {
            if (buf[i] == '\n') printf("\\n");
            else if (buf[i] >= 0x20 && buf[i] < 0x7f) putchar(buf[i]);
            else printf("\\x%02x", buf[i]);
        }
        printf("\"\n");
    }
}

static void dump_full_metadata(void)
{
    FILE *f = fopen(QUBES_CLIPBOARD_FILENAME ".metadata", "r");
    if (!f) {
        printf("  .metadata: MISSING\n");
        return;
    }
    char buf[1024];
    size_t n = fread(buf, 1, sizeof(buf) - 1, f);
    buf[n] = '\0';
    fclose(f);
    printf("  .metadata contents:\n");
    char *line = buf;
    while (line && *line) {
        char *nl = strchr(line, '\n');
        if (nl) *nl = '\0';
        printf("    %s\n", line);
        line = nl ? nl + 1 : NULL;
    }
}

static void dump_all_state(const char *stage)
{
    printf("[%s]\n", stage);
    dump_file_state(".bin", QUBES_CLIPBOARD_FILENAME, false);
#if HAS_CLIPBOARD_IMAGE
    dump_file_state(".image", QUBES_CLIPBOARD_IMAGE_FILENAME, true);
#endif
    dump_file_state(".source", QUBES_CLIPBOARD_FILENAME ".source", false);
    dump_file_state(".xevent", QUBES_CLIPBOARD_FILENAME ".xevent", false);
    dump_full_metadata();
}

static void set_fsize_limit(rlim_t lim)
{
    struct rlimit rl;
    rl.rlim_cur = lim;
    rl.rlim_max = RLIM_INFINITY;
    if (setrlimit(RLIMIT_FSIZE, &rl) != 0) {
        perror("setrlimit(RLIMIT_FSIZE)");
        exit(2);
    }
}

static void feed_text_copy(Ghandles *g, int pipe_wr, const char *data, size_t len, uint32_t ts)
{
    g->clipboard_requested = 1;
    g->last_copy_xevent_time = ts;
    pid_t pid = fork();
    if (pid == 0) {
        write_pipe_all(pipe_wr, data, len);
        _exit(0);
    }
    handle_clipboard_data(g, (unsigned int)len);
    int st = 0;
    waitpid(pid, &st, 0);
}

#if HAS_CLIPBOARD_IMAGE
static void feed_image_copy(Ghandles *g, int pipe_wr, uint32_t w, uint32_t h,
                            unsigned char fill_byte, uint32_t ts)
{
    size_t px_sz = (size_t)w * h * 4;
    struct msg_clipboard_image hdr = { .width = w, .height = h };
    unsigned char *px = malloc(px_sz);
    if (!px) exit(2);
    memset(px, fill_byte, px_sz);

    g->clipboard_requested = 1;
    g->last_copy_xevent_time = ts;
    pid_t pid = fork();
    if (pid == 0) {
        write_pipe_all(pipe_wr, &hdr, sizeof(hdr));
        write_pipe_all(pipe_wr, px, px_sz);
        _exit(0);
    }
    handle_clipboard_data_image(g, (unsigned int)(sizeof(hdr) + px_sz));
    int st = 0;
    waitpid(pid, &st, 0);
    free(px);
}
#endif

static void fill_tmpfs_leaving_bytes(size_t leave_bytes)
{
    int fd = open("/var/run/qubes/.filler", O_CREAT | O_WRONLY | O_TRUNC, 0600);
    if (fd < 0) {
        perror("open .filler");
        exit(2);
    }
    char blk[4096];
    memset(blk, 'Z', sizeof(blk));
    off_t total = 0;
    for (;;) {
        ssize_t n = write(fd, blk, sizeof(blk));
        if (n < 0) {
            if (errno == ENOSPC)
                break;
            perror("write .filler");
            exit(2);
        }
        total += n;
        if (n < (ssize_t)sizeof(blk))
            break;
    }
    off_t target = total > (off_t)leave_bytes ? total - (off_t)leave_bytes : 0;
    if (ftruncate(fd, target) != 0) {
        perror("ftruncate .filler");
        exit(2);
    }
    close(fd);
    printf("  [tmpfs setup] filled %lld bytes, truncated filler to %lld bytes (leaving ~%zu bytes free)\n",
           (long long)total, (long long)target, leave_bytes);
}

int main(void)
{
    setvbuf(stdout, NULL, _IONBF, 0);
    setvbuf(stderr, NULL, _IONBF, 0);
    signal(SIGXFSZ, SIG_IGN);

    int pipefd[2];
    if (pipe(pipefd) != 0) {
        perror("pipe");
        return 2;
    }
    struct pipe_vchan pv = { .read_fd = pipefd[0] };

    int lock_fd = open("/var/run/qubes/qubes-clipboard.lock", O_CREAT | O_RDWR, 0600);
    if (lock_fd < 0) {
        perror("open lock_fd");
        return 2;
    }

    Ghandles g_vault, g_untrusted, g_dest;
    init_ghandle(&g_vault, "vault", lock_fd, &pv);
    init_ghandle(&g_untrusted, "untrusted", lock_fd, &pv);
    init_ghandle(&g_dest, "work", lock_fd, &pv);

    printf("\n=== SCENARIO A: handle_clipboard_data + RLIMIT_FSIZE=8192 (EFBIG) ===\n");
    reset_clipboard_dir();
    set_fsize_limit(RLIM_INFINITY);

    const char *vault_txt = "VAULT_SECRET_TEXT_FROM_VM1";
    feed_text_copy(&g_vault, pipefd[1], vault_txt, strlen(vault_txt), 1000);
    dump_all_state("A1: after vault text copy");

    size_t att_len = 16384;
    char *att_buf = malloc(att_len);
    for (size_t i = 0; i < att_len; i++)
        att_buf[i] = "UNTRUSTED_TEXT_A"[i % 16];

    set_fsize_limit(8192);
    feed_text_copy(&g_untrusted, pipefd[1], att_buf, att_len, 2000);
    set_fsize_limit(RLIM_INFINITY);
    dump_all_state("A2: after untrusted text copy failed with EFBIG");

    char *pasted = NULL;
    int pasted_len = -1;
    get_qubes_clipboard(&g_dest, &pasted, &pasted_len, 3000);
    printf("[A3: unmodified get_qubes_clipboard() result]\n");
    printf("  returned len=%d, prefix=\"%.32s\"\n", pasted_len, pasted ? pasted : "(null)");
    free(pasted);
    free(att_buf);

    printf("\n=== SCENARIO B: handle_clipboard_data + real 1MiB tmpfs ENOSPC (~8KiB free) ===\n");
    reset_clipboard_dir();
    set_fsize_limit(RLIM_INFINITY);

    const char *vault_txt_b = "VAULT_SECRET_TMPFS_VM1";
    feed_text_copy(&g_vault, pipefd[1], vault_txt_b, strlen(vault_txt_b), 1000);
    dump_all_state("B1: after vault text copy");

    fill_tmpfs_leaving_bytes(8192);

    size_t att_len_b = 32768;
    char *att_buf_b = malloc(att_len_b);
    for (size_t i = 0; i < att_len_b; i++)
        att_buf_b[i] = "UNTRUSTED_TMPFS_"[i % 16];

    feed_text_copy(&g_untrusted, pipefd[1], att_buf_b, att_len_b, 2000);
    dump_all_state("B2: after untrusted text copy failed with ENOSPC");

    unlink("/var/run/qubes/.filler");
    char *pasted_b = NULL;
    int pasted_len_b = -1;
    get_qubes_clipboard(&g_dest, &pasted_b, &pasted_len_b, 3000);
    printf("[B3: unmodified get_qubes_clipboard() result]\n");
    printf("  returned len=%d, prefix=\"%.32s\"\n", pasted_len_b, pasted_b ? pasted_b : "(null)");
    free(pasted_b);
    free(att_buf_b);

#if HAS_CLIPBOARD_IMAGE
    printf("\n=== SCENARIO C1 (r44): prior vault text -> untrusted image fails with RLIMIT_FSIZE=8192 ===\n");
    reset_clipboard_dir();
    set_fsize_limit(RLIM_INFINITY);

    feed_text_copy(&g_vault, pipefd[1], "VAULT_PRIOR_TEXT", 16, 1000);
    set_fsize_limit(8192);
    feed_image_copy(&g_untrusted, pipefd[1], 64, 64, 0xaa, 2000);
    set_fsize_limit(RLIM_INFINITY);
    dump_all_state("C1: after untrusted image copy failed (prior was vault text)");

    unsigned int iw = 0, ih = 0;
    bool holds_img = clipboard_holds_image(true, &iw, &ih);
    char *pasted_c1 = NULL;
    int pasted_len_c1 = -1;
    get_qubes_clipboard(&g_dest, &pasted_c1, &pasted_len_c1, 3000);
    printf("[C1 result] clipboard_holds_image=%d (%ux%u), get_qubes_clipboard len=%d\n",
           holds_img, iw, ih, pasted_len_c1);
    free(pasted_c1);

    printf("\n=== SCENARIO C2 (r44): prior vault 64x32 (8192B) image -> untrusted 64x64 fails at RLIMIT_FSIZE=8192 ===\n");
    reset_clipboard_dir();
    set_fsize_limit(RLIM_INFINITY);

    feed_image_copy(&g_vault, pipefd[1], 64, 32, 0x11, 1000);
    dump_all_state("C2-1: after vault 64x32 (0x11) image copy");

    set_fsize_limit(8192);
    feed_image_copy(&g_untrusted, pipefd[1], 64, 64, 0xaa, 2000);
    set_fsize_limit(RLIM_INFINITY);
    dump_all_state("C2-2: after untrusted 64x64 (0xaa) image copy failed at 8192B");

    iw = ih = 0;
    holds_img = clipboard_holds_image(true, &iw, &ih);
    char *pasted_c2 = NULL;
    int pasted_len_c2 = -1;
    if (holds_img) {
        get_qubes_clipboard_image(&g_dest, &pasted_c2, &pasted_len_c2, iw, ih, 3000);
    }
    printf("[C2-3: unmodified clipboard_holds_image + get_qubes_clipboard_image]\n");
    printf("  clipboard_holds_image=%d (%ux%u), returned len=%d, first4=%02x%02x%02x%02x\n",
           holds_img, iw, ih, pasted_len_c2,
           pasted_c2 ? (unsigned char)pasted_c2[0] : 0,
           pasted_c2 ? (unsigned char)pasted_c2[1] : 0,
           pasted_c2 ? (unsigned char)pasted_c2[2] : 0,
           pasted_c2 ? (unsigned char)pasted_c2[3] : 0);
    free(pasted_c2);

    printf("\n=== SCENARIO C3 (r44): prior vault 16x16 (1024B) image -> untrusted 64x64 fails on tmpfs ENOSPC ===\n");
    reset_clipboard_dir();
    set_fsize_limit(RLIM_INFINITY);

    feed_image_copy(&g_vault, pipefd[1], 16, 16, 0x22, 1000);
    fill_tmpfs_leaving_bytes(8192);
    feed_image_copy(&g_untrusted, pipefd[1], 64, 64, 0xbb, 2000);
    dump_all_state("C3-1: after untrusted 64x64 (0xbb) image copy failed with ENOSPC");

    unlink("/var/run/qubes/.filler");
    iw = ih = 0;
    holds_img = clipboard_holds_image(true, &iw, &ih);
    char *pasted_c3 = NULL;
    int pasted_len_c3 = -1;
    if (holds_img) {
        get_qubes_clipboard_image(&g_dest, &pasted_c3, &pasted_len_c3, iw, ih, 3000);
    }
    printf("[C3-2: unmodified clipboard_holds_image + get_qubes_clipboard_image]\n");
    printf("  clipboard_holds_image=%d (%ux%u), returned len=%d (size mismatch expected rejected)\n",
           holds_img, iw, ih, pasted_len_c3);
    free(pasted_c3);
#endif

    close(lock_fd);
    close(pipefd[0]);
    close(pipefd[1]);
    return 0;
}

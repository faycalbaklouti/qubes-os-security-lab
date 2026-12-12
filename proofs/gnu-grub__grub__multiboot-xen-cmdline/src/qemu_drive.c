#define _GNU_SOURCE
#include <errno.h>
#include <fcntl.h>
#include <poll.h>
#include <signal.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/socket.h>
#include <sys/types.h>
#include <sys/un.h>
#include <sys/wait.h>
#include <time.h>
#include <unistd.h>

static int connect_unix(const char *path) {
  for (int tries = 0; tries < 100; tries++) {
    int fd = socket(AF_UNIX, SOCK_STREAM, 0);
    struct sockaddr_un addr;
    memset(&addr, 0, sizeof(addr));
    addr.sun_family = AF_UNIX;
    strncpy(addr.sun_path, path, sizeof(addr.sun_path) - 1);
    if (connect(fd, (struct sockaddr *)&addr, sizeof(addr)) == 0) {
      int fl = fcntl(fd, F_GETFL, 0);
      fcntl(fd, F_SETFL, fl | O_NONBLOCK);
      return fd;
    }
    close(fd);
    usleep(50000);
  }
  fprintf(stderr, "failed to connect to %s\n", path);
  return -1;
}

struct buf {
  char data[524288];
  size_t len;
  FILE *log;
};

static void pump(int fd, struct buf *b) {
  char tmp[4096];
  for (;;) {
    ssize_t n = read(fd, tmp, sizeof(tmp));
    if (n <= 0) break;
    if (b->log) { fwrite(tmp, 1, (size_t)n, b->log); fflush(b->log); }
    if (b->len + (size_t)n < sizeof(b->data) - 1) {
      memcpy(b->data + b->len, tmp, (size_t)n);
      b->len += (size_t)n;
      b->data[b->len] = 0;
    }
  }
}

static int wait_for2(int sfd, struct buf *sb, int mfd, struct buf *mb,
                     struct buf *watch, size_t from_off,
                     const char *n1, const char *n2, int timeout_ms) {
  struct timespec t0, now;
  clock_gettime(CLOCK_MONOTONIC, &t0);
  for (;;) {
    pump(sfd, sb);
    pump(mfd, mb);
    if (n1 && strstr(watch->data + from_off, n1) != NULL) return 1;
    if (n2 && strstr(watch->data + from_off, n2) != NULL) return 2;
    clock_gettime(CLOCK_MONOTONIC, &now);
    long elapsed = (now.tv_sec - t0.tv_sec) * 1000 + (now.tv_nsec - t0.tv_nsec) / 1000000;
    if (elapsed >= timeout_ms) return -1;
    struct pollfd pfd[2] = { { .fd = sfd, .events = POLLIN }, { .fd = mfd, .events = POLLIN } };
    poll(pfd, 2, 30);
  }
}

static void send_all(int fd, const char *s) {
  size_t len = strlen(s), off = 0;
  while (off < len) {
    ssize_t n = write(fd, s + off, len - off);
    if (n > 0) off += (size_t)n;
    else if (errno == EAGAIN || errno == EWOULDBLOCK) usleep(5000);
    else break;
  }
}

/* Pace serial input so 16550 16-byte RX FIFO never drops bytes under OVMF/BIOS */
static void send_serial_line(int sfd, struct buf *sb, int mfd, struct buf *mb, const char *line) {
  for (size_t i = 0; line[i]; i++) {
    while (write(sfd, &line[i], 1) != 1) {
      if (errno != EAGAIN && errno != EWOULDBLOCK) break;
      usleep(2000);
    }
    usleep(2500);
    pump(sfd, sb);
    pump(mfd, mb);
  }
}

static void mon_cmd(int sfd, struct buf *sb, int mfd, struct buf *mb, const char *cmd) {
  pump(sfd, sb); pump(mfd, mb);
  size_t off = mb->len;
  send_all(mfd, cmd);
  wait_for2(sfd, sb, mfd, mb, mb, off, "(qemu)", NULL, 5000);
}

int main(int argc, char **argv) {
  if (argc != 5) return 2;
  const char *iso = argv[1], *plat = argv[2], *tcase = argv[3], *outdir = argv[4];
  int is_efi = strcmp(plat, "efi") == 0;

  char sersock[512], monsock[512], serlog[512], monlog[512], prebin[512], postbin[512];
  snprintf(sersock, sizeof(sersock), "%s/ser.sock", outdir);
  snprintf(monsock, sizeof(monsock), "%s/mon.sock", outdir);
  snprintf(serlog, sizeof(serlog), "%s/serial.log", outdir);
  snprintf(monlog, sizeof(monlog), "%s/monitor.log", outdir);
  snprintf(prebin, sizeof(prebin), "%s/pre.bin", outdir);
  snprintf(postbin, sizeof(postbin), "%s/post.bin", outdir);
  unlink(sersock); unlink(monsock); unlink(prebin); unlink(postbin);

  int use_kvm = (access("/dev/kvm", R_OK | W_OK) == 0);
  pid_t pid = fork();
  if (pid == 0) {
    char serarg[600], monarg[600];
    snprintf(serarg, sizeof(serarg), "unix:%s,server,nowait", sersock);
    snprintf(monarg, sizeof(monarg), "unix:%s,server,nowait", monsock);
    const char *args[32];
    int k = 0;
    args[k++] = "qemu-system-x86_64";
    if (use_kvm) args[k++] = "-enable-kvm";
    args[k++] = "-m"; args[k++] = "256M";
    args[k++] = "-smp"; args[k++] = "1";
    args[k++] = "-display"; args[k++] = "none";
    args[k++] = "-no-reboot";
    args[k++] = "-cdrom"; args[k++] = iso;
    args[k++] = "-boot"; args[k++] = "d";
    if (is_efi) {
      args[k++] = "-drive";
      args[k++] = "if=pflash,format=raw,readonly=on,file=/usr/share/ovmf/OVMF.fd";
    }
    args[k++] = "-serial"; args[k++] = serarg;
    args[k++] = "-monitor"; args[k++] = monarg;
    args[k] = NULL;
    execvp(args[0], (char *const *)args);
    _exit(127);
  }

  int sfd = connect_unix(sersock);
  int mfd = connect_unix(monsock);
  if (sfd < 0 || mfd < 0) { kill(pid, SIGKILL); waitpid(pid, NULL, 0); return 1; }

  struct buf *sb = calloc(1, sizeof(*sb));
  struct buf *mb = calloc(1, sizeof(*mb));
  sb->log = fopen(serlog, "wb");
  mb->log = fopen(monlog, "wb");

  wait_for2(sfd, sb, mfd, mb, mb, 0, "(qemu)", NULL, 10000);
  if (wait_for2(sfd, sb, mfd, mb, sb, 0, "GRUB_READY_FOR_CMD", NULL, 25000) < 0) {
    fprintf(stderr, "timeout waiting for GRUB_READY_FOR_CMD\n");
    kill(pid, SIGKILL); waitpid(pid, NULL, 0); return 1;
  }
  wait_for2(sfd, sb, mfd, mb, sb, 0, "grub>", NULL, 5000);
  usleep(150000); pump(sfd, sb);

  if (strcmp(tcase, "normal-mb1") == 0 || strcmp(tcase, "normal-mb2") == 0) {
    const char *lcmd = (strcmp(tcase, "normal-mb1") == 0)
      ? "multiboot /boot/kernel-normal.elf\r"
      : "multiboot2 /boot/kernel-normal.elf\r";
    const char *want = (strcmp(tcase, "normal-mb1") == 0)
      ? "MB_TEST_KERNEL_OK magic=0x2badb002"
      : "MB_TEST_KERNEL_OK magic=0x36d76289";
    size_t off = sb->len;
    send_serial_line(sfd, sb, mfd, mb, lcmd);
    wait_for2(sfd, sb, mfd, mb, sb, off, "grub>", NULL, 8000);
    off = sb->len;
    send_serial_line(sfd, sb, mfd, mb, "boot\r");
    wait_for2(sfd, sb, mfd, mb, sb, off, want, NULL, 8000);
  } else {
    unsigned int guard = (strcmp(tcase, "filesz") == 0) ? 0x04002000u : 0x04001000u;
    const char *loadcmd =
      (strcmp(tcase, "filesz") == 0)   ? "multiboot /boot/kernel-filesz.elf\r" :
      (strcmp(tcase, "wrap") == 0)     ? "multiboot2 /boot/kernel-wrap.elf\r" :
                                         "multiboot /boot/kernel-wrap.elf\r";
    for (unsigned int i = 0; i < 64; i += 4) {
      char line[64];
      snprintf(line, sizeof(line), "write_dword 0x%08x 0xdeadbeef\r", guard + i);
      size_t off = sb->len;
      send_serial_line(sfd, sb, mfd, mb, line);
      wait_for2(sfd, sb, mfd, mb, sb, off, "grub>", NULL, 5000);
    }
    size_t off = sb->len;
    send_serial_line(sfd, sb, mfd, mb, "echo PREFILL_DONE\r");
    wait_for2(sfd, sb, mfd, mb, sb, off, "PREFILL_DONE", NULL, 5000);
    wait_for2(sfd, sb, mfd, mb, sb, off, "grub>", NULL, 5000);

    char mcmd[640];
    snprintf(mcmd, sizeof(mcmd), "xp /16wx 0x%08x\n", guard);
    mon_cmd(sfd, sb, mfd, mb, mcmd);
    snprintf(mcmd, sizeof(mcmd), "pmemsave 0x%08x 64 \"%s\"\n", guard, prebin);
    mon_cmd(sfd, sb, mfd, mb, mcmd);

    off = sb->len;
    send_serial_line(sfd, sb, mfd, mb, loadcmd);
    int r = wait_for2(sfd, sb, mfd, mb, sb, off, "grub>", "free magic is broken", 8000);
    if (r == 1) {
      size_t off2 = sb->len;
      send_serial_line(sfd, sb, mfd, mb, "echo AFTER_LOAD_PROMPT_OK\r");
      wait_for2(sfd, sb, mfd, mb, sb, off2, "AFTER_LOAD_PROMPT_OK", NULL, 5000);
      wait_for2(sfd, sb, mfd, mb, sb, off2, "grub>", NULL, 5000);
    } else {
      usleep(200000);
      pump(sfd, sb);
    }

    snprintf(mcmd, sizeof(mcmd), "xp /16wx 0x%08x\n", guard);
    mon_cmd(sfd, sb, mfd, mb, mcmd);
    snprintf(mcmd, sizeof(mcmd), "pmemsave 0x%08x 64 \"%s\"\n", guard, postbin);
    mon_cmd(sfd, sb, mfd, mb, mcmd);
  }

  send_all(mfd, "quit\n");
  usleep(150000);
  pump(sfd, sb); pump(mfd, mb);
  fclose(sb->log); fclose(mb->log);
  unlink(sersock); unlink(monsock);
  kill(pid, SIGKILL);
  waitpid(pid, NULL, 0);
  return 0;
}

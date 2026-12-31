/*
 * Calls kloak's device_supports_sensitive_events() with a libevdev that
 * reports INT32_MIN and checks that the warning names ERANGE.
 */
#define main kloak_main
#include "kloak.c"
#undef main

int libevdev_new_from_fd(int fd, struct libevdev **dev) {
  (void)fd;
  *dev = NULL;
  return INT32_MIN;
}

int main(void) {
  int pipefd[2] = { -1, -1 };
  int saved_stderr = -1;
  char buf[512] = { 0 };
  ssize_t got = 0;
  bool sensitive = false;

  if (pipe(pipefd) == -1) {
    return 2;
  }
  saved_stderr = dup(STDERR_FILENO);
  dup2(pipefd[1], STDERR_FILENO);
  errno = 0;
  sensitive = device_supports_sensitive_events(0);
  fflush(stderr);
  dup2(saved_stderr, STDERR_FILENO);
  close(pipefd[1]);
  got = read(pipefd[0], buf, sizeof(buf) - 1);
  if (got < 0) {
    return 2;
  }

  if (!sensitive) {
    printf("FAIL: unscannable device was not treated as sensitive\n");
    return 1;
  }
  if (strstr(buf, strerror(ERANGE)) == NULL) {
    printf("FAIL: warning does not name ERANGE: %s", buf);
    return 1;
  }
  printf("PASS: warning names ERANGE: %s", buf);
  return 0;
}

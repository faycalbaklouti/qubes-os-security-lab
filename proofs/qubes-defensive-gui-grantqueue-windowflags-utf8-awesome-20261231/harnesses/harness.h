/* Small helpers shared by the C harnesses. */
#ifndef HARNESS_H
#define HARNESS_H

#include <stdio.h>
#include <stdlib.h>
#include <sys/wait.h>
#include <unistd.h>

static int harness_failed;

#define CHECK(cond, ...) \
    do { \
        if (!(cond)) { \
            printf("    check failed: "); \
            printf(__VA_ARGS__); \
            putchar('\n'); \
            harness_failed = 1; \
        } \
    } while (0)

/* Run one case in a child process, so that a sanitizer abort fails only that
 * case. Returns 1 when the case failed. */
static int run_case(const char *name, void (*fn)(void))
{
    pid_t child;
    int status, ok;

    fflush(stdout);
    child = fork();
    if (child == 0) {
        harness_failed = 0;
        fn();
        fflush(stdout);
        _exit(harness_failed);
    }
    waitpid(child, &status, 0);
    ok = WIFEXITED(status) && WEXITSTATUS(status) == 0;
    printf("  %s: %s", ok ? "PASS" : "FAIL", name);
    if (WIFSIGNALED(status))
        printf(" (signal %d)", WTERMSIG(status));
    putchar('\n');
    return !ok;
}

#endif

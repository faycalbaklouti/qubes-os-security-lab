/*
 * LD_PRELOAD library for a production xfwm4 without sanitizer: prints the
 * fault address and the call stack on SIGSEGV, then ends with the exit status
 * of a segmentation fault.
 *
 * Build: gcc -shared -fPIC -o segv-trace.so segv-trace.c
 */
#define _GNU_SOURCE
#include <execinfo.h>
#include <signal.h>
#include <stdio.h>
#include <string.h>
#include <unistd.h>

static void on_segv(int sig, siginfo_t *si, void *ctx)
{
    void *frames[24];
    char line[96];
    int n;

    (void) sig;
    (void) ctx;
    n = snprintf(line, sizeof(line), "SIGSEGV at address %p\n", si->si_addr);
    if (write(2, line, (size_t) n) < 0)
        _exit(139);
    n = backtrace(frames, 24);
    backtrace_symbols_fd(frames, n, 2);
    _exit(139);
}

__attribute__((constructor)) static void install(void)
{
    struct sigaction sa;

    memset(&sa, 0, sizeof(sa));
    sa.sa_sigaction = on_segv;
    sa.sa_flags = SA_SIGINFO;
    sigaction(SIGSEGV, &sa, NULL);
}

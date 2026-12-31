/*
 * Calls connect_unix_socket() of qrexec-client-vm with a path that is longer
 * than sun_path, on a stack that holds non-zero bytes.
 * Exit status 0: the path passed to connect() fits in sun_path, 1: it
 * does not. Build with -ftrivial-auto-var-init=pattern, so that the
 * uninitialized structure of the unpatched code holds non-zero bytes.
 */
#include <stdio.h>
#include <string.h>

#define main qrexec_client_vm_main
#include "qrexec-client-vm.c"
#undef main

extern size_t connect_stub_path_len;

__attribute__((noinline)) static void dirty_stack(void)
{
    volatile unsigned char fill[512];
    for (size_t i = 0; i < sizeof(fill); i++)
        fill[i] = 0x41;
}

int main(void)
{
    char long_path[200];
    memset(long_path, 'x', sizeof(long_path) - 1);
    long_path[sizeof(long_path) - 1] = '\0';
    dirty_stack();
    int fd = connect_unix_socket(long_path);
    size_t cap = sizeof(((struct sockaddr_un *)0)->sun_path);
    int ok = fd >= 0 && connect_stub_path_len < cap;
    printf("%s: path length seen by connect() is %zu, sun_path holds %zu\n",
           ok ? "PASS" : "FAIL", connect_stub_path_len, cap);
    return ok ? 0 : 1;
}

#include <stdio.h>
#include <stdint.h>
#include <string.h>
#include <unistd.h>
#include <sys/stat.h>
#include "libqubes-rpc-filecopy.h"

int main(int argc, char **argv) {
    const char *name = argc > 1 ? argv[1] : "test_unmounted_exec.sh";
    const char *body = "#!/bin/sh\necho EXECUTED_FROM_UNMOUNTED_QUBESINCOMING\n";
    struct file_header fh;
    memset(&fh, 0, sizeof(fh));
    fh.namelen = (uint32_t)(strlen(name) + 1);
    fh.mode = S_IFREG | 0755;
    fh.filelen = strlen(body);
    fh.atime = fh.mtime = 1700000000;
    fwrite(&fh, sizeof(fh), 1, stdout);
    fwrite(name, 1, fh.namelen, stdout);
    fwrite(body, 1, fh.filelen, stdout);

    /* End-of-transfer sentinel (namelen=0) */
    memset(&fh, 0, sizeof(fh));
    fwrite(&fh, sizeof(fh), 1, stdout);
    fflush(stdout);
    return 0;
}

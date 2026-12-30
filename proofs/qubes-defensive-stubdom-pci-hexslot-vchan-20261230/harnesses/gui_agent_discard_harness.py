#!/usr/bin/env python3
"""Check for the message discard loop of qubes-gui-agent-xen-hvm-stubdom.

Usage: REPO_DIR=<qubes-gui-agent-xen-hvm-stubdom checkout> python3 gui_agent_discard_harness.py

qubes-gui.c needs the QEMU tree, so it cannot be built alone. The harness cuts
the block that discards unsupported messages out of qubesgui_message_handler()
and builds it, as it is in the checkout, into a small program with stand-ins
for libvchan. The program is built with -Wall -Wextra -Werror and
AddressSanitizer and UBSan. It prints ok: or FAIL: for each case and exits 1
when one fails.
"""
import os
import subprocess
import sys
import tempfile
from pathlib import Path

REPO_DIR = Path(os.environ["REPO_DIR"])
START = "if (qs->vchan_data_to_discard >= 0) {"

TEMPLATE = r"""
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

#define min(a, b) ((size_t)(a) < (size_t)(b) ? (size_t)(a) : (size_t)(b))

typedef struct libvchan libvchan_t;
typedef struct {
    libvchan_t *vchan;
    int vchan_data_to_discard;
    struct { int type; } hdr;
} QubesGuiState;

/* bytes in the ring, and how a read behaves: 0 works, 1 fails, 2 gets nothing */
static int available;
static int read_mode;
static int reads;

static int libvchan_data_ready(libvchan_t *v) {
    (void)v;
    return available;
}

static int libvchan_read(libvchan_t *v, void *data, size_t size) {
    int n;
    (void)v;
    if (++reads > 1000) {
        printf("FAIL: the loop did not stop after 1000 reads\n");
        exit(1);
    }
    if (read_mode)
        return read_mode == 1 ? -1 : 0;
    n = (int)min(size, (size_t)available);
    memset(data, 0, (size_t)n);
    available -= n;
    return n;
}

static void handler(QubesGuiState *qs)
{
    char discard[256];

    while (libvchan_data_ready(qs->vchan) > 0) {
@BLOCK@
        break;
    }
}

static int failures;

static void run(const char *what, int ring, int to_discard, int mode,
                int want_left, int want_type)
{
    QubesGuiState qs = { NULL, to_discard, { 7 } };

    available = ring;
    read_mode = mode;
    reads = 0;
    handler(&qs);
    if (qs.vchan_data_to_discard == want_left && qs.hdr.type == want_type) {
        printf("ok: %s\n", what);
    } else {
        printf("FAIL: %s: %d bytes left to discard, type %d\n", what,
               qs.vchan_data_to_discard, qs.hdr.type);
        failures++;
    }
}

int main(void)
{
    setvbuf(stdout, NULL, _IONBF, 0);
    run("a whole message is discarded", 1000, 1000, 0, -1, 0);
    run("a partial message waits for the rest", 256, 600, 0, 344, 7);
    run("a failed read ends the handler", 5, 100, 1, 100, 7);
    run("a read of 0 bytes ends the handler", 5, 100, 2, 100, 7);
    if (failures)
        printf("VERDICT: %d cases failed\n", failures);
    return failures != 0;
}
"""


def block(source):
    start = source.index(START)
    depth = 0
    for i in range(start, len(source)):
        if source[i] == "{":
            depth += 1
        elif source[i] == "}":
            depth -= 1
            if depth == 0:
                return source[start:i + 1]
    raise SystemExit("no end of the discard block")


def main():
    source = (REPO_DIR / "gui-agent-qemu/qubes-gui.c").read_text()
    with tempfile.TemporaryDirectory() as tmp:
        c_file = Path(tmp) / "discard.c"
        c_file.write_text(TEMPLATE.replace("@BLOCK@", block(source)))
        subprocess.run(
            ["gcc", "-g", "-O1", "-Wall", "-Wextra", "-Werror",
             "-fsanitize=address,undefined", str(c_file),
             "-o", str(Path(tmp) / "discard")],
            check=True)
        sys.exit(subprocess.run([str(Path(tmp) / "discard")]).returncode)


main()

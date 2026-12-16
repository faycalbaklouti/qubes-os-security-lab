#!/usr/bin/env python3
"""Apply the qrexec-fuzz fixes to checkouts: k1 = qubes-core-qrexec process_io.c,
f2 = qubes-core-qubesdb fuzz/db-daemon_fuzzer.c."""
import re
import sys

kind, path = sys.argv[1], sys.argv[2]
text = open(path).read()

if kind == "k1":
    m = re.search(r"^(#define close_stdin\(\) do \{)([ \t]*\\\n)", text, re.M)
    if not m:
        sys.exit("close_stdin macro not found")
    width = len(m.group(1)) + len(m.group(2)) - 3
    lines = [
        "    /* Data buffered for stdin can never be delivered now */",
        "    buffer_free(stdin_buf);",
    ]
    insert = "".join(line.ljust(width) + " \\\n" for line in lines)
    text = text[:m.end()] + insert + text[m.end():]
elif kind == "f2":
    old = "\td.vchan = (libvchan_t *) 1; // any not-null pointer is needed\n"
    if text.count(old) != 1:
        sys.exit("vchan assignment not found")
    text = text.replace(old, old + "\td.vchan_buffer = buffer_create();\n"
                        "\td.vchan_pending_hdr.type = QDB_INVALID_CMD;\n")
    old_loop = "\twhile (fuzz_size && handle_vchan_data(&d) ) ;\n"
    if text.count(old_loop) != 1:
        sys.exit("fuzz loop not found")
    text = text.replace(old_loop, "\twhile (fuzz_size && handle_vchan_data(&d) == 1) ;\n")
    old_end = "\tqubesdb_destroy(d.db);\n"
    if text.count(old_end) != 1:
        sys.exit("qubesdb_destroy call not found")
    text = text.replace(old_end, old_end + "\tbuffer_free(d.vchan_buffer);\n")
    old_inc = '#include "qubesdb_internal.h"\n'
    if text.count(old_inc) != 1:
        sys.exit("include not found")
    text = text.replace(old_inc, old_inc + '#include "buffer.h"\n')
else:
    sys.exit("unknown fix kind")

open(path, "w").write(text)
print(f"{kind} applied to {path}")

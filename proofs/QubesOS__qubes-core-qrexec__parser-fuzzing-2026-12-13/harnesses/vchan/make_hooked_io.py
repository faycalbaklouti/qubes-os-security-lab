#!/usr/bin/env python3
"""Copy Xen's libxenvchan io.c and call u21_peer_hook() inside every accessor
of a peer-writable shared field, so the harness can change it on each read."""
import sys

src, dst = sys.argv[1], sys.argv[2]
text = open(src).read()
replacements = [
    ("\treturn ctrl->read.shr->prod;", "\tu21_peer_hook(ctrl);\n\treturn ctrl->read.shr->prod;"),
    ("\treturn &ctrl->read.shr->cons;", "\tu21_peer_hook(ctrl);\n\treturn &ctrl->read.shr->cons;"),
    ("\treturn &ctrl->write.shr->prod;", "\tu21_peer_hook(ctrl);\n\treturn &ctrl->write.shr->prod;"),
    ("\treturn ctrl->write.shr->cons;", "\tu21_peer_hook(ctrl);\n\treturn ctrl->write.shr->cons;"),
    ("int libxenvchan_is_open(struct libxenvchan* ctrl)\n{\n",
     "int libxenvchan_is_open(struct libxenvchan* ctrl)\n{\n\tu21_peer_hook(ctrl);\n"),
    ('#include "vchan.h"\n', '#include "vchan.h"\nvoid u21_peer_hook(struct libxenvchan *ctrl);\n'),
]
for old, new in replacements:
    if text.count(old) != 1:
        sys.exit(f"expected exactly one match for {old!r}, found {text.count(old)}")
    text = text.replace(old, new)
open(dst, "w").write(text)
print(f"{len(replacements)} hook insertions written to {dst}")

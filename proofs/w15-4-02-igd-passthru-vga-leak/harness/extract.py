#!/usr/bin/env python3
import re
import subprocess
import sys

NAMES_FUNCS = [
    "sysfs_dev_get_vendor", "sysfs_dev_get_device", "sysfs_dev_get_class",
    "pci_encode_bdf", "pci_supp_legacy_irq", "pci_is_igd_bdf",
    "pci_devs_have_igd", "pci_is_igd",
    "libxl__is_igd_vga_passthru", "pci_remove_detached",
    "libxl__igd_host_opregion", "libxl__igd_opregion_mfn",
    "libxl__grant_legacy_vga_permissions",
    "libxl__grant_igd_opregion_permission", "libxl__revoke_igd_permissions",
    "libxl__grant_vga_iomem_permission",
]
NAMES_CONSTS = [
    "vga_iomem_start", "vga_iomem_npages", "vga_ioport_start",
    "vga_ioport_size", "igd_opregion_npages",
]
DEFINES = ["PCI_BDF", "PCI_BDF_SHORT", "PCI_BDF_VDEVFN", "PCI_OPTIONS",
           "PCI_BDF_XSPATH", "PCI_PT_QDEV_ID", "PCI_IRQ_LINE_LIMIT"]
PROTOS = ["libxl__revoke_igd_permissions"]


def skip_literal(text, k):
    c = text[k]
    if c in "\"'":
        q = c
        k += 1
        while text[k] != q:
            if text[k] == "\\":
                k += 1
            k += 1
        return k + 1
    if text.startswith("/*", k):
        return text.index("*/", k) + 2
    if text.startswith("//", k):
        return text.index("\n", k)
    return None


def match_paren(text, i):
    depth = 1
    while depth:
        nk = skip_literal(text, i)
        if nk is not None:
            i = nk
            continue
        c = text[i]
        if c == "(":
            depth += 1
        elif c == ")":
            depth -= 1
        i += 1
    return i


def match_brace(text, j):
    depth = 0
    k = j
    while True:
        nk = skip_literal(text, k)
        if nk is not None:
            k = nk
            continue
        c = text[k]
        if c == "{":
            depth += 1
        elif c == "}":
            depth -= 1
            if depth == 0:
                return k + 1
        k += 1


def find_funcs(text, name):
    found = []
    pat = re.compile(r"(?m)^(?:[A-Za-z_][^\n;{}()]*\b)?" + re.escape(name) + r"\s*\(")
    for m in pat.finditer(text):
        i = match_paren(text, m.end())
        j = i
        while text[j].isspace():
            j += 1
        if text[j] == ";":
            found.append((m.start(), j + 1, "proto"))
        elif text[j] == "{":
            found.append((m.start(), match_brace(text, j), "def"))
    return found


def main():
    if len(sys.argv) != 4:
        print("usage: extract.py <git dir> <commit> <out prefix>", file=sys.stderr)
        sys.exit(2)
    gitdir, commit, prefix = sys.argv[1:4]
    text = subprocess.check_output(
        ["git", "-C", gitdir, "show", commit + ":tools/libs/light/libxl_pci.c"],
        text=True)

    items = []
    present = []
    for name in NAMES_FUNCS:
        defs = [f for f in find_funcs(text, name) if f[2] == "def"]
        if len(defs) > 1:
            print("ambiguous definition of " + name, file=sys.stderr)
            sys.exit(1)
        if defs:
            items.append((defs[0][0], text[defs[0][0]:defs[0][1]]))
            present.append(name)
    for name in PROTOS:
        protos = [f for f in find_funcs(text, name) if f[2] == "proto"]
        for start, end, _ in protos:
            items.append((start, text[start:end]))
            present.append(name + "()prototype")
    for name in NAMES_CONSTS:
        m = re.search(r"(?m)^static const [^;]*\b" + name + r"\b[^;]*;", text)
        if m:
            items.append((m.start(), m.group(0)))
            present.append(name)
    items.sort()

    typedef_end = text.index("} pci_remove_state;") + len("} pci_remove_state;")
    typedef_start = max(text.rfind("typedef struct pci_remove_state {", 0, typedef_end),
                        text.rfind("typedef struct {", 0, typedef_end))
    types = []
    for d in DEFINES:
        m = re.search(r"(?m)^#define " + d + r"\b.*$", text)
        if m:
            types.append(m.group(0))
    types.append(text[typedef_start:typedef_end])

    gfx = ""
    for src in ("libxl_create.c", "libxl_dm.c"):
        other = subprocess.check_output(
            ["git", "-C", gitdir, "show", commit + ":tools/libs/light/" + src],
            text=True)
        defs = [f for f in find_funcs(other, "libxl__detect_gfx_passthru_kind")
                if f[2] == "def"]
        if defs:
            start = defs[0][0]
            prev = other.rfind("\n", 0, start - 1) + 1
            head = other[prev:start]
            if head.startswith("static ") and "(" not in head:
                start = prev
            gfx = other[start:defs[0][1]] + "\n"
            present.append("libxl__detect_gfx_passthru_kind(" + src + ")")
    with open(prefix + "-gfx.inc", "w") as f:
        f.write(gfx)
    with open(prefix + "-types.inc", "w") as f:
        f.write("\n".join(types) + "\n")
    with open(prefix + "-funcs.inc", "w") as f:
        for start, body in items:
            line = text.count("\n", 0, start) + 1
            f.write("/* libxl_pci.c:%d */\n%s\n\n" % (line, body))
    print("%s: extracted %s" % (commit[:10], ", ".join(present)))


main()

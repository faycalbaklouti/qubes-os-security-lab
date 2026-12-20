#!/usr/bin/env python3
"""Build scope.tsv, the per-file function lists and the tools selection.

usage: scope.py   (run from the lane dir on aws, after build_inputs.py)

For each tree (r43, r44) it selects the hypervisor files the build used
(linked sources, included sources, 32-bit boot sources, headers whose inline
functions DWARF records), the dom0 tools files chosen by the tools rules,
lists every function of each with universal-ctags (run in the build
container), marks which ones the build compiled (DWARF, or the assembler's
symbols) and which a Qubes patch changed, and classifies each file.
Writes scope.tsv, tools-selection.tsv, earlier-reviews.tsv,
functions/<tree>/<path>.tsv and meta/<tree>/scope-extra.tsv.
"""
import collections
import csv
import json
import os
import re
import subprocess
import sys

import scope_rules

TREES = ("r43", "r44")
IMAGE = "localhost/xenwave-build:f41"
HELPERS = {"xen/include/hypercall-defs.c", "xen/arch/x86/xen.lds.S", "xen/arch/x86/boot/build32.lds.S",
           "xen/arch/x86/asm-macros.S", "xen/arch/x86/efi/relocs-dummy.S", "xen/arch/x86/efi/relocs-empty.S"}
CLASS_RANK = {"G": 0, "D0": 1, "BOOT": 2}
READER = re.compile(r"libxl__xs_read|xs_read\(|libxl__xs_directory|xs_directory\(|xswatch_register|"
                    r"libxl__xswait_start|xs_watch\(|libxl__ev_qmp|libxl__qmp_|libxl__json_parse")
LIBXL_UNUSED = {
    "libxl_usb.c": "PV USB and libxl USB passthrough: Qubes passes USB devices through qrexec (USB/IP) and its "
                   "libvirt template configures none (the HVM tablet is a QEMU option built in libxl_dm.c)",
    "libxl_vkb.c": "vkb devices: Qubes patch 1010 turns off the default vkb and the libvirt template adds none",
    "libxl_9pfs.c": "9pfs devices: the Qubes libvirt template never configures this device type",
    "libxl_pvcalls.c": "pvcalls devices: the Qubes libvirt template never configures this device type",
    "libxl_vdispl.c": "vdispl devices: the Qubes libvirt template never configures this device type",
    "libxl_vsnd.c": "PV sound devices: the Qubes libvirt template never configures this device type "
                    "(HVM audio is QEMU emulation in the stub domain)",
    "libxl_vtpm.c": "vTPM devices: the Qubes libvirt template never configures this device type",
    "libxl_virtio.c": "virtio devices: the Qubes libvirt template never configures this device type",
    "libxl_dom_save.c": "domain save and migration: Qubes never saves or migrates a qube",
    "libxl_netbuffer.c": "Remus network buffering: checkpointing is not used by Qubes",
}
LIBXL_UNUSED_PREFIX = (("libxl_colo_", "COLO checkpointing: not used by Qubes"),
                       ("libxl_remus", "Remus checkpointing: not used by Qubes"))
SAVE_HELPER = ("compiled into libxl-save-helper, which the package installs but libxl starts only to save, "
               "restore or migrate a domain; Qubes never does")
SAVE_MSGS = ("generated messages between libxl and libxl-save-helper, used only to save, restore or migrate a "
             "domain; Qubes never does")
LIBXL_TESTS = ("compiled into libxl's test programs (libxenlight_test.so, test_timedereg, test_fdderegrace), "
               "which the package doesn't install")
VCHAN_NODES = "compiled into the vchan-node1 and vchan-node2 example programs; tools/vchan installs only vchan-socket-proxy"
TOOLS_UNSHIPPED = {
    "tools/libs/light/libxl_save_helper.c": SAVE_HELPER,
    "tools/libs/light/libxl_test_fdevent.c": LIBXL_TESTS,
    "tools/libs/light/libxl_test_timedereg.c": LIBXL_TESTS,
    "tools/libs/light/test_common.c": LIBXL_TESTS,
    "tools/libs/light/test_fdderegrace.c": LIBXL_TESTS,
    "tools/libs/light/test_timedereg.c": LIBXL_TESTS,
    "tools/libs/light/testidl.c": "compiled into testidl, libxl's IDL test program, which the package doesn't install",
    "tools/vchan/node.c": VCHAN_NODES,
    "tools/vchan/node-select.c": VCHAN_NODES,
}
CONTAINER_ROOT = "/b"
TOOLS_DIRS = {
    "tools/ocaml": "OCaml xenstored and bindings: the package builds with OCAML_TOOLS=n and Qubes runs C xenstored",
    "tools/firmware": "hvmloader, ROMs and firmware run inside the HVM qube, not in dom0",
    "tools/xl": "xl command line: reads dom0 configuration and calls libxl (Qubes uses libvirt)",
    "tools/helpers": "dom0 boot helpers (xen-init-dom0, init-xenstore-domain): dom0 inputs only",
    "tools/hotplug": "hotplug shell scripts: for dom0 backends they read backend nodes only dom0 writes",
    "tools/python": "Python bindings pass xenstore values through as bytes; the parsing of guest-written "
                    "values (qmemman meminfo) is in qubes-core-admin, outside this wave",
    "tools/pygrub": "pygrub: the package configures --disable-pygrub",
    "tools/libfsimage": "filesystem images for pygrub, which is disabled",
    "tools/9pfsd": "9pfs backend daemon: Qubes configures no 9pfs devices",
    "tools/debugger": "kdd and gdbsx front ends: debugging tools a dom0 admin starts by hand",
    "tools/xenpaging": "memory paging daemon: CONFIG_MEM_PAGING is off",
    "tools/xenmon": "monitoring tools reading hypervisor trace buffers (dom0)",
    "tools/xentrace": "trace tools reading hypervisor trace buffers (dom0); CONFIG_TRACEBUFFER is off",
    "tools/xentop": "statistics display from hypercalls (dom0)",
    "tools/xenpmd": "power-management daemon reading dom0 ACPI battery files",
    "tools/misc": "dom0 administration utilities (xen-hptool, xenpm, xen-cpuid, ...) with dom0 inputs",
    "tools/tests": "test programs, not shipped",
    "tools/fuzz": "fuzzing harnesses, not shipped",
    "tools/golang": "Go bindings, not built by the package",
    "tools/flask": "FLASK policy tools: XSM is off",
    "tools/xcutils": "readnotes and lsevtchn: dom0 utilities",
    "tools/xs-clients": "xenstore-read/-write command line clients: print what they read",
    "tools/examples": "example configuration files",
    "tools/cross-install": "build helper script",
    "tools/libacpi": "ACPI tables libxl builds for PVH guests from the dom0 config (Qubes patch 1013 adds a "
                     "SLIC table from a dom0 file)",
    "tools/libs/store": "libxenstore client: parses replies from xenstored, which runs in dom0",
    "tools/libs/guest": "domain builder and save/restore: Qubes boots qubes from dom0-supplied kernels "
                        "(VM-provided kernels are loaded inside the qube by GRUB) and never restores images",
    "tools/libs/ctrl": "hypercall wrappers: data comes from the hypervisor or the dom0 caller",
    "tools/libs/foreignmemory": "mapping wrappers around the dom0 privcmd driver",
    "tools/libs/gnttab": "wrappers around the dom0 gntdev/gntalloc drivers",
    "tools/libs/evtchn": "wrappers around the dom0 evtchn driver",
    "tools/libs/call": "hypercall buffer wrappers around privcmd",
    "tools/libs/devicemodel": "dm_op wrappers for a device model running in dom0 (Qubes runs QEMU in stub domains)",
    "tools/libs/toolcore": "handle bookkeeping for the libraries above",
    "tools/libs/toollog": "logging helpers",
    "tools/libs/hypfs": "hypfs client for dom0",
    "tools/libs/stat": "statistics library used by xentop (dom0)",
    "tools/libs/util": "libxlutil: parses dom0 xl configuration files",
    "tools/libs/manage": "domain-state wrappers around libxenctrl (dom0)",
    "tools/include": "headers; a header is in scope when an included file uses its inline functions",
}


def read_tsv(path):
    with open(path, newline="") as f:
        return list(csv.DictReader(f, delimiter="\t", quoting=csv.QUOTE_NONE))


def write_tsv(path, header, rows):
    os.makedirs(os.path.dirname(path) or ".", exist_ok=True)
    with open(path, "w") as f:
        f.write("\t".join(header) + "\n")
        for row in rows:
            f.write("\t".join(str(c).replace("\t", " ") for c in row) + "\n")


def line_count(path):
    with open(path, "rb") as f:
        return len(f.read().splitlines())


class Tree:
    def __init__(self, name):
        self.name = name
        self.src = f"trees/{name}"
        self.build = f"work/build-{name}"
        self.tools_build = f"work/tools-{name}"
        self.meta = f"meta/{name}"
        self.patch_lines = json.load(open(f"{self.meta}/patch-lines.json"))

    def resolve(self, path):
        """Map a build path to a tree path (symlinks the build creates are followed)."""
        full = os.path.join(self.build, path)
        if os.path.islink(full):
            return os.path.relpath(os.path.realpath(full), os.path.realpath(self.build))
        return path if os.path.exists(os.path.join(self.src, path)) else None

    def patches_of(self, path, start=None, end=None):
        lines = self.patch_lines.get(path, {})
        nums = set()
        for ln, ps in lines.items():
            if start is None or start <= int(ln) <= end:
                nums.update(ps)
        return sorted(nums)


def select_hypervisor(t):
    built = read_tsv(f"{t.meta}/build/built-files.tsv")
    objects = read_tsv(f"{t.meta}/build/objects.tsv")
    syms = {l.split()[-1] for l in open(f"{t.meta}/build/xen-syms.nm") if l.strip()}
    asm = collections.defaultdict(list)
    for r in read_tsv(f"{t.meta}/build/asm-functions.tsv"):
        asm[r["path"]].append(r)
    objs_of = collections.defaultdict(list)
    for r in objects:
        objs_of[r["source"]].append(r["object"])
    boot_mk = open(os.path.join(t.src, "xen/arch/x86/boot/Makefile")).read()
    head_bin = {f"xen/arch/x86/boot/{o[:-2]}.c" for line in re.findall(r"^head-bin-objs\s*:?=\s*(.*)$", boot_mk, re.M)
                for o in line.split() if o.endswith(".o")}
    selected, nb, generated = {}, {}, []
    for r in built:
        p = r["path"]
        if not p.startswith("xen/") or p.startswith("xen/tools/"):
            continue
        real = t.resolve(p)
        if real is None:
            generated.append(p)
            continue
        if r["role"] == "header":
            if int(r["dwarf_functions"]) > 0:
                selected[real] = "header"
            continue
        if r["role"] == "included-source":
            selected.setdefault(real, "included")
            continue
        if r["linked_cu"] == "yes":
            selected[real] = "source"
        elif any(o.endswith(".32.o") for o in objs_of[p]) or real in head_bin:
            selected.setdefault(real, "boot32")
        elif real in HELPERS:
            selected[real] = "helper"
        elif objs_of[p] and all(not o.endswith((".o", ".s", ".i")) for o in objs_of[p]):
            nb[real] = "host build tool, runs on the build machine"
        elif p.endswith(".S") and any(a["function"] in syms for a in asm.get(p, [])):
            selected[real] = "source"
        else:
            in_lib = all(re.match(r"xen/(arch/x86/)?lib/", "xen/" + o) for o in objs_of[p])
            nb[real] = ("compiled into lib.a; nothing in the image references it" if in_lib
                        else "compiled only as a build probe or intermediate-link helper, not part of the image")
    return selected, nb, generated


def libxl_decision(path, tree_root):
    base = os.path.basename(path)
    if base.startswith("_libxl_save_msgs_"):
        return "exclude", SAVE_MSGS
    if base.startswith("_libxl_"):
        return "exclude", "generated code: IDL (de)serialisers for the dom0 domain config"
    if base == "dsdt_pvh.c" or path.startswith("tools/libacpi/"):
        return "exclude", TOOLS_DIRS["tools/libacpi"]
    if base in LIBXL_UNUSED:
        return "exclude", LIBXL_UNUSED[base]
    for prefix, reason in LIBXL_UNUSED_PREFIX:
        if base.startswith(prefix):
            return "exclude", reason
    text = open(os.path.join(tree_root, path), errors="replace").read()
    if READER.search(text):
        return "include", "reads xenstore, registers xenstore watches, or receives QMP/JSON replies"
    if base == "libxl_cpuid.c":
        return "exclude", "its JSON code (de)serialises the dom0 domain config"
    return "exclude", "no xenstore read or watch and no QMP/JSON input: its inputs come from dom0 callers"


def select_tools(t):
    cus = read_tsv(f"{t.meta}/tools/cus.tsv")
    decisions = {}
    for r in cus:
        p = r["cu"]
        if p in decisions or not os.path.exists(os.path.join(t.src, p)) and not p.startswith("tools/libs/light/_"):
            continue
        if p.startswith("tools/libs/light/") or p.startswith("tools/libacpi/"):
            decisions[p] = libxl_decision(p, t.src)
        elif p.startswith("tools/libs/store/"):
            decisions[p] = ("exclude", TOOLS_DIRS["tools/libs/store"])
        else:
            decisions[p] = ("include", "compiled into " + r["binary"])
    client = "tools/console/client/main.c"
    if os.path.exists(os.path.join(t.tools_build, "tools/console/client/main.o")):
        decisions[client] = ("include", "compiled into tools/console/client/xenconsole")
    for p, obj_dirs in sorted(compiled_tools_sources(t).items()):
        if p not in decisions:
            decisions[p] = ("exclude", compiled_tools_reason(p, obj_dirs, t.src))
    return decisions


def compiled_tools_sources(t):
    """{source: object dirs} of every object the tools build compiled, from the .d files it wrote in the container."""
    sources = collections.defaultdict(set)
    for dirpath, _, files in os.walk(os.path.join(t.tools_build, "tools")):
        obj_dir = os.path.relpath(dirpath, t.tools_build)
        for f in files:
            if f.endswith((".o", ".opic")):
                with open(os.path.join(dirpath, f".{f}.d"), errors="replace") as dep:
                    src = re.match(r"[^:]+:\s*(\S+)", dep.read().replace("\\\n", " ")).group(1)
                full = os.path.normpath(os.path.join(CONTAINER_ROOT, obj_dir, src))
                sources[os.path.relpath(full, CONTAINER_ROOT)].add(obj_dir)
    return sources


def compiled_tools_reason(path, obj_dirs, tree_root):
    """Why a compiled tools source outside the compile units of the binaries in scope is left out; halts without one."""
    if path in TOOLS_UNSHIPPED:
        return TOOLS_UNSHIPPED[path]
    reasons = sorted(f"compiled in {d}/: {TOOLS_DIRS[d]}" for d in obj_dirs if d in TOOLS_DIRS)
    if reasons:
        return "; ".join(reasons)
    if path.startswith(("tools/libs/light/", "tools/libacpi/")):
        decision, reason = libxl_decision(path, tree_root)
        if decision == "exclude":
            return reason
    sys.exit(f"compiled tools source with no decision: {path} (objects in {', '.join(sorted(obj_dirs))})")


def run_ctags(t, files):
    os.makedirs(f"{t.meta}/ctags", exist_ok=True)
    lst = os.path.abspath(f"{t.meta}/ctags/files.txt")
    with open(lst, "w") as f:
        f.write("\n".join(sorted(files)) + "\n")
    out = os.path.abspath(f"{t.meta}/ctags")
    if os.path.exists(f"{out}/tags.json"):
        os.remove(f"{out}/tags.json")
    subprocess.run(["podman", "run", "--rm", "--network=none", "-v", f"{os.path.abspath(t.src)}:/t:ro",
                    "-v", f"{out}:/o", IMAGE, "sh", "-c",
                    "cd /t && ctags --output-format=json --fields=+neK --kinds-C=f --language-force=C "
                    "-L /o/files.txt -o /o/tags.json"], check=True)
    tags = collections.defaultdict(list)
    with open(f"{out}/tags.json") as f:
        for line in f:
            d = json.loads(line)
            if d.get("_type") == "tag" and d.get("kind") == "function":
                tags[d["path"]].append((d["name"], int(d["line"]), int(d.get("end", d["line"]))))
    return tags


def body_end(src_lines, decl):
    """End line of the body that opens at or after line decl, or None if a ';' comes first."""
    depth, started, in_block = 0, False, False
    for i in range(decl - 1, len(src_lines)):
        s, j, quote = src_lines[i], 0, None
        while j < len(s):
            c = s[j]
            if in_block:
                if s.startswith("*/", j):
                    in_block, j = False, j + 2
                    continue
            elif quote:
                if c == "\\":
                    j += 1
                elif c == quote:
                    quote = None
            elif s.startswith("/*", j):
                in_block, j = True, j + 2
                continue
            elif s.startswith("//", j):
                break
            elif c in "\"'":
                quote = c
            elif c == "{":
                depth, started = depth + 1, True
            elif c == "}":
                depth -= 1
                if started and depth == 0:
                    return i + 1
            elif c == ";" and not started:
                return None
            j += 1
        if not started and i - decl > 8:
            return None
    return None


def merge_functions(t, path, kind, ctags_funcs, dwarf_rows, asm_rows, check_rows, src_lines):
    """Rows of the function list: (function, start, end, kind, built, qubes_patches, dwarf_names)."""
    if kind == "asm":
        rows = [(a["function"], int(a["start"]), int(a["end"]), "asm", "yes") for a in asm_rows]
        rows = sorted(set(rows), key=lambda r: (r[1], r[2], r[0]))
        return [r + (",".join(map(str, t.patches_of(path, r[1], r[2]))) or "-", "-") for r in rows]
    funcs = [[name, start, end, "function", "no" if dwarf_rows is not None else "unknown", set()]
             for name, start, end in sorted(ctags_funcs, key=lambda x: (x[1], x[0]))]
    extra = []
    for d in dwarf_rows or []:
        name, decl = d["function"], int(d["decl_line"])
        same = [f for f in funcs if f[0] == name]
        if same:
            target = min(same, key=lambda f: abs(f[1] - decl))
        else:
            inside = [f for f in funcs if f[1] - 1 <= decl <= f[2]]
            target = min(inside, key=lambda f: f[2] - f[1]) if inside else None
        if target is None:
            extra.append((name, decl))
            continue
        target[4] = "yes"
        if target[0] != name:
            target[5].add(name)
    for name, decl in sorted(set(extra), key=lambda x: (x[1], x[0])):
        line = src_lines[decl - 1] if 0 < decl <= len(src_lines) else ""
        end = body_end(src_lines, decl) if re.search(r"\b" + re.escape(name) + r"\b", line) else None
        if end:
            funcs.append([name, decl, end, "function", "yes", set()])
            check_rows.append((t.name, path, name, decl, f"definition ctags did not parse; body {decl}-{end} "
                               "found by brace matching"))
        else:
            funcs.append([name, decl, decl, "macro-expanded", "yes", set()])
            check_rows.append((t.name, path, name, decl, "DWARF function generated by a macro at this line"))
    funcs.sort(key=lambda f: (f[1], f[2], f[0]))
    return [(f[0], f[1], f[2], f[3], f[4], ",".join(map(str, t.patches_of(path, f[1], f[2]))) or "-",
             ",".join(sorted(f[5])) or "-") for f in funcs]


def read_config(path):
    with open(path) as f:
        return set(re.findall(r"^(CONFIG_\w+)=[ym]$", f.read(), re.M))


def makefile_objects(mk):
    """(objects, conditions) of each obj-/lib- assignment; a condition is (CONFIG option, wanted set or not)."""
    conds, out = [], []
    with open(mk, errors="replace") as f:
        text = f.read().replace("\\\n", " ")
    for line in text.splitlines():
        s = line.strip()
        m = (re.match(r"(ifeq|ifneq)\s*\(\s*\$\((CONFIG_\w+)\)\s*,\s*y\s*\)", s)
             or re.match(r"(ifdef|ifndef)\s+(CONFIG_\w+)", s))
        if m:
            conds.append((m.group(2), m.group(1) in ("ifeq", "ifdef")))
        elif re.match(r"if(eq|neq|def|ndef)\b", s):
            conds.append(None)
        elif re.match(r"else\b", s) and conds:
            top = conds.pop()
            conds.append(top and (top[0], not top[1]))
        elif re.match(r"endif\b", s) and conds:
            conds.pop()
        else:
            a = re.match(r"(?:obj|lib)(?:-bin)?-(?:y|\$\((CONFIG_\w+)\))\s*[+:]?=(.*)", s)
            if a:
                own = [(a.group(1), True)] if a.group(1) else []
                out.append((a.group(2).split(), [c for c in conds if c] + own))
    return out


def makefile_reason(tree_root, path, config):
    """Why the build skipped path: the first CONFIG condition on its Makefile chain that config does not meet."""
    d, name = os.path.split(path)
    obj = re.sub(r"\.[cS]$", ".o", name)
    probe = d
    while probe.startswith("xen"):
        mk = os.path.join(tree_root, probe, "Makefile")
        if os.path.exists(mk):
            target = obj if probe == d else os.path.relpath(d, probe).split("/")[0] + "/"
            for objects, conds in makefile_objects(mk):
                if target not in objects:
                    continue
                for option, wanted in conds:
                    if (option in config) != wanted:
                        return f"not compiled: {option} is {'not ' if wanted else ''}set in the Qubes config"
        probe = os.path.dirname(probe)
    return "not compiled in the x86 build"


def nb_hypervisor(t, selected, nb, config):
    rows = {}
    for root, _, files in os.walk(os.path.join(t.src, "xen")):
        for f in files:
            if not f.endswith((".c", ".S")):
                continue
            p = os.path.relpath(os.path.join(root, f), t.src)
            if p in selected:
                continue
            if p in nb:
                rows[p] = nb[p]
            elif p.startswith("xen/tools/") or p.startswith("xen/scripts/"):
                rows[p] = "host build tool, runs on the build machine"
            elif re.match(r"xen/arch/(arm|riscv|ppc)/", p):
                rows[p] = "other architecture"
            else:
                rows[p] = makefile_reason(t.src, p, config)
    return rows


def earlier_reviews(paths):
    hits = collections.defaultdict(list)
    for line in open("meta/review-hits.txt", errors="replace"):
        m = re.match(r"\./(.+?):(\d+):(.+)$", line.rstrip("\n"))
        if not m:
            continue
        rec, ln, pat = m.groups()
        path = pat if pat.startswith("tools/") else "xen/" + pat
        if path in paths:
            hits[path].append((rec, int(ln)))

    def rank(rec):
        name = os.path.basename(rec)
        if rec.startswith("ENTRY-XEN-20261217/INVENTORY"):
            return 0
        if re.match(r"(covered-clean|reviews|FINDINGS|INVENTORY|NOTES|SUMMARY)", name):
            return 1
        return 2
    out = {}
    for path, items in hits.items():
        items = sorted(set(items), key=lambda x: (rank(x[0]), x[0], x[1]))
        out[path] = items
    return out


def main():
    os.chdir(sys.argv[1] if len(sys.argv) > 1 else ".")
    scope_rows, extra_rows, tools_rows, check_rows, review_rows = [], [], [], [], []
    for name in TREES:
        t = Tree(name)
        selected, nb, generated = select_hypervisor(t)
        tools_dec = select_tools(t)
        tools_inc = {p for p, (d, _) in tools_dec.items() if d == "include"}
        dwarf = collections.defaultdict(list)
        for r in read_tsv(f"{t.meta}/build/dwarf-functions.tsv"):
            real = t.resolve(r["path"]) or r["path"]
            r["cu"] = t.resolve(r["cu"]) or r["cu"]
            dwarf[real].append(r)
        tools_dwarf = collections.defaultdict(list)
        for r in read_tsv(f"{t.meta}/tools/dwarf-functions.tsv"):
            tools_dwarf[r["path"]].append(r)
        tools_headers = {}
        for p, rows in tools_dwarf.items():
            if p.endswith(".h") and p.startswith("tools/") and os.path.exists(os.path.join(t.src, p)):
                users = {r["cu"] for r in rows} & tools_inc
                if users:
                    tools_headers[p] = users
        asm = collections.defaultdict(list)
        for r in read_tsv(f"{t.meta}/build/asm-functions.tsv"):
            asm[t.resolve(r["path"]) or r["path"]].append(r)
        nb_rows = nb_hypervisor(t, selected, nb, read_config(f"{t.build}/xen/.config"))
        tools_nb = {}
        for d in ("tools/xenstored", "tools/console/daemon", "tools/console/client", "tools/vchan",
                  "tools/libs/vchan", "tools/libs/light"):
            for f in sorted(os.listdir(os.path.join(t.src, d))):
                p = f"{d}/{f}"
                if f.endswith(".c") and p not in tools_dec:
                    tools_nb[p] = "not compiled for Linux x86 with the package's configure options"
        ctags_files = [p for p, k in selected.items() if not p.endswith(".S")]
        ctags_files += [p for p in nb_rows if p.endswith(".c")]
        ctags_files += list(tools_dec) + list(tools_headers) + list(tools_nb)
        ctags_files = [p for p in ctags_files if os.path.exists(os.path.join(t.src, p))]
        tags = run_ctags(t, set(ctags_files))

        classes = {}
        for p, kind in selected.items():
            c = scope_rules.classify(p, scope_rules.HYP_RULES)
            if c:
                classes[p] = c
        unclassified = []
        for p, kind in selected.items():
            if p in classes:
                continue
            if kind != "header":
                unclassified.append(p)
                continue
            users = collections.Counter()
            examples = collections.defaultdict(set)
            for r in dwarf.get(p, []):
                cu = r["cu"]
                cls = classes.get(cu, scope_rules.classify(cu, scope_rules.HYP_RULES) or (None,))[0]
                if cls:
                    users[cls] += 1
                    examples[cls].add(cu)
            if not users:
                unclassified.append(p)
                continue
            cls = min(users, key=lambda c: CLASS_RANK[c])
            ex = ", ".join(sorted(examples[cls])[:3])
            note = (f"inline functions used by {sum(users.values())} compile-unit uses "
                    f"({', '.join(f'{k} {v}' for k, v in sorted(users.items()))}), e.g. {ex}")
            classes[p] = (cls, "core" if cls == "G" else cls.lower(), note)
        for p in list(tools_inc) + list(tools_headers):
            c = scope_rules.classify(p, scope_rules.TOOLS_RULES)
            if c is None:
                unclassified.append(p)
            else:
                classes[p] = c
        if unclassified:
            sys.exit(f"{name}: unclassified files:\n" + "\n".join(sorted(unclassified)))

        all_paths = set(selected) | tools_inc | set(tools_headers)
        for p in sorted(all_paths):
            kind = selected.get(p) or ("tools-header" if p in tools_headers else "tools")
            if p.endswith(".S"):
                fkind, drows = "asm", None
            elif kind == "boot32":
                fkind, drows = "c", None
            elif kind == "helper":
                fkind, drows = "c", []
            elif kind.startswith("tools"):
                fkind, drows = "c", tools_dwarf.get(p, [])
            else:
                fkind, drows = "c", dwarf.get(p, [])
            with open(os.path.join(t.src, p), errors="replace") as f:
                src_lines = f.read().splitlines()
            rows = merge_functions(t, p, fkind, tags.get(p, []), drows, asm.get(p, []), check_rows, src_lines)
            write_tsv(f"functions/{name}/{p}.tsv",
                      ["function", "start", "end", "kind", "built", "qubes_patches", "dwarf_names"], rows)
            cls, category, note = classes[p]
            extra_rows.append((name, p, category, kind, len(rows)))
            scope_rows.append([name, p, line_count(os.path.join(t.src, p)), len(rows), cls, note,
                               "", ",".join(map(str, t.patches_of(p))) or "-"])
        for p, reason in sorted(nb_rows.items()):
            n = len(tags.get(p, [])) if p.endswith(".c") else len({a["function"] for a in asm.get(p, [])})
            scope_rows.append([name, p, line_count(os.path.join(t.src, p)), n, "NB", reason, "",
                               ",".join(map(str, t.patches_of(p))) or "-"])
        for p, reason in sorted(tools_nb.items()):
            scope_rows.append([name, p, line_count(os.path.join(t.src, p)), len(tags.get(p, [])), "NB", reason,
                               "", ",".join(map(str, t.patches_of(p))) or "-"])
        for p, (decision, reason) in sorted(tools_dec.items()):
            tools_rows.append((name, p, decision, reason))
        for p, users in sorted(tools_headers.items()):
            tools_rows.append((name, p, "include", "header whose inline functions included files use: "
                               + ", ".join(sorted(users)[:3])))
        for d, reason in sorted(TOOLS_DIRS.items()):
            if os.path.isdir(os.path.join(t.src, d)):
                tools_rows.append((name, d + "/", "exclude", reason))
        with open(f"{t.meta}/generated.txt", "w") as f:
            f.write("\n".join(sorted(set(generated))) + "\n")

    paths = {r[1] for r in scope_rows}
    reviews = earlier_reviews(paths)
    for r in scope_rows:
        items = reviews.get(r[1], [])
        cites = [f"{rec}:{ln}" for rec, ln in items[:4]]
        if len(items) > 4:
            cites.append(f"+{len(items) - 4} more in earlier-reviews.tsv")
        r[6] = "; ".join(cites) or "none found"
    for p, items in sorted(reviews.items()):
        review_rows += [(p, f"{rec}:{ln}") for rec, ln in items]
    order = {"G": 0, "D0": 1, "BOOT": 2, "NB": 3}
    scope_rows.sort(key=lambda r: (r[0], order[r[4]], r[1]))
    write_tsv("scope.tsv", ["tree", "path", "lines", "functions", "class", "reachability note",
                            "earlier review", "qubes patches touching it"], scope_rows)
    write_tsv("meta/scope-extra.tsv", ["tree", "path", "category", "kind", "functions"], extra_rows)
    write_tsv("tools-selection.tsv", ["tree", "path", "decision", "reason"], tools_rows)
    write_tsv("earlier-reviews.tsv", ["path", "record"], review_rows)
    write_tsv("meta/function-check.tsv", ["tree", "path", "function", "line", "note"], check_rows)
    summary = collections.Counter((r[0], r[4]) for r in scope_rows)
    for k in sorted(summary):
        print(k, summary[k])
    print("macro-expanded functions:", len(check_rows))


if __name__ == "__main__":
    main()

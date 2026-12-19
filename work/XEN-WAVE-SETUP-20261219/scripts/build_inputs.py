#!/usr/bin/env python3
"""Derive what went into a build from the build itself.

usage: build_inputs.py hyp BUILD_ROOT TREE_ROOT OUT_DIR
       build_inputs.py tools BUILD_ROOT TREE_ROOT OUT_DIR BINARY...

hyp mode reads the kbuild .cmd files and xen/xen-syms of a built hypervisor
tree and writes to OUT_DIR:
  objects.tsv          object, source, number of dependencies
  built-files.tsv      every file the compiler read for an object, with its role
  dwarf-functions.tsv  every function definition DWARF records, by declaring
                       file (out-of-line and inline alike)
  asm-functions.tsv    symbols defined by assembly sources, with the source
                       lines the assembler recorded for them
  xen-syms.nm          nm -S --defined-only of xen-syms
tools mode writes cus.tsv (binary, compile unit) and dwarf-functions.tsv for
the given binaries (paths relative to BUILD_ROOT).
"""
import collections
import os
import re
import subprocess
import sys

from elftools.elf.elffile import ELFFile


class Paths:
    def __init__(self, build):
        self.prefixes = ("/b/", build.rstrip("/") + "/")

    def rel(self, p):
        p = os.path.normpath(p)
        for prefix in self.prefixes:
            if p.startswith(prefix):
                p = p[len(prefix):]
        return p[2:] if p.startswith("./") else p


def cu_file_table(dw, cu, paths):
    top = cu.get_top_DIE()
    comp = top.attributes.get("DW_AT_comp_dir")
    comp = comp.value.decode() if comp else ""
    lp = dw.line_program_for_CU(cu)
    if lp is None:
        return comp, lp, lambda i: None
    ver = lp.header.version
    dirs = [d.decode() if isinstance(d, bytes) else d.DW_LNCT_path.decode()
            for d in lp["include_directory"]]
    files = []
    for fe in lp["file_entry"]:
        name = fe.name.decode() if hasattr(fe, "name") else fe.DW_LNCT_path.decode()
        didx = fe.dir_index if hasattr(fe, "dir_index") else fe.DW_LNCT_directory_index
        if ver >= 5:
            d = dirs[didx] if didx < len(dirs) else ""
        else:
            d = comp if didx == 0 else dirs[didx - 1]
        files.append(paths.rel(os.path.join(comp, d, name)))

    def lookup(index):
        i = index if ver >= 5 else index - 1
        return files[i] if 0 <= i < len(files) else None
    return comp, lp, lookup


def dwarf_functions(binary, paths):
    out, cus = [], []
    with open(binary, "rb") as fh:
        elf = ELFFile(fh)
        if not elf.has_dwarf_info():
            return cus, out
        dw = elf.get_dwarf_info()
        for cu in dw.iter_CUs():
            top = cu.get_top_DIE()
            comp, _, lookup = cu_file_table(dw, cu, paths)
            cu_name = paths.rel(os.path.join(comp, top.attributes["DW_AT_name"].value.decode()))
            cus.append(cu_name)
            for die in top.iter_children():
                if die.tag != "DW_TAG_subprogram":
                    continue
                a = die.attributes
                if "DW_AT_declaration" in a or "DW_AT_name" not in a or "DW_AT_decl_file" not in a:
                    continue
                path = lookup(a["DW_AT_decl_file"].value)
                if path is None:
                    continue
                line = a["DW_AT_decl_line"].value if "DW_AT_decl_line" in a else 0
                kind = "inline" if "DW_AT_inline" in a else "outline"
                out.append((path, a["DW_AT_name"].value.decode(), line, kind, cu_name))
    return cus, out


def asm_functions(obj_path, paths):
    rows = []
    with open(obj_path, "rb") as fh:
        elf = ELFFile(fh)
        symtab = elf.get_section_by_name(".symtab")
        if not elf.has_dwarf_info() or symtab is None:
            return rows
        dw = elf.get_dwarf_info()
        entries = collections.defaultdict(list)
        for cu in dw.iter_CUs():
            _, lp, lookup = cu_file_table(dw, cu, paths)
            if lp is None:
                continue
            for entry in lp.get_entries():
                st = entry.state
                if st is not None and not st.end_sequence:
                    entries[st.address].append((lookup(st.file), st.line))
        addrs = sorted(entries)
        by_sec = collections.defaultdict(list)
        for s in symtab.iter_symbols():
            if s["st_info"]["type"] not in ("STT_FUNC", "STT_NOTYPE") or not s.name \
                    or s.name.startswith(".L") or not isinstance(s["st_shndx"], int):
                continue
            sec = elf.get_section(s["st_shndx"])
            if sec["sh_flags"] & 0x4:
                by_sec[sec.name].append((s["st_value"], s.name, s["st_size"], s["st_info"]["type"],
                                         s["st_info"]["bind"]))
        for sec_name, syms in by_sec.items():
            syms.sort()
            for i, (value, name, size, typ, bind) in enumerate(syms):
                nxt = next((v for v, *_ in syms[i + 1:] if v > value), None)
                end_addr = value + size if size else nxt
                inside = [fl for a in addrs if a >= value and (end_addr is None or a < end_addr)
                          for fl in entries[a]]
                if not inside:
                    continue
                first_file = inside[0][0]
                lines = [l for f, l in inside if f == first_file]
                rows.append((first_file, name, min(lines), max(lines), sec_name, typ, bind, size))
    return rows


def parse_cmd_files(xen_dir, paths):
    objects, deps_of = {}, {}
    for root, _, files in os.walk(xen_dir):
        for f in files:
            if not (f.startswith(".") and f.endswith(".cmd")):
                continue
            text = open(os.path.join(root, f), errors="replace").read()
            m = re.search(r"^source_(\S+) := (\S+)", text, re.M)
            if not m:
                continue
            target, source = m.group(1), m.group(2)
            block = re.search(r"^deps_\S+ := \\\n((?:  .*\\\n)*(?:  .*\n)?)", text, re.M)
            deps = []
            if block:
                for line in block.group(1).splitlines():
                    item = line.strip().rstrip("\\").strip()
                    if item and not item.startswith("$(wildcard"):
                        deps.append(item if item.startswith("/") else paths.rel(os.path.join("xen", item)))
            objects[target] = paths.rel(os.path.join("xen", source))
            deps_of[target] = deps
    return objects, deps_of


def write_tsv(path, header, rows):
    with open(path, "w") as f:
        f.write("\t".join(header) + "\n")
        for row in rows:
            f.write("\t".join(map(str, row)) + "\n")


def hyp(build, tree, out):
    paths = Paths(build)
    xen_dir = os.path.join(build, "xen")
    objects, deps_of = parse_cmd_files(xen_dir, paths)
    write_tsv(os.path.join(out, "objects.tsv"), ["object", "source", "deps"],
              [(t, objects[t], len(deps_of[t])) for t in sorted(objects)])
    cus, funcs = dwarf_functions(os.path.join(xen_dir, "xen-syms"), paths)
    funcs = sorted(set(funcs))
    write_tsv(os.path.join(out, "dwarf-functions.tsv"), ["path", "function", "decl_line", "kind", "cu"], funcs)
    cu_set = set(cus)
    role, users = {}, collections.defaultdict(set)
    for target, src in objects.items():
        users[src].add(target)
        if src.endswith((".c", ".S")):
            role.setdefault(src, "source")
        for d in deps_of[target]:
            users[d].add(target)
            role.setdefault(d, "included-source" if d.endswith((".c", ".S")) else "header")
    per_file = collections.Counter(p for p, n, *_ in set((r[0], r[1]) for r in funcs))
    rows = []
    for path in sorted(role):
        in_tree = "yes" if os.path.exists(os.path.join(tree, path)) else "generated"
        objs = sorted(users[path])
        rows.append((path, role[path], in_tree, "yes" if path in cu_set else "no",
                     f"{len(objs)}:{','.join(objs[:3])}", per_file.get(path, 0)))
    write_tsv(os.path.join(out, "built-files.tsv"),
              ["path", "role", "in_tree", "linked_cu", "objects", "dwarf_functions"], rows)
    asm_rows = []
    for target, src in sorted(objects.items()):
        obj = os.path.join(xen_dir, target)
        if src.endswith(".S") and target.endswith(".o") and os.path.exists(obj):
            asm_rows.extend(asm_functions(obj, paths))
    write_tsv(os.path.join(out, "asm-functions.tsv"),
              ["path", "function", "start", "end", "section", "type", "bind", "size"], sorted(set(asm_rows)))
    nm = subprocess.run(["nm", "-S", "--defined-only", os.path.join(xen_dir, "xen-syms")],
                        capture_output=True, text=True, check=True).stdout
    with open(os.path.join(out, "xen-syms.nm"), "w") as f:
        f.write(nm)
    print(f"objects={len(objects)} files={len(role)} cus={len(cus)} dwarf_functions={len(funcs)} "
          f"asm_functions={len(set(asm_rows))}")


def tools(build, out, binaries):
    paths = Paths(build)
    cu_rows, func_rows = [], []
    for b in binaries:
        cus, funcs = dwarf_functions(os.path.join(build, b), paths)
        cu_rows += [(b, c) for c in cus]
        func_rows += [(b,) + f for f in funcs]
    write_tsv(os.path.join(out, "cus.tsv"), ["binary", "cu"], sorted(set(cu_rows)))
    write_tsv(os.path.join(out, "dwarf-functions.tsv"),
              ["binary", "path", "function", "decl_line", "kind", "cu"], sorted(set(func_rows)))
    print(f"binaries={len(binaries)} cus={len(set(cu_rows))} dwarf_functions={len(set(func_rows))}")


def main():
    mode, build, tree, out = sys.argv[1:5]
    os.makedirs(out, exist_ok=True)
    if mode == "hyp":
        hyp(build, tree, out)
    elif mode == "tools":
        tools(build, out, sys.argv[5:])
    else:
        sys.exit(__doc__)


if __name__ == "__main__":
    main()

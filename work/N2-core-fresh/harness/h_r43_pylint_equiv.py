#!/usr/bin/env python3
"""N2 harness: is qubes-core-admin release4.3 a1bc31ab ("Adjust for pylint 4.2")
behaviour-neutral against its parent 16d5a733?

usage: h_r43_pylint_equiv.py <pre-tree> <post-tree>

1. Every file that differs between the two trees is listed (sha256).
2. Each changed .py file is compiled from both trees and the code objects are
   compared function by function: opcodes+arguments (dis, line numbers and
   positions ignored), constants (docstrings included, compared separately),
   names. A trailing bare `return` vs `return None` vs `pass` compiles to the
   same RETURN_CONST/None, so any real control-flow change would show up.
3. Docstrings that changed are rendered with docutils (pre and post) and the
   system messages are counted, to see whether the reST is still valid.
"""
import dis
import hashlib
import json
import os
import sys
import types

pre, post = sys.argv[1], sys.argv[2]


def sha(path):
    if os.path.islink(path):
        return "symlink:" + os.readlink(path)
    with open(path, "rb") as fd:
        return hashlib.sha256(fd.read()).hexdigest()


def walk(root):
    out = {}
    for d, _dirs, files in os.walk(root):
        for f in files:
            p = os.path.join(d, f)
            rel = os.path.relpath(p, root)
            if rel.startswith("test-packages/qubes.egg-info") or "__pycache__" in rel:
                continue
            out[rel] = sha(p)
    return out


a, b = walk(pre), walk(post)
changed = sorted(k for k in set(a) | set(b) if a.get(k) != b.get(k))


def code_objects(code, prefix=""):
    name = prefix + code.co_name
    yield name, code
    for const in code.co_consts:
        if isinstance(const, types.CodeType):
            yield from code_objects(const, name + ".")


def normalize(code):
    ins = []
    for i in dis.get_instructions(code):
        arg = i.argrepr
        if isinstance(i.argval, types.CodeType):
            arg = "<code %s>" % i.argval.co_name
        if i.opname.startswith("JUMP") or "JUMP" in i.opname or i.opname in (
            "FOR_ITER",
            "SEND",
            "SETUP_FINALLY",
        ):
            arg = "<jump>"
        ins.append((i.opname, arg))
    return ins


def nondoc_consts(code):
    doc = code.co_consts[0] if code.co_consts else None
    res = []
    for c in code.co_consts:
        if isinstance(c, types.CodeType):
            res.append("<code %s>" % c.co_name)
        else:
            res.append(repr(c))
    return res, doc


report = {"changed_files": changed, "files": {}}
doc_changes = []
for rel in changed:
    if not rel.endswith(".py"):
        report["files"][rel] = "not python"
        continue
    with open(os.path.join(pre, rel), encoding="utf-8") as fd:
        ca = compile(fd.read(), rel, "exec")
    with open(os.path.join(post, rel), encoding="utf-8") as fd:
        cb = compile(fd.read(), rel, "exec")
    oa, ob = dict(code_objects(ca)), dict(code_objects(cb))
    entry = {
        "functions_pre": len(oa),
        "functions_post": len(ob),
        "only_pre": sorted(set(oa) - set(ob)),
        "only_post": sorted(set(ob) - set(oa)),
        "instruction_diffs": [],
        "const_diffs": [],
        "names_diffs": [],
    }
    for name in sorted(set(oa) & set(ob)):
        x, y = oa[name], ob[name]
        if normalize(x) != normalize(y):
            entry["instruction_diffs"].append(
                {
                    "function": name,
                    "pre": [f"{o} {r}" for o, r in normalize(x)][-12:],
                    "post": [f"{o} {r}" for o, r in normalize(y)][-12:],
                }
            )
        cx, cy = nondoc_consts(x), nondoc_consts(y)
        if cx[0] != cy[0]:
            only_doc = (
                isinstance(cx[1], str)
                and isinstance(cy[1], str)
                and cx[0][1:] == cy[0][1:]
            )
            if only_doc:
                doc_changes.append((rel, name, cx[1], cy[1]))
                entry["const_diffs"].append(
                    {"function": name, "kind": "docstring only"}
                )
            else:
                entry["const_diffs"].append(
                    {"function": name, "kind": "CONSTANTS DIFFER"}
                )
        if (x.co_names, x.co_varnames) != (y.co_names, y.co_varnames):
            entry["names_diffs"].append(name)
    report["files"][rel] = entry

report["docstrings"] = []
try:
    import docutils.core
    import docutils.utils
    import inspect

    def render(text):
        import io

        err = io.StringIO()
        docutils.core.publish_doctree(
            inspect.cleandoc(text),
            settings_overrides={"warning_stream": err, "report_level": 2},
        )
        msgs = [
            l
            for l in err.getvalue().splitlines()
            if "(WARNING" in l or "(ERROR" in l or "(SEVERE" in l
        ]
        # the graphviz directive is a Sphinx extension, unknown to plain docutils
        own = [m for m in msgs if "graphviz" not in m]
        return own

    for rel, name, da, db in doc_changes:
        report["docstrings"].append(
            {
                "file": rel,
                "function": name,
                "pre_lines": len(da.splitlines()),
                "post_lines": len(db.splitlines()),
                "docutils_messages_pre": render(da),
                "docutils_messages_post": render(db),
            }
        )
except ImportError as exc:
    report["docstrings"] = "docutils missing: %s" % exc

json.dump(report, sys.stdout, indent=1)
print()

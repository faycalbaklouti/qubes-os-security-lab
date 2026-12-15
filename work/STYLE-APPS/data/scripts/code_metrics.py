#!/usr/bin/env python3
"""Formatting metrics per repository, measured on the files git tracks.

Writes data/code-metrics.json and data/code-metrics.csv.
"""
import ast
import csv
import io
import json
import os
import re
import statistics
import subprocess
import sys
import tokenize
from collections import Counter

WORK = "/srv/lanes/STYLE-APPS/work"
OUT = "/srv/lanes/STYLE-APPS/out/data"


def files(repo):
    out = subprocess.run(["git", "-C", os.path.join(WORK, repo), "ls-files"],
                         capture_output=True, text=True, check=True).stdout.split()
    return out


def kind(path, head):
    if path.endswith(".py") or head.startswith("#!") and "python" in head.split("\n")[0]:
        return "python"
    if path.endswith((".c", ".h")):
        return "c"
    if path.endswith(".js"):
        return "js"
    if head.startswith("#!") and re.search(r"\b(ba)?sh\b", head.split("\n")[0]):
        return "shell"
    if path.endswith(".sh"):
        return "shell"
    return None


def indent_info(lines):
    tabs = sum(1 for l in lines if l.startswith("\t"))
    spaces = [len(l) - len(l.lstrip(" ")) for l in lines if l.startswith(" ") and l.strip()]
    widths = Counter()
    for s in spaces:
        for w in (8, 4, 2):
            if s % w == 0:
                widths[w] += 1
                break
    return tabs, len(spaces), widths


def py_metrics(src):
    res = Counter()
    try:
        toks = list(tokenize.generate_tokens(io.StringIO(src).readline))
    except (tokenize.TokenError, IndentationError, SyntaxError):
        return res
    for t in toks:
        if t.type == tokenize.STRING:
            s = t.string
            p = re.match(r"^[rbufRBUF]*", s).group(0)
            body = s[len(p):]
            if body.startswith(('"""', "'''")):
                res["str_triple"] += 1
            elif body.startswith('"'):
                res["str_double"] += 1
            elif body.startswith("'"):
                res["str_single"] += 1
            if "f" in p.lower():
                res["fstring"] += 1
    res["percent_fmt"] = len(re.findall(r"['\"]\s*%\s*[\(\w]", src))
    res["dot_format"] = len(re.findall(r"\.format\(", src))
    try:
        tree = ast.parse(src)
    except SyntaxError:
        return res
    for node in ast.walk(tree):
        if isinstance(node, (ast.FunctionDef, ast.AsyncFunctionDef)):
            res["funcs"] += 1
            annotated = node.returns is not None or any(
                a.annotation is not None for a in node.args.args + node.args.kwonlyargs if a.arg not in ("self", "cls"))
            if annotated:
                res["funcs_annotated"] += 1
            if ast.get_docstring(node):
                res["funcs_docstring"] += 1
            if isinstance(node, ast.AsyncFunctionDef):
                res["async_funcs"] += 1
        elif isinstance(node, ast.ClassDef):
            res["classes"] += 1
            if ast.get_docstring(node):
                res["classes_docstring"] += 1
        elif isinstance(node, ast.ExceptHandler):
            res["except"] += 1
            if node.type is None:
                res["except_bare"] += 1
            elif isinstance(node.type, ast.Name) and node.type.id == "Exception":
                res["except_Exception"] += 1
        elif isinstance(node, ast.Raise):
            res["raise"] += 1
        elif isinstance(node, (ast.Import, ast.ImportFrom)):
            res["imports"] += 1
    if ast.get_docstring(tree):
        res["module_docstring"] += 1
    res["logging_calls"] = len(re.findall(r"\b(log|logger|LOGGER|self\.log|logging)\.(debug|info|warning|error|exception|critical)\(", src))
    res["print_calls"] = len(re.findall(r"\bprint\(", src))
    res["untrusted_names"] = len(re.findall(r"\buntrusted_\w+", src))
    return res


def main():
    repos = sys.argv[1:]
    report = {}
    rows = []
    for repo in repos:
        per_kind = {}
        for path in files(repo):
            full = os.path.join(WORK, repo, path)
            if not os.path.isfile(full) or os.path.islink(full):
                continue
            try:
                with open(full, encoding="utf-8") as fh:
                    src = fh.read()
            except (UnicodeDecodeError, OSError):
                continue
            k = kind(path, src[:200])
            if not k:
                continue
            lines = src.split("\n")
            d = per_kind.setdefault(k, {"files": [], "lines": 0, "lens": [], "tabs": 0,
                                        "space_lines": 0, "widths": Counter(), "py": Counter(),
                                        "brace_own_line": 0, "brace_eol": 0, "crlf": 0,
                                        "trailing_ws": 0})
            d["files"].append(path)
            d["lines"] += len(lines)
            d["lens"].extend(len(l.expandtabs(8)) for l in lines if l.strip())
            t, s, w = indent_info(lines)
            d["tabs"] += t
            d["space_lines"] += s
            d["widths"].update(w)
            d["crlf"] += src.count("\r\n")
            d["trailing_ws"] += sum(1 for l in lines if l != l.rstrip())
            if k in ("c", "js"):
                d["brace_own_line"] += sum(1 for l in lines if l.strip() == "{")
                d["brace_eol"] += sum(1 for l in lines if l.rstrip().endswith("{") and l.strip() != "{")
            if k == "python":
                d["py"].update(py_metrics(src))
        rep = {}
        for k, d in per_kind.items():
            lens = d["lens"] or [0]
            rep[k] = {
                "files": len(d["files"]),
                "file_list": d["files"],
                "lines": d["lines"],
                "line_len_p95": sorted(lens)[int(0.95 * (len(lens) - 1))],
                "line_len_max": max(lens),
                "lines_over_79": sum(1 for x in lens if x > 79),
                "lines_over_80": sum(1 for x in lens if x > 80),
                "lines_over_88": sum(1 for x in lens if x > 88),
                "lines_over_100": sum(1 for x in lens if x > 100),
                "tab_indented_lines": d["tabs"],
                "space_indented_lines": d["space_lines"],
                "space_indent_widths": dict(d["widths"]),
                "brace_own_line": d["brace_own_line"],
                "brace_end_of_line": d["brace_eol"],
                "crlf": d["crlf"],
                "trailing_ws_lines": d["trailing_ws"],
                "python": dict(d["py"]) if k == "python" else None,
            }
            rows.append({"repo": repo, "kind": k, **{kk: (json.dumps(v) if isinstance(v, (dict, list)) else v)
                                                       for kk, v in rep[k].items() if kk != "file_list"}})
        report[repo] = rep
    os.makedirs(OUT, exist_ok=True)
    with open(os.path.join(OUT, "code-metrics.json"), "w") as fh:
        json.dump(report, fh, indent=1)
    with open(os.path.join(OUT, "code-metrics.csv"), "w", newline="") as fh:
        keys = sorted({k for r in rows for k in r})
        wr = csv.DictWriter(fh, fieldnames=keys)
        wr.writeheader()
        wr.writerows(rows)
    for repo, rep in report.items():
        for k, v in rep.items():
            vv = {kk: v[kk] for kk in v if kk not in ("file_list",)}
            print(repo, k, json.dumps(vv))


if __name__ == "__main__":
    main()

#!/usr/bin/env python3
# Two-Pass Static Python AST Memory-Safety & Dynamic-Execution Boundary Verifier (v3).

import argparse
import ast
import json
import sys
from pathlib import Path

RAW_MEMORY_MODULES = {"ctypes", "cffi", "_ctypes"}
DYNAMIC_CODE_BUILTINS = {"eval", "exec", "compile", "__import__"}
SHELL_SINKS = {
    ("os", "system"),
    ("os", "popen"),
    ("asyncio", "create_subprocess_shell"),
    ("pty", "spawn"),
    ("subprocess", "getoutput"),
    ("subprocess", "getstatusoutput"),
    ("runpy", "run_path"),
    ("runpy", "run_module"),
}
UNSAFE_DESERIALIZERS = {
    ("pickle", "loads"),
    ("pickle", "load"),
    ("pickle", "Unpickler"),
    ("cPickle", "loads"),
    ("cPickle", "load"),
    ("cPickle", "Unpickler"),
    ("_pickle", "loads"),
    ("_pickle", "load"),
    ("_pickle", "Unpickler"),
    ("marshal", "loads"),
    ("marshal", "load"),
    ("shelve", "open"),
    ("yaml", "unsafe_load"),
    ("yaml", "unsafe_load_all"),
    ("yaml", "full_load"),
    ("yaml", "full_load_all"),
}
WILDCARD_DANGEROUS_MODULES = RAW_MEMORY_MODULES | {
    "os", "subprocess", "pickle", "_pickle", "marshal", "pty", "asyncio", "builtins", "runpy",
}
SAFE_YAML_LOADERS = {"SafeLoader", "CSafeLoader", "BaseLoader", "CBaseLoader"}
DANGEROUS_GETATTR_ATTRS = {"system", "popen", "eval", "exec", "compile", "loads", "load", "Unpickler", "create_subprocess_shell"}
SHELL_BINARIES = {"sh", "/bin/sh", "bash", "/bin/bash", "dash", "/bin/dash", "zsh", "/bin/zsh"}


def _is_safe_yaml_loader(call_node: ast.Call) -> bool:
    for kw in call_node.keywords:
        if kw.arg == "Loader":
            val = kw.value
            if isinstance(val, ast.Name) and val.id in SAFE_YAML_LOADERS:
                return True
            if isinstance(val, ast.Attribute) and val.attr in SAFE_YAML_LOADERS:
                return True
    if len(call_node.args) >= 2:
        val = call_node.args[1]
        if isinstance(val, ast.Name) and val.id in SAFE_YAML_LOADERS:
            return True
        if isinstance(val, ast.Attribute) and val.attr in SAFE_YAML_LOADERS:
            return True
    return False


def _has_explicit_sh_dash_c_with_nonconst(args: list[ast.AST]) -> bool:
    # Check subprocess.run(["sh", "-c", non_const]) or os.execlp("sh", "sh", "-c", non_const)
    if not args:
        return False
    first = args[0]
    elems = list(first.elts) if isinstance(first, (ast.List, ast.Tuple)) else list(args)
    for i, el in enumerate(elems[:-2]):
        if isinstance(el, ast.Constant) and el.value in SHELL_BINARIES:
            nxt = elems[i + 1]
            cmd_arg = elems[i + 2]
            if isinstance(nxt, ast.Constant) and isinstance(nxt.value, str) and nxt.value in ("-c", "-lc"):
                if not isinstance(cmd_arg, ast.Constant):
                    return True
    return False


def scan_python_file(path: Path):
    src = path.read_text(encoding="utf-8", errors="replace")
    tree = ast.parse(src, filename=str(path))
    findings = []
    imported_aliases = {}

    for node in ast.walk(tree):
        if isinstance(node, ast.Import):
            for alias in node.names:
                top = alias.name.split(".")[0]
                bound = alias.asname or alias.name.split(".")[0]
                imported_aliases[bound] = alias.name
                if top in RAW_MEMORY_MODULES:
                    findings.append({
                        "line": node.lineno,
                        "kind": "raw_native_ffi_import",
                        "detail": f"import {alias.name}",
                    })
        elif isinstance(node, ast.ImportFrom):
            full_mod = node.module or ""
            top = full_mod.split(".")[0]
            if top in RAW_MEMORY_MODULES:
                findings.append({
                    "line": node.lineno,
                    "kind": "raw_native_ffi_import",
                    "detail": f"from {full_mod} import ...",
                })
            for alias in node.names:
                if alias.name == "*":
                    if top in WILDCARD_DANGEROUS_MODULES:
                        findings.append({
                            "line": node.lineno,
                            "kind": "wildcard_dangerous_import",
                            "detail": f"from {full_mod} import *",
                        })
                else:
                    bound = alias.asname or alias.name
                    imported_aliases[bound] = f"{full_mod}.{alias.name}" if full_mod else alias.name

    for node in ast.walk(tree):
        if isinstance(node, ast.Subscript) and isinstance(node.value, ast.Name):
            if node.value.id in ("__builtins__", "builtins"):
                findings.append({
                    "line": node.lineno,
                    "kind": "dynamic_code_exec",
                    "detail": f"{node.value.id}[...]",
                })
            continue

        if not isinstance(node, ast.Call):
            continue
        fn = node.func
        base_mod = ""
        func_name = ""

        if isinstance(fn, ast.Name):
            resolved = imported_aliases.get(fn.id, fn.id)
            if "." in resolved:
                parts = resolved.split(".")
                base_mod = parts[0]
                func_name = parts[-1]
            else:
                base_mod = ""
                func_name = resolved
        elif isinstance(fn, ast.Attribute) and isinstance(fn.value, ast.Name):
            resolved_base = imported_aliases.get(fn.value.id, fn.value.id)
            base_mod = resolved_base.split(".")[0]
            func_name = fn.attr
        elif isinstance(fn, ast.Call) and isinstance(fn.func, ast.Name) and fn.func.id == "getattr":
            # Immediate getattr(mod, "system")(...) call
            if len(fn.args) >= 2 and isinstance(fn.args[1], ast.Constant) and fn.args[1].value in DANGEROUS_GETATTR_ATTRS:
                findings.append({
                    "line": node.lineno,
                    "kind": "dynamic_getattr_sink",
                    "detail": f"getattr(..., {fn.args[1].value!r})(...)",
                })
            continue
        else:
            continue

        if func_name == "getattr" and base_mod in ("", "builtins") and len(node.args) >= 2:
            if isinstance(node.args[1], ast.Constant) and node.args[1].value in DANGEROUS_GETATTR_ATTRS:
                findings.append({
                    "line": node.lineno,
                    "kind": "dynamic_getattr_sink",
                    "detail": f"getattr(..., {node.args[1].value!r})",
                })
        elif func_name in DYNAMIC_CODE_BUILTINS and base_mod in ("", "builtins", "__builtin__"):
            findings.append({
                "line": node.lineno,
                "kind": "dynamic_code_exec",
                "detail": f"{(base_mod + '.') if base_mod else ''}{func_name}(...)",
            })
        elif (base_mod, func_name) == ("importlib", "import_module") and node.args:
            arg0 = node.args[0]
            if isinstance(arg0, ast.Constant) and isinstance(arg0.value, str):
                if arg0.value.split(".")[0] in RAW_MEMORY_MODULES:
                    findings.append({
                        "line": node.lineno,
                        "kind": "raw_native_ffi_import",
                        "detail": f"importlib.import_module({arg0.value!r})",
                    })
            else:
                pkg_scoped = (
                    (len(node.args) >= 2 and isinstance(node.args[1], ast.Constant) and isinstance(node.args[1].value, str) and bool(node.args[1].value))
                    or (isinstance(arg0, ast.JoinedStr) and bool(arg0.values) and isinstance(arg0.values[0], ast.Constant) and isinstance(arg0.values[0].value, str) and "." in arg0.values[0].value)
                    or (isinstance(arg0, ast.BinOp) and isinstance(arg0.op, ast.Add) and isinstance(arg0.left, ast.Constant) and isinstance(arg0.left.value, str) and "." in arg0.left.value)
                )
                if not pkg_scoped:
                    findings.append({
                        "line": node.lineno,
                        "kind": "dynamic_import_module",
                        "detail": "importlib.import_module(<unconstrained-non-const>)",
                    })
        elif (base_mod, func_name) in SHELL_SINKS:
            findings.append({
                "line": node.lineno,
                "kind": "shell_command_sink",
                "detail": f"{base_mod}.{func_name}(...)",
            })
        elif base_mod == "os" and (func_name.startswith("exec") or func_name.startswith("spawn") or func_name.startswith("posix_spawn")) and _has_explicit_sh_dash_c_with_nonconst(node.args):
            findings.append({
                "line": node.lineno,
                "kind": "shell_command_sink",
                "detail": f"os.{func_name}('sh', '-c', <non-const>)",
            })
        elif (base_mod, func_name) in UNSAFE_DESERIALIZERS:
            findings.append({
                "line": node.lineno,
                "kind": "unsafe_deserialize",
                "detail": f"{base_mod}.{func_name}(...)",
            })
        elif base_mod == "yaml" and func_name in ("load", "load_all"):
            if not _is_safe_yaml_loader(node):
                findings.append({
                    "line": node.lineno,
                    "kind": "unsafe_deserialize",
                    "detail": f"yaml.{func_name}(...) without SafeLoader",
                })
        elif base_mod == "subprocess":
            if _has_explicit_sh_dash_c_with_nonconst(node.args):
                findings.append({
                    "line": node.lineno,
                    "kind": "shell_command_sink",
                    "detail": f"subprocess.{func_name}(['sh', '-c', <non-const>])",
                })
            for kw in node.keywords:
                if kw.arg == "shell" and not (
                    isinstance(kw.value, ast.Constant) and kw.value.value is False
                ):
                    findings.append({
                        "line": node.lineno,
                        "kind": "subprocess_shell_true",
                        "detail": f"subprocess.{func_name}(..., shell=...)",
                    })
                elif kw.arg is None and isinstance(kw.value, ast.Dict):
                    for dk, dv in zip(kw.value.keys, kw.value.values):
                        if isinstance(dk, ast.Constant) and dk.value == "shell":
                            if not (isinstance(dv, ast.Constant) and dv.value is False):
                                findings.append({
                                    "line": node.lineno,
                                    "kind": "subprocess_shell_true",
                                    "detail": f"subprocess.{func_name}(..., **{{'shell': ...}})",
                                })

    findings.sort(key=lambda item: (item["line"], item["kind"]))
    return {
        "file": str(path),
        "loc": len(src.splitlines()),
        "findings": findings,
        "native_pc_safe": not any(f["kind"] in ("raw_native_ffi_import", "wildcard_dangerous_import") for f in findings),
        "no_dynamic_exec_or_shell": len(findings) == 0,
    }


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("paths", nargs="+")
    ap.add_argument("--assert-clean", action="store_true")
    ap.add_argument("--json", action="store_true")
    args = ap.parse_args()

    reports = []
    for p in args.paths:
        path = Path(p)
        files = sorted(path.rglob("*.py")) if path.is_dir() else [path]
        for f in files:
            reports.append(scan_python_file(f))

    if args.json:
        print(json.dumps(reports, indent=2))
    else:
        for r in reports:
            print(
                f"{r['file']}: loc={r['loc']} native_pc_safe={r['native_pc_safe']} "
                f"findings={len(r['findings'])}"
            )
            for item in r["findings"]:
                print(f"  line {item['line']} [{item['kind']}]: {item['detail']}")

    if args.assert_clean and any(r["findings"] for r in reports):
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(main())

import ast, sys, os, subprocess
repo = sys.argv[1]
SINKS = {"setText", "setHtml", "insertHtml", "append", "setToolTip", "setWhatsThis", "setStatusTip", "setInformativeText",
         "setDetailedText", "showMessage", "warning", "information", "critical", "question", "about", "setWindowTitle",
         "setPlaceholderText", "setTitle", "setSubTitle", "addItem", "setData", "setLabelText", "showText", "setDescription"}
BOX = {"warning", "information", "critical", "question", "about"}
PLAIN_TEXT_ONLY = {"addItem", "setData", "setWindowTitle", "setPlaceholderText", "setTitle", "setSubTitle"}
def literal(n):
    if isinstance(n, ast.Constant):
        return True
    if isinstance(n, ast.Call):
        f = n.func
        name = f.attr if isinstance(f, ast.Attribute) else getattr(f, "id", "")
        if name in ("tr", "translate") and all(literal(a) for a in n.args):
            return True
    if isinstance(n, ast.BinOp) and isinstance(n.op, ast.Add):
        return literal(n.left) and literal(n.right)
    if isinstance(n, ast.JoinedStr):
        return all(isinstance(v, ast.Constant) for v in n.values)
    return False
out = []
for fn in sorted(os.listdir(os.path.join(repo, "qubesmanager"))):
    if not fn.endswith(".py") or fn.startswith("ui_") or fn == "resources.py":
        continue
    path = os.path.join(repo, "qubesmanager", fn)
    src = subprocess.run(["git", "-C", repo, "show", "origin/main:qubesmanager/" + fn], capture_output=True, text=True).stdout
    if not src:
        continue
    lines = src.splitlines()
    tree = ast.parse(src)
    for node in ast.walk(tree):
        if isinstance(node, ast.Call) and isinstance(node.func, ast.Attribute) and node.func.attr in SINKS:
            name = node.func.attr
            if name in PLAIN_TEXT_ONLY:
                continue
            args = node.args[2:] if name in BOX else node.args
            if name == "append":
                recv = ast.unparse(node.func.value)
                if not any(k in recv for k in ("text", "edit", "output", "log", "browser")):
                    continue
            if not args or all(literal(a) for a in args):
                continue
            seg = " ".join(l.strip() for l in lines[node.lineno - 1:node.end_lineno])
            out.append((fn, node.lineno, name, seg[:230]))
for fn, ln, name, seg in sorted(out):
    print(f"{fn}:{ln}: [{name}] {seg}")
print("total", len(out))

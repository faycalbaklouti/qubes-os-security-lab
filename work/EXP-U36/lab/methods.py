import re, sys, ast, hashlib
def methods(path):
    src = open(path).read()
    tree = ast.parse(src)
    out = {}
    for node in ast.walk(tree):
        if isinstance(node, (ast.FunctionDef, ast.AsyncFunctionDef)):
            for dec in node.decorator_list:
                if isinstance(dec, ast.Call) and getattr(dec.func, "attr", "") == "method":
                    name = dec.args[0].value if dec.args and isinstance(dec.args[0], ast.Constant) else None
                    kw = {k.arg: ast.unparse(k.value) for k in dec.keywords}
                    body = ast.unparse(ast.Module(body=node.body, type_ignores=[]))
                    out[name] = (node.name, kw, hashlib.sha1(body.encode()).hexdigest()[:10], node.lineno)
    return out
a = methods(sys.argv[1]); b = methods(sys.argv[2])
print("old", len(a), "new", len(b))
print("ADDED:")
for n in sorted(set(b) - set(a), key=str): print("  ", n, b[n][0], b[n][1], "line", b[n][3])
print("REMOVED:")
for n in sorted(set(a) - set(b), key=str): print("  ", n, a[n][0], a[n][1])
print("CHANGED (decorator kwargs):")
for n in sorted(set(a) & set(b), key=str):
    if a[n][1] != b[n][1]: print("  ", n, a[n][1], "->", b[n][1])
print("CHANGED (body):")
for n in sorted(set(a) & set(b), key=str):
    if a[n][2] != b[n][2]: print("  ", n, b[n][0], "line", b[n][3])


import ast, json, sys, os, glob
L = sys.argv[1]
out = {}
for br in ('main', 'release4.3'):
    base = f"{L}/src/qubes-core-admin@{br}/qubes/api"
    rows = []
    for fn in ('admin.py', 'misc.py', 'internal.py'):
        path = os.path.join(base, fn)
        src = open(path).read()
        tree = ast.parse(src)
        for node in ast.walk(tree):
            if isinstance(node, (ast.FunctionDef, ast.AsyncFunctionDef)):
                for dec in node.decorator_list:
                    if isinstance(dec, ast.Call) and getattr(dec.func, 'attr', getattr(dec.func, 'id', '')) == 'method':
                        args = [ast.unparse(a) for a in dec.args]
                        kw = {k.arg: ast.unparse(k.value) for k in dec.keywords}
                        rows.append({'file': fn, 'line': node.lineno, 'func': node.name, 'args': args, 'kw': kw, 'end': node.end_lineno})
    out[br] = rows
json.dump(out, open(f"{L}/logs/methods.json", 'w'), indent=1)
for br, rows in out.items():
    print(br, len(rows))
    for r in rows:
        print(f"  {r['file']}:{r['line']}-{r['end']} {r['func']} {' '.join(r['args'])} {r['kw']}")


import ast, os, re, sys, json, collections
root = sys.argv[1]
pkgs = sys.argv[2].split(',')
test_dirs = sys.argv[3].split(',') if len(sys.argv) > 3 else []
res = collections.Counter()
files = []
for pkg in pkgs:
    for dp, dn, fn in os.walk(os.path.join(root, pkg)):
        for f in fn:
            if f.endswith('.py'):
                files.append(os.path.join(dp, f))
def is_test(p):
    rel = os.path.relpath(p, root)
    return any(rel.startswith(t) for t in test_dirs) or '/tests/' in rel or os.path.basename(rel).startswith('test')
for p in files:
    src = open(p, encoding='utf-8', errors='replace').read()
    t = 'test' if is_test(p) else 'code'
    res[t+'_files'] += 1
    res[t+'_lines'] += src.count('\n')
    if re.match(r'#.*\n# The Qubes OS Project', src) or 'The Qubes OS Project' in src[:400]:
        res[t+'_qubes_header'] += 1
    if 'GNU Lesser General Public' in src[:2000] or 'GNU General Public' in src[:2000]:
        res[t+'_gpl_header'] += 1
    if 'SPDX-License-Identifier' in src[:2000]:
        res[t+'_spdx'] += 1
    try:
        tree = ast.parse(src)
    except SyntaxError:
        res[t+'_syntaxerr'] += 1
        continue
    for node in ast.walk(tree):
        if isinstance(node, (ast.FunctionDef, ast.AsyncFunctionDef)):
            res[t+'_funcs'] += 1
            ann = node.returns is not None or any(a.annotation is not None for a in node.args.args + node.args.kwonlyargs if a.arg not in ('self','cls'))
            if ann: res[t+'_funcs_annotated'] += 1
            if isinstance(node, ast.AsyncFunctionDef): res[t+'_async_funcs'] += 1
            ds = ast.get_docstring(node)
            if ds:
                res[t+'_funcs_docstring'] += 1
                if ':param' in ds or ':return' in ds or ':raises' in ds: res[t+'_doc_rest_fields'] += 1
                if re.search(r'^\s*(Args|Returns|Raises):', ds, re.M): res[t+'_doc_google'] += 1
        elif isinstance(node, ast.JoinedStr):
            res[t+'_fstring'] += 1
        elif isinstance(node, ast.Call) and isinstance(node.func, ast.Attribute) and node.func.attr == 'format' and isinstance(node.func.value, ast.Constant) and isinstance(node.func.value.value, str):
            res[t+'_dotformat'] += 1
        elif isinstance(node, ast.BinOp) and isinstance(node.op, ast.Mod) and isinstance(node.left, ast.Constant) and isinstance(node.left.value, str):
            res[t+'_percentformat'] += 1
        elif isinstance(node, ast.Raise) and node.exc is not None:
            e = node.exc
            name = None
            if isinstance(e, ast.Call): e = e.func
            if isinstance(e, ast.Attribute): name = (e.value.id + '.' if isinstance(e.value, ast.Name) else '') + e.attr
            elif isinstance(e, ast.Name): name = e.id
            if name:
                if name.startswith('qubes.exc.') or name.startswith('exc.') or name in ('ProtocolError','PermissionDenied') or name.startswith('Qubes'):
                    res[t+'_raise_qubes_exc'] += 1
                elif name in ('ValueError','TypeError','KeyError','RuntimeError','AssertionError','NotImplementedError','OSError','AttributeError','PermissionError'):
                    res[t+'_raise_builtin'] += 1
                    res[t+'_raise_builtin_'+name] += 1
                else:
                    res[t+'_raise_other'] += 1
        elif isinstance(node, ast.ExceptHandler):
            if node.type is None: res[t+'_bare_except'] += 1
            elif isinstance(node.type, ast.Name) and node.type.id == 'Exception': res[t+'_except_Exception'] += 1
            else: res[t+'_except_specific'] += 1
    import tokenize, io
    try:
        for tok in tokenize.generate_tokens(io.StringIO(src).readline):
            if tok.type == tokenize.STRING:
                s = tok.string.lstrip('rbuRBUfF')
                if s.startswith('"""') or s.startswith("'''"): res[t+'_str_triple'] += 1
                elif s.startswith('"'): res[t+'_str_double'] += 1
                elif s.startswith("'"): res[t+'_str_single'] += 1
    except Exception:
        pass
    for line in src.split('\n'):
        if len(line) > 80: res[t+'_lines_over80'] += 1
        if len(line) > 88: res[t+'_lines_over88'] += 1
        if 'pylint: disable' in line: res[t+'_pylint_disable'] += 1
        if 'type: ignore' in line: res[t+'_type_ignore'] += 1
        if re.search(r'\blogging\.getLogger\(', line): res[t+'_getLogger'] += 1
        if re.search(r'\.log\.(debug|info|warning|error|exception|critical)\(', line): res[t+'_selflog_calls'] += 1
        if re.search(r'\bprint\(', line): res[t+'_print'] += 1
        if 'untrusted_' in line: res[t+'_untrusted_mentions'] += 1
print(json.dumps(dict(sorted(res.items())), indent=0))

import pathlib, ast

for rel in ["r44", "r43"]:
    base = pathlib.Path(f"<lanes>/qubeswave/trees/{rel}/qubes-core-admin")
    cf = (base / "qubes/ext/core_features.py").read_text()
    qv = (base / "qubes/vm/qubesvm.py").read_text()
    has_bm_du = 'boot-mode.default-user.' in cf
    cf_lines = cf.splitlines()
    qv_lines = qv.splitlines()
    tree = ast.parse(qv)
    rs_has_dd = None
    run_has_dd = None
    for node in ast.walk(tree):
        if isinstance(node, (ast.FunctionDef, ast.AsyncFunctionDef)) and node.name in ("run_service", "run", "start_qrexec_daemon", "get_default_user"):
            seg = "\n".join(qv_lines[node.lineno-1:node.end_lineno])
            if node.name == "run_service":
                rs_has_dd = '"--"' in seg or "'--'" in seg
            elif node.name == "run":
                run_has_dd = '"--"' in seg or "'--'" in seg
            print(f"[{rel}] qubesvm.py:{node.lineno}-{node.end_lineno} {node.name}: has_dashdash={'--' in seg}")
    print(f"[{rel}] core_features handles boot-mode.default-user without username validation: {has_bm_du}, run_service_dd={rs_has_dd}, run_dd={run_has_dd}")

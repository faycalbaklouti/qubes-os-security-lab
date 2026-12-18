import ast, subprocess, sys
ref, path = sys.argv[1], sys.argv[2]
names = set(sys.argv[3].split(","))
src = subprocess.run(["git", "show", f"{ref}:{path}"], capture_output=True, text=True, check=True).stdout
tree = ast.parse(src)
lines = src.splitlines()
for node in ast.walk(tree):
    if isinstance(node, (ast.FunctionDef, ast.AsyncFunctionDef)) and node.name in names:
        start = min([d.lineno for d in node.decorator_list] + [node.lineno])
        print(f"##### {ref} {path}:{start} {node.name}")
        print("\n".join(lines[start-1:node.end_lineno]))

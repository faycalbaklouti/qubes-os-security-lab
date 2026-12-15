import ast, subprocess, sys
repo = sys.argv[1]
def src(rev, path):
    return subprocess.run(["git", "show", f"{rev}:{path}"], cwd=repo, check=True, capture_output=True, text=True).stdout
def dump(rev, path):
    return ast.dump(ast.parse(src(rev, path)))
for a, b, path in [tuple(x.split(",")) for x in sys.argv[2:]]:
    same = dump(a, path) == dump(b, path)
    print(f"{path}: ast.dump at {a[:8]} {'==' if same else '!='} ast.dump at {b[:8]}")

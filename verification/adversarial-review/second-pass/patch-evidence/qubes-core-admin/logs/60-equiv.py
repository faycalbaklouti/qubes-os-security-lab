
"""Scratch check (not committed): the pylint/black follow-up changes no behaviour.
old = ed305ab (previous tip), new = fix/security-hardening (new tip)."""
import ast, copy, itertools, subprocess, sys, types

REPO = "/srv/qubes-lab/repos/qubes-core-admin"
OLD, NEW = "ed305ab", "fix/security-hardening"

def src(rev, path):
    return subprocess.run(["git", "-C", REPO, "show", f"{rev}:{path}"], check=True,
                          capture_output=True, text=True).stdout

def dump(tree):
    return ast.dump(tree, include_attributes=False)

ok = True
print("== 1. AST identical (formatting-only files)")
for path in ["qubes/__init__.py", "qubes/api/misc.py", "qubes/backup.py",
             "qubes/ext/audio.py", "qubes/ext/gui.py",
             "qubes/tests/test_security_hardening.py",
             "qubes/tests/test_cross_software_hardening.py"]:
    same = dump(ast.parse(src(OLD, path))) == dump(ast.parse(src(NEW, path)))
    ok &= same
    print(f"  {path}: {'AST identical' if same else 'AST DIFFERS'}")

print("== 2. relay.py: only the position of the _TAG_ALLOWED assignment moved")
o, n = ast.parse(src(OLD, "qubes/ext/relay.py")), ast.parse(src(NEW, "qubes/ext/relay.py"))
od, nd = [dump(s) for s in o.body], [dump(s) for s in n.body]
moved = sorted(od) == sorted(nd)
assign_new = [i for i, s in enumerate(n.body) if isinstance(s, ast.Assign)]
imports_new = [i for i, s in enumerate(n.body) if isinstance(s, (ast.Import, ast.ImportFrom))]
after_imports = all(i > max(imports_new) for i in assign_new)
uses_remotevm = "remotevm" in ast.dump(n.body[assign_new[0]])
ok &= moved and after_imports and not uses_remotevm
print(f"  same top-level statements (as a multiset): {moved}; assignment now after all imports: {after_imports}; assignment uses qubes.vm.remotevm: {uses_remotevm}")

print("== 3. block.py: only _resolve_device_id -> resolve_device_id and its new docstring")
o, n = ast.parse(src(OLD, "qubes/ext/block.py")), ast.parse(src(NEW, "qubes/ext/block.py"))
class Rename(ast.NodeTransformer):
    def visit_FunctionDef(self, node):
        if node.name == "_resolve_device_id":
            node.name = "resolve_device_id"
        self.generic_visit(node); return node
    def visit_Attribute(self, node):
        if node.attr == "_resolve_device_id":
            node.attr = "resolve_device_id"
        self.generic_visit(node); return node
o = Rename().visit(o)
class DropDoc(ast.NodeTransformer):
    def visit_FunctionDef(self, node):
        if node.name == "resolve_device_id" and isinstance(node.body[0], ast.Expr) \
                and isinstance(node.body[0].value, ast.Constant):
            node.body = node.body[1:]
        self.generic_visit(node); return node
n = DropDoc().visit(n)
same = dump(o) == dump(n)
ok &= same
print(f"  AST identical after the rename and without the docstring: {same}")

print("== 4. dispvm.py: get_preload_max AST identical; is_preload_outdated differential test")
def fn(rev, name):
    tree = ast.parse(src(rev, "qubes/vm/dispvm.py"))
    for node in ast.walk(tree):
        if isinstance(node, (ast.FunctionDef,)) and node.name == name:
            return node
o_gpm, n_gpm = fn(OLD, "get_preload_max"), fn(NEW, "get_preload_max")
same = dump(o_gpm) == dump(n_gpm); ok &= same
print(f"  get_preload_max AST identical: {same}")

text_old, text_new = src(OLD, "qubes/vm/dispvm.py"), src(NEW, "qubes/vm/dispvm.py")
def compile_fn(text):
    tree = ast.parse(text)
    node = next(n for n in ast.walk(tree) if isinstance(n, ast.FunctionDef) and n.name == "is_preload_outdated")
    node = copy.deepcopy(node); node.decorator_list = []; node.returns = None
    node.args.args[0].annotation = None
    mod = ast.Module(body=[node], type_ignores=[])
    ns = {}
    log = []
    qubes_stub = types.SimpleNamespace(vm=types.SimpleNamespace(qubesvm=types.SimpleNamespace(
        get_active_template=lambda vm: (log.append(("get_active_template",)), vm._appvm)[1])))
    ns.update(qubes=qubes_stub, PRELOAD_OUTDATED_IGNORED_PROPERTIES={"ignored_prop"})
    exec(compile(ast.fix_missing_locations(mod), "<fn>", "exec"), ns)
    return ns["is_preload_outdated"], log

f_old, log_old = compile_fn(text_old)
f_new, log_new = compile_fn(text_new)

class Vol:
    def __init__(self, name, size, outdated, log):
        self.name, self.size, self._outdated, self._log = name, size, outdated, log
    def is_outdated(self):
        self._log.append(("is_outdated", self.name)); return self._outdated
class Features(dict):
    def __init__(self, d, log): super().__init__(d); self._log = log
    def get(self, k, d=None):
        self._log.append(("features.get", k)); return super().get(k, d)
class Obj:  # self (disposable) or appvm (template), firewall attribute optional
    pass

def build(case, log):
    (is_preload, size_diff, eph_mismatch, outd, fw, tags, props) = case
    tpl, dvm = Obj(), Obj()
    tpl.volumes = {"private": types.SimpleNamespace(size=10)}
    tpl.features = Features({"ephemeral-storage": "1"} if eph_mismatch else {}, log)
    dvm.is_preload = is_preload
    dvm.has_ephemeral_storage = False
    dvm.volumes = {"root": Vol("root", 10, outd[0], log),
                   "private": Vol("private", 11 if size_diff else 10, outd[1], log),
                   "volatile": Vol("volatile", 10, outd[2], log)}
    self_has, tpl_has, fw_equal = fw
    if self_has: dvm.firewall = types.SimpleNamespace(rules=["a"])
    if tpl_has: tpl.firewall = types.SimpleNamespace(rules=["a"] if fw_equal else ["b"])
    dvm.tags = {"created-by-dom0", "x"}
    tpl.tags = {"x"} if tags == "equal" else ({"x", "y"} if tags == "differ" else {"x", "guivm-gui"})
    for o_, name in ((dvm, "self"), (tpl, "appvm")):
        o_.prop_a, o_.ignored_prop = 1, (1 if name == "self" else 2)
    if props == "differ": tpl.prop_a = 2
    if props == "ignored-only": pass  # ignored_prop already differs
    if props == "equal": tpl.ignored_prop = 1
    def pd(who):
        return lambda: (log.append(("property_dict", who)), {"prop_a": None, "ignored_prop": None})[1]
    dvm.property_dict, tpl.property_dict = pd("self"), pd("appvm")
    dvm._appvm = tpl
    return dvm

space = list(itertools.product([True, False], [False, True], [False, True],
                               list(itertools.product([False, True], repeat=3)),
                               list(itertools.product([False, True], repeat=3)),
                               ["equal", "differ", "ignored-only"],
                               ["equal", "differ", "ignored-only"]))
mismatch = 0
for case in space:
    log_old.clear(); log_new.clear()
    r_old = f_old(build(case, log_old)); r_new = f_new(build(case, log_new))
    if r_old != r_new or log_old != log_new:
        mismatch += 1
        if mismatch <= 5: print("  MISMATCH", case, r_old, r_new, log_old, log_new)
ok &= mismatch == 0
print(f"  is_preload_outdated: {len(space)} input combinations, results and call sequences identical in all: {mismatch == 0} (mismatches: {mismatch})")
outcomes = {}
for case in space:
    log_new.clear(); r = f_new(build(case, log_new)); outcomes[tuple(sorted(r))] = outcomes.get(tuple(sorted(r)), 0) + 1
print("  outcome coverage (new):", outcomes)
print("RESULT:", "BEHAVIOUR UNCHANGED" if ok else "DIFFERENCE FOUND")
sys.exit(0 if ok else 1)


#!/usr/bin/env python3
"""Run qubes-core-admin's own unit tests in the CI-derived container on: base, tip, our PR heads and the
PR-merged-into-tip trees; plus two scratch checks at tip. aws2 only; writes logs/tests/*.log and logs/tests.json."""
import concurrent.futures, json, os, re, subprocess, sys
W = "/srv/qubes-lab/runs/UPSTREAM-DELTA-REVIEW-20261214"
IMG = "localhost/udr-core-admin-ci:latest"
REPO = W + "/repos/qubes-core-admin"
OUT = W + "/logs/tests"
os.makedirs(OUT, exist_ok=True)
BASE, TIP = "d6f47cb426bf", "e4f81ba169bc"
BASESET = ["qubes/tests/vm", "qubes/tests/app.py", "qubes/tests/api_admin.py", "qubes/tests/ext_admin.py", "qubes/tests/qmemman.py"]
def git(*a):
    return subprocess.run(["git", "-C", REPO] + list(a), capture_output=True, text=True)
def export(name, treeish):
    d = "%s/wt/%s" % (W, name)
    if os.path.isdir(d):
        return d
    os.makedirs(d)
    p1 = subprocess.Popen(["git", "-C", REPO, "archive", treeish], stdout=subprocess.PIPE)
    subprocess.check_call(["tar", "-x", "-C", d], stdin=p1.stdout)
    p1.wait()
    return d
def exists(treeish, path):
    return git("cat-file", "-e", "%s:%s" % (treeish, path)).returncode == 0
jobs = []
jobs.append(("base", BASE, BASESET, False))
jobs.append(("tip", TIP, BASESET, False))
jobs.append(("scratch-tip", TIP, ["/scratch/scratch_reboot_path.py", "/scratch/scratch_qmemman_save.py"], True))
mc = json.load(open(W + "/logs/mergecheck.json"))
tipfiles = set()
for r in mc:
    if r["repo"] != "qubes-core-admin" or r["base"] != "main" or r["conflict_new"]:
        continue
    n = r["pr"]
    head = "refs/remotes/pr/%d" % n
    files = git("diff", "--name-only", r["merge_base"], head).stdout.split()
    tests = sorted(f for f in files if f.startswith("qubes/tests/") and f.endswith(".py") and not f.endswith("__init__.py"))
    if not tests:
        continue
    jobs.append(("pr%d-head" % n, head, tests, False))
    jobs.append(("pr%d-merged" % n, r["merged_tree"], tests, False))
    for t in tests:
        if exists(TIP, t):
            tipfiles.add(t)
# tip results for every test file a PR touches (to tell pre-existing failures apart)
extra = sorted(t for t in tipfiles if not any(t == b or t.startswith(b + "/") for b in BASESET))
if extra:
    jobs.append(("tip-extra", TIP, extra, False))
def run(job):
    name, treeish, files, scratch = job
    d = export(name.replace("scratch-tip", "tip").replace("tip-extra", "tip"), treeish)
    log = "%s/%s.log" % (OUT, name)
    inner = ("cp -a /src ~/src && cd ~/src && python3 setup.py -q egg_info --egg-base test-packages >/dev/null 2>&1; echo egg_info_exit=$?; "
             "export PYTHONPATH=test-packages:/qrexec-src QUBES_TEST=1; "
             "python3 -m pytest %s -p no:cacheprovider -rfE --tb=short %s; echo PYTEST_EXIT=$?") % ("-s -v" if scratch else "-q", " ".join(files))
    cmd = ["podman", "run", "--rm", "--network=none", "-v", d + ":/src:ro", "-v", W + "/repos/qubes-core-qrexec:/qrexec-src:ro",
           "-v", W + "/scripts/scratch:/scratch:ro", IMG, "bash", "-c", inner]
    with open(log, "w") as f:
        f.write("## tree=%s (%s) files=%s\n## image=%s\n" % (treeish, name, " ".join(files), IMG))
        f.flush()
        try:
            rc = subprocess.run(cmd, stdout=f, stderr=subprocess.STDOUT, timeout=2400).returncode
        except subprocess.TimeoutExpired:
            rc = 124
    txt = open(log, errors="replace").read()
    m = re.findall(r"^(?:=+ )?(.*(?:passed|failed|error)[^\n]* in [0-9.]+s[^\n]*)$", txt, re.M)
    failed = sorted(set(re.findall(r"^(?:FAILED|ERROR) (\S+)", txt, re.M)))
    ex = re.findall(r"PYTEST_EXIT=(\d+)", txt)
    return {"job": name, "tree": treeish, "files": files, "rc": rc, "pytest_exit": ex[-1] if ex else None, "summary": m[-1].strip("= ") if m else None, "failed": failed}
with concurrent.futures.ThreadPoolExecutor(max_workers=8) as ex:
    results = list(ex.map(run, jobs))
json.dump(results, open(W + "/logs/tests.json", "w"), indent=1)
for r in results:
    print("%-16s exit=%s %s%s" % (r["job"], r["pytest_exit"], r["summary"], (" FAILED: " + ", ".join(r["failed"][:12])) if r["failed"] else ""))
print("TESTS-DONE")

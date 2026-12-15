import importlib.util, io, os, stat, sys, tempfile, zipfile, json
mod_path, case = sys.argv[1], sys.argv[2]
W = tempfile.mkdtemp(); DB = os.path.join(W, "db"); os.mkdir(DB); open(os.path.join(DB, "state"), "w").write("s\n")
buf = io.BytesIO()
with zipfile.ZipFile(buf, "w") as z:
    if case == "benign":
        z.writestr("repo/key.pub", "K\n"); z.writestr("repo/vm/fc44/repodata/repomd.xml", "<x/>\n")
    else:
        zi = zipfile.ZipInfo("repo"); zi.create_system = 3; zi.external_attr = (stat.S_IFLNK | 0o777) << 16; z.writestr(zi, DB)
class R:
    def __init__(s, d=None, b=b""): s.d, s.b = d, b
    def json(s): return s.d
    def raise_for_status(s): pass
    def iter_content(s, chunk_size): yield s.b
    def __enter__(s): return s
    def __exit__(s, *a): pass
def get(url, **kw):
    if url.endswith("/api/v4/job"): return R({"web_url": "https://gitlab.com/QubesOS/qubes-continuous-integration/-/jobs/1", "ref": "main", "name": "publish:openqa", "pipeline": {"project_id": 1, "id": 2}})
    if url.endswith("/variables"): return R([])
    if url.endswith("/artifacts/download"): return R(b=buf.getvalue())
    raise AssertionError(url)
spec = importlib.util.spec_from_file_location("gitlab_api", mod_path); m = importlib.util.module_from_spec(spec); spec.loader.exec_module(m)
m.requests.get = get; m.TARGET_REPO_DIR = os.path.join(W, "repo"); os.mkdir(m.TARGET_REPO_DIR)
posted = []; m.subprocess.check_call = lambda cmd, **kw: posted.append(cmd)
with m.app.test_request_context("/api/run_test", method="POST", json={"PULL_REQUESTS": "https://github.com/QubesOS/qubes-x/pull/1/commits/" + "a"*40, "REPO_JOB": "https://gitlab.com/QubesOS/qubes-continuous-integration/-/jobs/3"}, headers={"JOB-TOKEN": "t"}):
    resp = m.run_test()
pub = sorted(e for b in os.listdir(m.TARGET_REPO_DIR) for e in os.listdir(os.path.join(m.TARGET_REPO_DIR, b)))
print(json.dumps({"module": os.path.basename(mod_path), "path": "run_test", "case": case, "status": resp.status_code, "jobs_posted": len(posted), "published": pub, "internal_after": os.listdir(DB)}))

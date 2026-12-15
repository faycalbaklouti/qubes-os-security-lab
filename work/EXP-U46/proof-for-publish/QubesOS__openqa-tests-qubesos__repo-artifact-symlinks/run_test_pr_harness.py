#!/usr/bin/python3
# Drives the real run_test_pr() of a given gitlab_api.py; GitHub/GitLab HTTP
# and openqa-cli are mocked, the artifact ZIP is served from memory.
import importlib.util, io, os, stat, subprocess, sys, tempfile, zipfile, json
mod_path, case = sys.argv[1], sys.argv[2]
W = tempfile.mkdtemp()
SECRET = os.path.join(W, "etc_default_gitlab-api"); open(SECRET, "w").write("GITLAB_API_KEY=glpat-FAKE-SECRET\n")
DB = os.path.join(W, "db"); os.mkdir(DB); open(os.path.join(DB, "api-command-x"), "w").write("state\n")

def symlink(z, name, target):
    zi = zipfile.ZipInfo(name); zi.create_system = 3; zi.external_attr = (stat.S_IFLNK | 0o777) << 16
    z.writestr(zi, target)
buf = io.BytesIO()
with zipfile.ZipFile(buf, "w") as z:
    if case == "benign":
        z.writestr("repo/key.pub", "PUBKEY\n"); z.writestr("repo/host/repodata/repomd.xml", "<x/>\n")
    elif case == "file-symlink":
        z.writestr("repo/key.pub", "PUBKEY\n"); symlink(z, "repo/leak.txt", SECRET)
    elif case == "dir-symlink":
        symlink(z, "repo", DB)
ZIP = buf.getvalue()

class R:
    def __init__(s, data=None, body=b""): s._d, s._b, s.status_code = data, body, 200
    def json(s): return s._d
    def raise_for_status(s): pass
    def iter_content(s, chunk_size): yield s._b
    def __enter__(s): return s
    def __exit__(s, *a): pass
def fake_get(url, **kw):
    table = {
        "https://api.github.com/repos/QubesOS/qubes-x/issues/1": {"pull_request": {"url": "https://api.github.com/repos/QubesOS/qubes-x/pulls/1"}},
        "https://api.github.com/repos/QubesOS/qubes-x/pulls/1": {"head": {"sha": "a"*40}, "_links": {"statuses": {"href": "https://api.github.com/st"}},
                                                                "base": {"repo": {"name": "qubes-x", "full_name": "QubesOS/qubes-x"}, "ref": "main"}},
        "https://api.github.com/st": [{"context": "continuous-integration/pullrequest", "target_url": "https://gitlab.com/QubesOS/qubes-x/-/pipelines/7"}],
        "https://gitlab.com/api/v4/projects/QubesOS%2Fqubes-x/pipelines/7/jobs": [{"name": "devel:publish:repo", "status": "success", "web_url": "https://gitlab.com/QubesOS/qubes-x/-/jobs/9"}],
    }
    if url.endswith("/artifacts/download"): return R(body=ZIP)
    return R(table[url])

spec = importlib.util.spec_from_file_location("gitlab_api", mod_path); m = importlib.util.module_from_spec(spec); spec.loader.exec_module(m)
m.requests.get = fake_get
m.TARGET_REPO_DIR = os.path.join(W, "factory_repo"); os.mkdir(m.TARGET_REPO_DIR)
calls = []
real_cc = subprocess.check_call
m.subprocess.check_call = lambda cmd, **kw: calls.append(cmd) if cmd[0] == "openqa-cli" else real_cc(cmd, **kw)
resp = m.run_test_pr({"body": "openQArun", "issue_url": "https://api.github.com/repos/QubesOS/qubes-x/issues/1"})
published = []
for b in os.listdir(m.TARGET_REPO_DIR):
    for e in os.listdir(os.path.join(m.TARGET_REPO_DIR, b)):
        p = os.path.join(m.TARGET_REPO_DIR, b, e)
        published.append(e + (" -> " + os.readlink(p) if os.path.islink(p) else ""))
leak = any("FAKE-SECRET" in open(os.path.join(m.TARGET_REPO_DIR, b, e)).read()
           for b in os.listdir(m.TARGET_REPO_DIR) for e in os.listdir(os.path.join(m.TARGET_REPO_DIR, b))
           if os.path.isfile(os.path.join(m.TARGET_REPO_DIR, b, e)))
print(json.dumps({"module": os.path.basename(mod_path), "case": case, "http_status": resp.status_code,
                  "body": resp.get_data(as_text=True), "openqa_jobs_posted": len(calls),
                  "published": sorted(published), "secret_readable_via_published": leak,
                  "internal_db_after": sorted(os.listdir(DB))}))

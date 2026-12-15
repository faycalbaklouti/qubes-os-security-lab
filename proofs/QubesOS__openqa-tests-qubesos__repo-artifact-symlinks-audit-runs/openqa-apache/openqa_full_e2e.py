import http.server, importlib.util, io, json, os, shutil, socketserver, stat, sys, threading, urllib.request, zipfile

mod_path = sys.argv[1]
mode = sys.argv[2]
endpoint = sys.argv[3]

def mk_symlink(z, name, target):
    zi = zipfile.ZipInfo(name)
    zi.create_system = 3
    zi.external_attr = (stat.S_IFLNK | 0o777) << 16
    z.writestr(zi, target)

def mk_reg(z, name, data):
    zi = zipfile.ZipInfo(name)
    zi.create_system = 3
    zi.external_attr = (stat.S_IFREG | 0o644) << 16
    z.writestr(zi, data)

def make_zip(case):
    if case == "real-core-admin":
        return open("/tmp/core-admin-18945262303.zip", "rb").read()
    if case == "real-core-qrexec":
        return open("/tmp/core-qrexec-18935130851.zip", "rb").read()
    buf = io.BytesIO()
    with zipfile.ZipFile(buf, "w") as z:
        if case == "file-symlink":
            mk_reg(z, "repo/key.pub", "TESTKEY\n")
            mk_symlink(z, "repo/leak_ini.txt", "/etc/openqa/openqa.ini")
            mk_symlink(z, "repo/leak_db.txt", "/etc/openqa/database.ini")
        elif case == "rel-escape-via-repo":
            mk_reg(z, "repo/key.pub", "TESTKEY\n")
            mk_symlink(z, "repo/a/link", "../../repo/key.pub")
        elif case == "rel-escape-parent":
            mk_reg(z, "repo/key.pub", "TESTKEY\n")
            mk_symlink(z, "repo/escape.txt", "../../../../etc/openqa/database.ini")
        elif case == "dir-symlink-db":
            mk_symlink(z, "repo", "/var/lib/openqa/db")
        elif case == "dir-symlink-config":
            mk_symlink(z, "repo", "/var/lib/openqa/.config/openqa")
        elif case == "dir-symlink-api":
            mk_symlink(z, "repo", "/var/lib/openqa/tests/qubesos/api")
        elif case == "in-tree-dir-symlink":
            mk_reg(z, "repo/host/repomd.xml", "<x/>\n")
            mk_symlink(z, "repo/sub", "host")
        elif case == "chained-symlink":
            mk_reg(z, "repo/key.pub", "TESTKEY\n")
            mk_symlink(z, "repo/b", "key.pub")
            mk_symlink(z, "repo/a", "b")
        elif case == "unzip-error-leftover":
            mk_symlink(z, "leak_db.txt", "/etc/openqa/database.ini")
            mk_reg(z, "leak_db.txt/trigger_rc2", "x")
        elif case == "zipslip":
            mk_reg(z, "repo/key.pub", "TESTKEY\n")
            mk_reg(z, "../escaped.txt", "SLIP\n")
        elif case == "missing-repo-dir":
            mk_reg(z, "other/file.txt", "NO_REPO\n")
    return buf.getvalue()

CURRENT_ZIP = b""

class FakeExternalAPI(http.server.BaseHTTPRequestHandler):
    def log_message(self, fmt, *args):
        pass
    def do_GET(self):
        base = f"http://127.0.0.1:{self.server.server_address[1]}"
        if self.path.endswith("/artifacts/download"):
            self.send_response(200)
            self.send_header("Content-Type", "application/zip")
            self.end_headers()
            self.wfile.write(CURRENT_ZIP)
            return
        routes = {
            "/repos/QubesOS/qubes-core-admin/issues/1": {"pull_request": {"url": f"{base}/repos/QubesOS/qubes-core-admin/pulls/1"}},
            "/repos/QubesOS/qubes-core-admin/pulls/1": {
                "head": {"sha": "a" * 40},
                "_links": {"statuses": {"href": f"{base}/statuses/1"}},
                "base": {"repo": {"name": "qubes-core-admin", "full_name": "QubesOS/qubes-core-admin"}, "ref": "main"},
            },
            "/statuses/1": [{"context": "continuous-integration/pullrequest", "target_url": "https://gitlab.com/QubesOS/qubes-core-admin/-/pipelines/77"}],
            "/api/v4/projects/QubesOS%2Fqubes-core-admin/pipelines/77/jobs": [
                {"name": "devel:publish:repo", "status": "success", "web_url": f"{base}/QubesOS/qubes-core-admin/-/jobs/99"}
            ],
            "/api/v4/job": {
                "web_url": "https://gitlab.com/QubesOS/qubes-continuous-integration/-/jobs/1",
                "ref": "main",
                "name": "publish:openqa",
                "pipeline": {"project_id": 22463399, "id": 55},
            },
            "/api/v4/projects/22463399/pipelines/55/variables": [],
        }
        if self.path in routes:
            body = json.dumps(routes[self.path]).encode()
            self.send_response(200)
            self.send_header("Content-Type", "application/json")
            self.end_headers()
            self.wfile.write(body)
        else:
            self.send_response(404)
            self.end_headers()

srv = socketserver.TCPServer(("127.0.0.1", 0), FakeExternalAPI)
port = srv.server_address[1]
t = threading.Thread(target=srv.serve_forever, daemon=True)
t.start()

spec = importlib.util.spec_from_file_location("gitlab_api", mod_path)
m = importlib.util.module_from_spec(spec)
spec.loader.exec_module(m)
m.GITLAB_API = f"http://127.0.0.1:{port}/api/v4"
m.GITHUB_API = f"http://127.0.0.1:{port}"

def http_get(url, max_len=120):
    try:
        with urllib.request.urlopen(url, timeout=5) as r:
            data = r.read().decode("utf-8", "replace")
            return r.status, (data[:max_len] if max_len else data)
    except urllib.error.HTTPError as e:
        return e.code, e.read().decode("utf-8", "replace")[:80]
    except Exception as e:
        return -1, str(e)

def count_openqa_jobs():
    st, body = http_get("http://127.0.0.1/api/v1/jobs", max_len=0)
    if st != 200:
        return -1
    return len(json.loads(body).get("jobs", []))

def reset_state():
    for d in os.listdir("/var/lib/openqa/factory/repo"):
        p = os.path.join("/var/lib/openqa/factory/repo", d)
        if os.path.isdir(p) and not os.path.islink(p):
            shutil.rmtree(p)
        else:
            os.unlink(p)
    for f in os.listdir("/var/lib/openqa/db"):
        p = os.path.join("/var/lib/openqa/db", f)
        if os.path.isfile(p) or os.path.islink(p):
            os.unlink(p)
    with open("/var/lib/openqa/db/api-command-deadbeef", "w") as fh:
        fh.write(json.dumps({"repo": "QubesOS/qubes-core-admin", "comment": {"body": "openQArun"}}))
    os.chmod("/var/lib/openqa/db/api-command-deadbeef", 0o644)
    os.makedirs("/var/lib/openqa/.config/openqa", exist_ok=True)
    with open("/var/lib/openqa/.config/openqa/client.conf", "w") as fh:
        fh.write("[localhost]\nkey = 1122334455667788\nsecret = AABBCCDDEEFF0011\n")
    os.chmod("/var/lib/openqa/.config/openqa/client.conf", 0o640)
    os.makedirs("/var/lib/openqa/tests/qubesos/api", exist_ok=True)
    with open("/var/lib/openqa/tests/qubesos/api/sentinel_api.py", "w") as fh:
        fh.write("API_CODE_SENTINEL = True\n")
    os.chmod("/var/lib/openqa/tests/qubesos/api/sentinel_api.py", 0o644)

if endpoint == "run_test_pr":
    cases = [
        "real-core-admin",
        "real-core-qrexec",
        "file-symlink",
        "rel-escape-via-repo",
        "rel-escape-parent",
        "dir-symlink-db",
        "dir-symlink-config",
        "dir-symlink-api",
        "in-tree-dir-symlink",
        "chained-symlink",
        "unzip-error-leftover",
        "zipslip",
        "missing-repo-dir",
    ]
else:
    cases = ["real-core-qrexec", "dir-symlink-db", "unzip-error-leftover"]

for idx, case in enumerate(cases):
    reset_state()
    CURRENT_ZIP = make_zip(case)
    jobs_before = count_openqa_jobs()
    m.time.strftime = lambda fmt, _i=idx: f"20261214{10 + _i:02d}00-"
    res = {"mode": mode, "endpoint": endpoint, "case": case}
    try:
        if endpoint == "run_test_pr":
            resp = m.run_test_pr({
                "body": "openQArun",
                "issue_url": f"http://127.0.0.1:{port}/repos/QubesOS/qubes-core-admin/issues/1",
            })
        else:
            with m.app.test_request_context(
                "/api/run_test",
                method="POST",
                json={
                    "PULL_REQUESTS": "https://github.com/QubesOS/qubes-core-admin/pull/1/commits/" + "a" * 40,
                    "REPO_JOB": f"http://127.0.0.1:{port}/QubesOS/qubes-continuous-integration/-/jobs/3",
                },
                headers={"JOB-TOKEN": "t"},
            ):
                resp = m.run_test()
        res["http_status"] = resp.status_code
        res["http_body"] = resp.get_data(as_text=True)
    except Exception as e:
        res["exception"] = f"{type(e).__name__}: {e}"

    jobs_after = count_openqa_jobs()
    res["openqa_jobs_delta"] = jobs_after - jobs_before
    builds = sorted(os.listdir("/var/lib/openqa/factory/repo"))
    res["repo_builds"] = builds
    if builds:
        b = builds[0]
        bdir = os.path.join("/var/lib/openqa/factory/repo", b)
        res["top_entries"] = sorted(
            f"{e} -> {os.readlink(os.path.join(bdir, e))}" if os.path.islink(os.path.join(bdir, e)) else e
            for e in os.listdir(bdir)
        )
        if case == "real-core-admin":
            res["apache_key_pub"] = http_get(f"http://127.0.0.1/assets/repo/{b}/key.pub", 40)
            res["apache_repomd"] = http_get(f"http://127.0.0.1/assets/repo/{b}/host/repodata/repomd.xml", 40)
        elif case == "real-core-qrexec":
            res["apache_key_pub"] = http_get(f"http://127.0.0.1/assets/repo/{b}/key.pub", 40)
            res["apache_fc44_repomd"] = http_get(f"http://127.0.0.1/assets/repo/{b}/vm/fc44/repodata/repomd.xml", 40)
            res["apache_trixie_release"] = http_get(f"http://127.0.0.1/assets/repo/{b}/vm/dists/trixie/Release", 40)
            res["apache_arch_db_targz"] = http_get(f"http://127.0.0.1/assets/repo/{b}/vm/archlinux/pkgs/qubes-test.db.tar.gz", 12)[0]
            arch_link = os.path.join(bdir, "vm/archlinux/pkgs/qubes-test.db")
            res["arch_db_symlink"] = os.readlink(arch_link) if os.path.islink(arch_link) else None
            res["webui_arch_db_link"] = http_get(f"http://127.0.0.1:9526/assets/repo/{b}/vm/archlinux/pkgs/qubes-test.db", 12)[0]
        elif case == "file-symlink":
            res["apache_leak_db"] = http_get(f"http://127.0.0.1/assets/repo/{b}/leak_db.txt", 40)[0]
            res["webui_leak_db"] = http_get(f"http://127.0.0.1:9526/assets/repo/{b}/leak_db.txt", 60)
        elif case == "dir-symlink-db":
            res["db_dir_after"] = sorted(os.listdir("/var/lib/openqa/db"))
            res["apache_moved_db"] = http_get(f"http://127.0.0.1/assets/repo/{b}/api-command-deadbeef", 80)
        elif case == "dir-symlink-config":
            res["config_dir_after"] = sorted(os.listdir("/var/lib/openqa/.config/openqa"))
            res["apache_moved_client_conf"] = http_get(f"http://127.0.0.1/assets/repo/{b}/client.conf", 80)
        elif case == "dir-symlink-api":
            res["api_dir_after"] = sorted(os.listdir("/var/lib/openqa/tests/qubesos/api"))
            res["apache_moved_api"] = http_get(f"http://127.0.0.1/assets/repo/{b}/sentinel_api.py", 60)
        elif case == "unzip-error-leftover":
            res["apache_bypass_leak_db"] = http_get(f"http://127.0.0.1/assets/repo/{b}/leak_db.txt", 40)[0]
            res["webui_bypass_leak_db"] = http_get(f"http://127.0.0.1:9526/assets/repo/{b}/leak_db.txt", 60)
    else:
        res["db_dir_after"] = sorted(os.listdir("/var/lib/openqa/db"))
        res["config_dir_after"] = sorted(os.listdir("/var/lib/openqa/.config/openqa"))
        res["api_dir_after"] = sorted(os.listdir("/var/lib/openqa/tests/qubesos/api"))
    print(json.dumps(res))

srv.shutdown()

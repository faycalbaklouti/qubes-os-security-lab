#!/usr/bin/env python3
# Defensive regression test for Whonix/uwt usr/bin/curl.anondist option parsing.
import base64
import os
import shutil
import socket
import subprocess
import sys
import tempfile
import threading

CURL_WRAPPER = sys.argv[1]
LABEL = sys.argv[2] if len(sys.argv) > 2 else "run"

if "--inner" not in sys.argv:
    r = subprocess.run(["unshare", "-n", sys.executable, __file__, CURL_WRAPPER, LABEL, "--inner"])
    sys.exit(r.returncode)

subprocess.run(["ip", "link", "set", "lo", "up"], check=True)

def tor_probe_server(srv):
    while True:
        try:
            conn, _ = srv.accept()
            conn.recv(4096)
            conn.sendall(b"HTTP/1.0 501 Tor is not an HTTP Proxy\r\nContent-Type: text/html\r\n\r\n")
            conn.close()
        except OSError:
            break

captured_requests = []
def custom_proxy_server(srv):
    while True:
        try:
            conn, _ = srv.accept()
            data = conn.recv(4096)
            captured_requests.append(data.decode("latin1", errors="replace"))
            conn.sendall(b"HTTP/1.0 200 OK\r\nContent-Length: 2\r\n\r\nOK")
            conn.close()
        except OSError:
            break

tor_srv = socket.socket(socket.AF_INET, socket.SOCK_STREAM)
tor_srv.setsockopt(socket.SOL_SOCKET, socket.SO_REUSEADDR, 1)
tor_srv.bind(("127.0.0.1", 9050))
tor_srv.listen(5)
threading.Thread(target=tor_probe_server, args=(tor_srv,), daemon=True).start()

proxy_srv = socket.socket(socket.AF_INET, socket.SOCK_STREAM)
proxy_srv.setsockopt(socket.SOL_SOCKET, socket.SO_REUSEADDR, 1)
proxy_srv.bind(("127.0.0.1", 0))
proxy_port = proxy_srv.getsockname()[1]
proxy_srv.listen(5)
threading.Thread(target=custom_proxy_server, args=(proxy_srv,), daemon=True).start()

tmp = tempfile.mkdtemp(prefix="uwt-curl-test-")
try:
    hs = os.path.join(tmp, "usr/libexec/helper-scripts")
    os.makedirs(hs)
    with open(os.path.join(hs, "check_runtime.bsh"), "w") as f:
        f.write("was_executed() { return 0; }\n")
    with open(os.path.join(hs, "strings.bsh"), "w") as f:
        f.write("random_alpha_numeric() { echo TESTTOKEN1234567890123456789012345678901234; }\n")
    with open(os.path.join(hs, "manage_lc_all_c.bsh"), "w") as f:
        f.write("enable_lc_all_c() { export LC_ALL=C; }\ndisable_lc_all_c() { :; }\n")

    bin_dir = os.path.join(tmp, "bin")
    os.makedirs(bin_dir)
    real_curl = shutil.which("curl")
    os.symlink(real_curl, os.path.join(bin_dir, "curl.anondist-orig"))

    uwt_stub = os.path.join(tmp, "uwtwrapper_stub")
    with open(uwt_stub, "w") as f:
        f.write("#!/bin/bash\nexec " + real_curl + " \"$@\"\n")
    os.chmod(uwt_stub, 0o755)

    wrapper_copy = os.path.join(tmp, "curl.anondist")
    with open(CURL_WRAPPER) as f:
        src = f.read()
    src = src.replace("exec /usr/libexec/uwt/uwtwrapper", f"exec {uwt_stub}")
    with open(wrapper_copy, "w") as f:
        f.write(src)
    os.chmod(wrapper_copy, 0o755)

    env = os.environ.copy()
    env["HELPER_SCRIPTS_PATH"] = tmp
    env["PATH"] = bin_dir + ":" + env["PATH"]
    env.pop("UWT_DEV_PASSTHROUGH", None)

    print(f"=== [{LABEL}] Wrapper: {CURL_WRAPPER} ===")

    def extract_auth(req):
        for line in req.splitlines():
            if line.lower().startswith("proxy-authorization:"):
                b64 = line.split()[-1]
                return base64.b64decode(b64).decode("latin1", errors="replace")
        return None

    # Test 1: attached short option -xhttp://...
    captured_requests.clear()
    r1 = subprocess.run([wrapper_copy, f"-xhttp://127.0.0.1:{proxy_port}", "http://example.invalid/"],
                        env=env, capture_output=True, text=True)
    leaked1 = extract_auth(captured_requests[0]) if captured_requests else None
    print(f"  Test 1 (-xhttp://...): rc={r1.returncode} leaked_Proxy-Authorization={leaked1!r}")

    # Test 2: clustered short option -sxhttp://...
    captured_requests.clear()
    r2 = subprocess.run([wrapper_copy, f"-sxhttp://127.0.0.1:{proxy_port}", "http://example.invalid/"],
                        env=env, capture_output=True, text=True)
    leaked2 = extract_auth(captured_requests[0]) if captured_requests else None
    print(f"  Test 2 (-sxhttp://...): rc={r2.returncode} leaked_Proxy-Authorization={leaked2!r}")

    # Test 3: attached short option -K<file> (explicitly supposed to exit 1)
    cfg = os.path.join(tmp, "test.cfg")
    with open(cfg, "w") as f:
        f.write(f"proxy = http://127.0.0.1:{proxy_port}\n")
    captured_requests.clear()
    r3 = subprocess.run([wrapper_copy, f"-K{cfg}", "http://example.invalid/"],
                        env=env, capture_output=True, text=True)
    leaked3 = extract_auth(captured_requests[0]) if captured_requests else None
    print(f"  Test 3 (-K<file>): rc={r3.returncode} leaked_Proxy-Authorization={leaked3!r}")

    # Test 4: clustered short option -sK<file> (explicitly supposed to exit 1)
    captured_requests.clear()
    r4 = subprocess.run([wrapper_copy, f"-sK{cfg}", "http://example.invalid/"],
                        env=env, capture_output=True, text=True)
    leaked4 = extract_auth(captured_requests[0]) if captured_requests else None
    print(f"  Test 4 (-sK<file>): rc={r4.returncode} leaked_Proxy-Authorization={leaked4!r}")

    # Switch stub to argv capture for remaining checks
    with open(uwt_stub, "w") as f:
        f.write("#!/bin/bash\nprintf \"%s\\n\" \"$@\"\n")

    # Test 5: --socks5-hostname, --socks5, --socks4, --socks4a, --preproxy, --proxy1.0, -Ufoo:bar
    extra_leaks = {}
    for flag in ("--socks5-hostname", "--socks5", "--socks4", "--socks4a", "--preproxy", "--proxy1.0"):
        r = subprocess.run([wrapper_copy, flag, f"127.0.0.1:{proxy_port}", "http://example.invalid/"],
                           env=env, capture_output=True, text=True)
        extra_leaks[flag] = ("<torS0X>0:" in r.stdout)
    r_u = subprocess.run([wrapper_copy, "-Uuser:pass", "http://example.invalid/"],
                         env=env, capture_output=True, text=True)
    extra_leaks["-Uuser:pass"] = ("<torS0X>0:" in r_u.stdout)
    print(f"  Test 5 (SOCKS/preproxy/-U* injected_tor_proxy_user): {extra_leaks}")

    # Test 6: normal curl regression (no proxy args -> socks5h://127.0.0.1:9050/ injected)
    r6 = subprocess.run([wrapper_copy, "https://example.invalid/"], env=env, capture_output=True, text=True)
    normal_ok = (r6.returncode == 0 and "socks5h://127.0.0.1:9050/" in r6.stdout and "<torS0X>0:curl-wrapper_" in r6.stdout)
    print(f"  Test 6 (normal curl regression): socks5h_and_torS0X_injected={normal_ok}")

    # Test 7: no false positive on -o fileK, -ofooK, -H '-K', and '--' URLs
    r7a = subprocess.run([wrapper_copy, "-ofooKbar", "https://example.invalid/"], env=env, capture_output=True, text=True)
    r7b = subprocess.run([wrapper_copy, "-H", "-K", "https://example.invalid/"], env=env, capture_output=True, text=True)
    r7c = subprocess.run([wrapper_copy, "--", "https://example.invalid/-K"], env=env, capture_output=True, text=True)
    fp_ok = (
        r7a.returncode == 0 and "socks5h://127.0.0.1:9050/" in r7a.stdout
        and r7b.returncode == 0 and "socks5h://127.0.0.1:9050/" in r7b.stdout
        and r7c.returncode == 0 and "socks5h://127.0.0.1:9050/" in r7c.stdout
    )
    print(f"  Test 7 (no false positives on -ofooKbar / -H -K / --): ok={fp_ok} (rcs={r7a.returncode},{r7b.returncode},{r7c.returncode})")

    if any([leaked1, leaked2, leaked3, leaked4, r3.returncode == 0, r4.returncode == 0,
            any(extra_leaks.values()), not normal_ok, not fp_ok]):
        print("RESULT: FAIL - curl.anondist leaked Whonix <torS0X> proxy-user creds or bypassed -K rejection!")
        sys.exit(1)
    else:
        print("RESULT: PASS - attached/clustered/SOCKS proxy flags and -K* handled cleanly; zero credential leak; normal Tor isolation preserved.")
        sys.exit(0)
finally:
    tor_srv.close()
    proxy_srv.close()
    shutil.rmtree(tmp, ignore_errors=True)

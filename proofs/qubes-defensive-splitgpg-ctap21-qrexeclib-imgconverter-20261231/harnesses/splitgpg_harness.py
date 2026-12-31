#!/usr/bin/env python3
"""Sanitizer harness for qubes-app-linux-split-gpg.

usage: splitgpg_harness.py REPO_DIR

Builds gpg-client and gpg-server from REPO_DIR/src with ASan and UBSan, runs
them against a fake gpg2 behind a fake qrexec-client-vm, and checks:

  utf8-plane-16     an argument with U+100000 is accepted
  short-verbose     -v is accepted
  verify-stdin      "--verify -" delivers the signature on descriptor 3
                    and nothing on descriptor 0
  autoaccept-zero   with QUBES_GPG_AUTOACCEPT=0 every request is confirmed,
                    also when two arrive in the same second

Exit status 0 if all pass, 1 otherwise.
"""
import os
import pathlib
import subprocess
import sys
import tempfile
import time

repo = pathlib.Path(sys.argv[1]).resolve()
src = repo / "src"
failures = []


def check(name, ok, detail=""):
    print(f"{'ok    ' if ok else 'BROKEN'} {name}" + (f": {detail}" if detail else ""))
    if not ok:
        failures.append(name)


with tempfile.TemporaryDirectory(prefix="splitgpg-harness.") as tmp:
    tmp = pathlib.Path(tmp)
    sources = [src / "gpg-common.c", src / "gpg-list-options.c", src / "multiplex.c"]
    cflags = ["-g", "-O1", "-Wall", "-Wextra", "-pthread",
              "-fsanitize=address,undefined", "-fno-sanitize-recover=undefined",
              f"-I{src}"]
    for prog in ("gpg-client", "gpg-server"):
        subprocess.run(["gcc", *cflags, str(src / f"{prog}.c"),
                        *map(str, sources), "-o", str(tmp / prog)], check=True)

    fake_gpg = tmp / "fake-gpg"
    gpg_log = tmp / "fake-gpg.log"
    fake_gpg.write_text(f"""#!/usr/bin/env python3
import os, sys
with open({str(gpg_log)!r}, "w") as log:
    stdin_data = os.read(0, 4096)
    log.write("FD0_LEN=%d\\n" % len(stdin_data))
    for a in sys.argv[1:]:
        if a.startswith("/dev/fd/"):
            fd = int(a.split("/")[-1])
            log.write("SIGFD_LEN=%d\\n" % len(os.read(fd, 4096)))
""")
    fake_gpg.chmod(0o755)
    fake_qrexec = tmp / "fake-qrexec"
    fake_qrexec.write_text(
        f"#!/bin/sh\nexec {tmp / 'gpg-server'} {fake_gpg} test-client\n")
    fake_qrexec.chmod(0o755)
    env = dict(os.environ, QUBES_GPG_DOMAIN="vault",
               QREXEC_CLIENT_PATH=str(fake_qrexec))
    client = str(tmp / "gpg-client")

    def run(args, **kw):
        if "input" not in kw:
            kw["stdin"] = subprocess.DEVNULL
        return subprocess.run([client, *args], env=env, capture_output=True,
                              timeout=20, **kw)

    r = run(["--list-keys", "\U00100000"])
    check("utf8-plane-16", b"printable UTF-8" not in r.stderr and r.returncode == 0,
          f"rc={r.returncode} stderr={r.stderr.decode().strip()!r}")

    r = run(["-v", "--version"])
    check("short-verbose", r.returncode == 0 and b"invalid option" not in r.stderr.lower(),
          f"rc={r.returncode} stderr={r.stderr.decode().replace(str(tmp), '<tmp>').strip()!r}")

    payload = b"-----BEGIN PGP SIGNATURE-----\nDATA\n-----END PGP SIGNATURE-----\n"
    run(["--verify", "-"], input=payload)
    seen = dict(line.split("=") for line in gpg_log.read_text().split())
    check("verify-stdin",
          seen.get("SIGFD_LEN") == str(len(payload)) and seen.get("FD0_LEN") == "0",
          f"signature descriptor got {seen.get('SIGFD_LEN')} of {len(payload)} bytes, "
          f"stdin got {seen.get('FD0_LEN')}")

    # qubes.Gpg.service with stubs for everything it runs
    stubs = tmp / "bin"
    stubs.mkdir()
    state = tmp / "run"
    state.mkdir()
    prompts = tmp / "prompts.log"
    servers = tmp / "servers.log"
    (stubs / "zenity").write_text(f"#!/bin/sh\necho P >> {prompts}\n")
    (stubs / "notify-send").write_text("#!/bin/sh\n")
    (stubs / "wait-for-session").write_text("#!/bin/sh\n")
    (stubs / "gpg-server").write_text(f"#!/bin/sh\necho S >> {servers}\n")
    for stub in stubs.iterdir():
        stub.chmod(0o755)
    service = (repo / "qubes.Gpg.service").read_text()
    service = service.replace("/var/run/qubes-gpg-split", str(state))
    service = service.replace("/etc/qubes-rpc/qubes.WaitForSession",
                              str(stubs / "wait-for-session"))
    service = service.replace("/usr/lib/qubes-gpg-split/gpg-server",
                              str(stubs / "gpg-server"))
    (tmp / "qubes.Gpg.service").write_text(service)
    svc_env = dict(os.environ, PATH=f"{stubs}:{os.environ['PATH']}",
                   QREXEC_REMOTE_DOMAIN="test-client", QUBES_GPG_AUTOACCEPT="0")
    # start of a new second, so that both requests fall into the same one
    start = int(time.time())
    while int(time.time()) == start:
        time.sleep(0.005)
    for _ in range(2):
        subprocess.run(["/bin/sh", str(tmp / "qubes.Gpg.service")], env=svc_env,
                       check=True, timeout=20)
    n_prompts = len(prompts.read_text().split()) if prompts.exists() else 0
    n_servers = len(servers.read_text().split()) if servers.exists() else 0
    check("autoaccept-zero", n_prompts == 2 and n_servers == 2,
          f"{n_prompts} prompts for {n_servers} requests")

sys.exit(1 if failures else 0)

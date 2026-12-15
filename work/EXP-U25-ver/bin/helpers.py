# EXP-U25-ver lane helpers for the eval kernel (reload with exec(open(...).read()) after a kernel restart).
import base64
import json
import os
import subprocess
import urllib.request

SSH_OPTS = ["-o", "BatchMode=yes", "-o", "ControlMaster=no", "-o", "ControlPath=none", "-o", "ConnectTimeout=15"]
W = "/srv/qubes-lab/runs/EXP-U25-ver"                       # work dir on aws4
LANE = "/srv/qubes-lab/runs/completion-20261212/EXP-U25-ver"  # lane dir on aws
LOCAL = "/tmp/opencode/completion-20261212/EXP-U25-ver"      # small local scratch
SSH_MON = "ssh -o BatchMode=yes -o ControlMaster=no -o ControlPath=none aws4"


def _ssh(host, cmd, timeout=180):
    """Run a bash script on host (script passed on stdin). Returns (rc, stdout, stderr)."""
    try:
        p = subprocess.run(["ssh"] + SSH_OPTS + [host, "bash -s"], input=cmd, capture_output=True, text=True,
                           timeout=timeout)
        return p.returncode, p.stdout, p.stderr
    except subprocess.TimeoutExpired as e:
        o = e.stdout.decode(errors="replace") if isinstance(e.stdout, bytes) else (e.stdout or "")
        return 124, o, "TIMEOUT"


def ssh4(cmd, timeout=180):
    return _ssh("aws4", cmd, timeout)


def ssh_aws(cmd, timeout=180):
    return _ssh("aws", cmd, timeout)


def push(local_path, remote_path, host="aws4", mode="755"):
    """Copy a small local file to a host (content on stdin, no scp needed)."""
    data = open(local_path, "rb").read()
    p = subprocess.run(["ssh"] + SSH_OPTS + [host, f"cat > {remote_path} && chmod {mode} {remote_path} && sha256sum {remote_path}"],
                       input=data, capture_output=True, timeout=60)
    return p.returncode, p.stdout.decode(), p.stderr.decode()


def d0(lab, script, timeout=60, save=None):
    """Run a bash script as root in a lab's dom0 over hvc1 (bin/d0.py on aws4). Returns (rc, out, err)."""
    b64 = base64.b64encode(script.encode()).decode()
    tee = f" | tee {W}/logs/{save}; exit ${{PIPESTATUS[2]}}" if save else ""
    cmd = f"echo {b64} | base64 -d | python3 {W}/bin/d0.py {lab} {int(timeout)} -{tee}\n"
    return _ssh("aws4", cmd, timeout + 25)


def d0bg_start(lab, name, script_on_aws4):
    return ssh4(f"{W}/bin/d0bg.sh start {lab} {name} {script_on_aws4}; echo START_RC=$?", 330)


def d0bg_wait_cmd(lab, name, max_s=3300):
    return f"{SSH_MON} '{W}/bin/d0bg.sh wait {lab} {name} {max_s}'"


def gh(url, accept="application/vnd.github+json", raw=False):
    tok = open("/home/user/ghub").read().strip()
    req = urllib.request.Request(url, headers={"Authorization": f"token {tok}", "Accept": accept,
                                               "User-Agent": "qubes-audit"})
    with urllib.request.urlopen(req, timeout=25) as r:
        data = r.read()
    return data.decode() if raw else json.loads(data)


HELPERS_OK = True

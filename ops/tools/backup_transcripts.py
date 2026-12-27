#!/usr/bin/env python3
"""Encrypted backup of the opencode/OmO transcripts and agent state, so work can resume elsewhere.

Usage: python3 backup_transcripts.py [--no-release] | --upload-only NAME (re-upload an archive already on the lab host)
Streams a tar of the opencode database (consistent SQLite snapshot), opencode logs/tool output/shell output,
the OmO agent sessions, projects, logs and memory, and the opencode/OmO config through zstd and GnuPG
(AES-256, same passphrase as ops/secrets) straight to the main AWS lab host (nothing large is staged in /tmp).
The remote lane host aws2 adds a second tar part with its omo sessions, logs and memory and every lane's
prompt and transcript files, under aws2/ in the archive; restore with `gpg -d FILE | zstd -d | tar -xi`
(--ignore-zeros reads both parts). The script then uploads the encrypted file as an asset of a GitHub release on the tracker repository (prerelease tag
ops-backup-<date>), keeping the newest three backups in both places. GitHub refuses assets over 2 GiB, so a larger file goes up as
NAME.part-000, NAME.part-001, ... (restore with `cat NAME.part-* > NAME`), and older assets are deleted only after every new part is up. Transcripts can contain secrets and lab
details, so they are only ever stored encrypted.
"""
import datetime
import json
import fcntl
import contextlib
import os
import sqlite3
import subprocess
import sys

HOME = '/home/user'
ORCH = '/tmp/opencode/completion-20261212'
PASSFILE = os.path.join(ORCH, 'RESUME-PASSPHRASE.txt')
SNAPDIR = os.path.join(HOME, '.cache', 'oc-backup')
AWS = ['ssh', '-o', 'BatchMode=yes', '-o', 'ControlMaster=no', '-o', 'ControlPath=none',
       os.environ.get('TRACKER_HOST', 'ovhvm1')]
REMOTE_RUNNERS = ['aws2', 'lanes4']
SSH_BASE = ['ssh', '-o', 'BatchMode=yes', '-o', 'ConnectTimeout=20', '-o', 'ControlMaster=no', '-o', 'ControlPath=none']
# Built completely on each remote runner host before it is sent, so a dropped connection can't append a cut-off part.
def remote_part_cmd(host):
    return (
        f"f=$(mktemp -p /srv/lanes .backup-XXXXXX) || exit 1\n"
        f"cd / && {{ find root/.omo/agent/sessions root/.omo/agent/projects root/.omo/agent/logs root/.omo/memory -type f 2>/dev/null\n"
        f"  find srv/lanes -maxdepth 3 -type f \\( -name out.jsonl -o -name err.log -o -name prompt.md -o -name lane.conf -o -name '*.at' \\\n"
        f"    -o -name exit.code -o -name chain.note -o -name '*.chain.log' \\) 2>/dev/null; }} |\n"
        f"  tar --warning=no-file-changed --ignore-failed-read --transform 's,^,{host}/,' -cf - -T - | zstd -T4 -6 -q -c > \"$f\"\n"
        f"if [ -s \"$f\" ]; then cat \"$f\"; rc=$?; else rc=1; fi\n"
        f"rm -f \"$f\"\n"
        f"exit $rc"
    )
REMOTE_DIR = '/srv/qubes-lab/backups/workstation'
REPO = 'faycalbaklouti/qubes-os-security-lab'
PATHS = [  # relative to /
    'home/user/.cache/oc-backup/opencode.db',
    'home/user/.local/share/opencode/log',
    'home/user/.local/share/opencode/tool-output',
    'home/user/.local/share/opencode/shell',
    'home/user/.local/share/opencode/auth.json',
    'home/user/.config/opencode',
    'home/user/.omo/omo.jsonc',
    'home/user/.omo/agent/sessions',
    'home/user/.omo/agent/projects',
    'home/user/.omo/agent/logs',
    'home/user/.omo/agent/settings.json',
    'home/user/.omo/agent/models.json',
    'home/user/.omo/memory',
    'home/user/sec',
    'home/user/desktop-plus/github-work.user.js',
]

UPLOAD = r'''
import json, os, sys, urllib.request
cfg = json.loads(sys.stdin.read())
tok, repo, path, tag = cfg["tok"], cfg["repo"], cfg["path"], cfg["tag"]
H = {"Authorization": "token " + tok, "Accept": "application/vnd.github+json"}
def api(method, url, body=None, headers=None, data=None):
    h = dict(H, **(headers or {}))
    if body is not None:
        data = json.dumps(body).encode()
    req = urllib.request.Request(url, method=method, headers=h, data=data)
    with urllib.request.urlopen(req, timeout=3600) as r:
        raw = r.read()
    return json.loads(raw) if raw else None
base = "https://api.github.com/repos/" + repo
try:
    rel = api("GET", base + "/releases/tags/" + tag)
except urllib.error.HTTPError as e:
    if e.code != 404:
        raise
    rel = api("POST", base + "/releases", {"tag_name": tag, "target_commitish": "main", "prerelease": True,
              "name": "Encrypted workstation backup " + tag[len("ops-backup-"):],
              "body": "Encrypted (GnuPG AES-256) transcripts and agent state for resuming the audit. "
                      "See ops/backups.md. The passphrase is not published."})
name = os.path.basename(path)
size = os.path.getsize(path)
part = int(cfg.get("part", 1900 * 1024 * 1024))  # GitHub refuses release assets over 2 GiB
nparts = max(1, -(-size // part))
names = [name] if nparts == 1 else ["%s.part-%03d" % (name, i) for i in range(nparts)]

class Slice:
    def __init__(self, fh, n):
        self.fh, self.left = fh, n
    def read(self, n=-1):
        if self.left <= 0:
            return b""
        b = self.fh.read(self.left if n is None or n < 0 or n > self.left else n)
        self.left -= len(b)
        return b

old = [a for a in rel.get("assets", []) if a["name"].startswith("workstation-transcripts-")]
with open(path, "rb") as fh:
    for i, an in enumerate(names):
        for a in old:
            if a["name"] == an:  # a re-run of the same backup: GitHub refuses a duplicate asset name
                api("DELETE", base + "/releases/assets/%d" % a["id"])
        n = min(part, size - i * part)
        fh.seek(i * part)
        req = urllib.request.Request(rel["upload_url"].split("{")[0] + "?name=" + an, method="POST",
                                     headers=dict(H, **{"Content-Type": "application/octet-stream",
                                                        "Content-Length": str(n)}), data=Slice(fh, n))
        with urllib.request.urlopen(req, timeout=7200) as r:
            asset = json.loads(r.read())
        print("ASSET", asset["browser_download_url"], asset["size"])
# only now that every part is up: the previous backup's assets go
for a in old:
    if a["name"] not in names:
        api("DELETE", base + "/releases/assets/%d" % a["id"])
# keep the newest three ops-backup releases
rels = api("GET", base + "/releases?per_page=100")
backups = sorted([r for r in rels if r["tag_name"].startswith("ops-backup-")], key=lambda r: r["created_at"], reverse=True)
for old in backups[3:]:
    api("DELETE", base + "/releases/%d" % old["id"])
    try:
        api("DELETE", base + "/git/refs/tags/" + old["tag_name"])
    except Exception:
        pass
    print("DELETED", old["tag_name"])
'''


def pump(src, dst):
    total = 0
    while chunk := src.read(1 << 20):
        dst.write(chunk)
        total += len(chunk)
    return total


def main():
    if not os.path.exists(PASSFILE):
        sys.exit(f'no passphrase file {PASSFILE}')
    os.makedirs(SNAPDIR, exist_ok=True)
    # One backup at a time: two runs share the snapshot path, and the first to finish deleted the other's (16 Dec 07:11Z).
    lock = open(os.path.join(SNAPDIR, '.backup.lock'), 'w')
    try:
        fcntl.flock(lock, fcntl.LOCK_EX | fcntl.LOCK_NB)
    except BlockingIOError:
        print('another backup run holds the lock; skipping this one')
        return
    snap = os.path.join(SNAPDIR, 'opencode.db')
    src = sqlite3.connect(f'file:{HOME}/.local/share/opencode/opencode.db?mode=ro', uri=True)
    dst = sqlite3.connect(snap)
    src.backup(dst)
    dst.close()
    src.close()
    stamp = datetime.datetime.now(datetime.timezone.utc).strftime('%Y-%m-%dT%H%MZ')
    name = f'workstation-transcripts-{stamp}.tar.zst.gpg'
    paths = [p for p in PATHS if os.path.exists('/' + p)]
    tar = subprocess.Popen(['tar', '--warning=no-file-changed', '--ignore-failed-read', '-C', '/', '-cf', '-'] + paths,
                           stdout=subprocess.PIPE, stderr=subprocess.DEVNULL)
    zst = subprocess.Popen(['zstd', '-T2', '-6', '-q', '-c'], stdin=tar.stdout, stdout=subprocess.PIPE)
    gpg = subprocess.Popen(['gpg', '--batch', '--yes', '--pinentry-mode', 'loopback', '--passphrase-file', PASSFILE,
                            '--symmetric', '--cipher-algo', 'AES256', '--s2k-mode', '3', '--s2k-count', '65011712',
                            '--s2k-digest-algo', 'SHA512', '--compress-algo', 'none', '-o', '-'],
                           stdin=subprocess.PIPE, stdout=subprocess.PIPE)
    # The remote side only receives the stream. It can't tell a cut stream from a finished one (the 15 Dec 17:30Z archive was
    # renamed and pruned the older ones although a broken pipe had cut it at 2.2 GB), so the rename and prune run afterwards.
    ssh = subprocess.Popen(AWS + [f'mkdir -p {REMOTE_DIR} && cat > {REMOTE_DIR}/{name}.part'], stdin=gpg.stdout, stdout=subprocess.PIPE)
    tar.stdout.close()
    gpg.stdout.close()
    remote_results = []
    try:
        pump(zst.stdout, gpg.stdin)
        for rhost in REMOTE_RUNNERS:
            remote = subprocess.Popen(SSH_BASE + [rhost, remote_part_cmd(rhost)], stdout=subprocess.PIPE, stderr=subprocess.DEVNULL)
            rbytes = pump(remote.stdout, gpg.stdin)
            rrc = remote.wait()
            remote_results.append((rhost, rrc, rbytes))
    except OSError as err:
        print(f'backup stream broke: {type(err).__name__}: {err}')
    try:
        gpg.stdin.close()
    except OSError:
        pass
    ssh.communicate()
    rc = [tar.wait(), zst.wait(), gpg.wait(), ssh.returncode]
    with contextlib.suppress(FileNotFoundError):
        os.remove(snap)
    print('stream rcs (tar may be 1 for changed files):', rc)
    for rhost, rrc, rbytes in remote_results:
        print(f'{rhost} part: rc={rrc} bytes={rbytes}' + ('' if rrc == 0 and rbytes else f' (WARNING: {rhost} transcripts missing from this backup)'))
    complete = len(remote_results) == len(REMOTE_RUNNERS)
    if not complete or rc[1] or rc[2] or rc[3] or rc[0] not in (0, 1):
        subprocess.run(AWS + [f'rm -f {REMOTE_DIR}/{name}.part'])
        sys.exit('backup stream failed; the partial archive was removed and older archives kept')
    # While a runner's part is missing, older archives may hold the only copy of its transcripts: keep them all.
    prune = all(rrc == 0 and rbytes for _, rrc, rbytes in remote_results)
    out = subprocess.run(AWS + [f'mv {REMOTE_DIR}/{name}.part {REMOTE_DIR}/{name} && sha256sum {REMOTE_DIR}/{name}'
                                + (f' && ls -1t {REMOTE_DIR}/workstation-transcripts-*.gpg | tail -n +4 | xargs -r rm -f' if prune else '')],
                         capture_output=True, text=True, timeout=600).stdout
    print(out.strip() + ('' if prune else '\n(older archives kept: a runner part is missing from this one)'))
    if '--no-release' in sys.argv:
        return
    upload(name)


def upload(name):
    stamp = name[len('workstation-transcripts-'):len('workstation-transcripts-') + 16]
    cfg = json.dumps({'tok': open(f'{HOME}/ghub').read().strip(), 'repo': REPO, 'path': f'{REMOTE_DIR}/{name}',
                      'tag': 'ops-backup-' + stamp[:10]})
    # run the uploader with the script on argv and the config (with the token) on stdin
    script_path = f'{REMOTE_DIR}/.upload.py'
    subprocess.run(AWS + [f'cat > {script_path}'], input=UPLOAD.encode(), check=True)
    up = subprocess.run(AWS + [f'python3 {script_path}'], input=cfg.encode(), capture_output=True, timeout=7200)
    res = (up.stdout + up.stderr).decode(errors='replace')
    print(res.replace(open(f'{HOME}/ghub').read().strip(), '[REDACTED]')[-1500:])


if __name__ == '__main__':
    if '--upload-only' in sys.argv:
        upload(sys.argv[sys.argv.index('--upload-only') + 1])
    else:
        main()

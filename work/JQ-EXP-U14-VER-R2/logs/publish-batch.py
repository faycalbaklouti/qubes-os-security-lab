import fcntl, json, os, subprocess, sys
HERE = '/tmp/opencode/completion-20261212'
AWS = ['ssh', '-o', 'BatchMode=yes', '-o', 'ControlMaster=no', '-o', 'ControlPath=none', 'aws']
RUNS = '/srv/qubes-lab/runs/completion-20261212'
TRK = '/srv/qubes-lab/tracker'
FIRST = 'QubesOS__qubes-manager__settings-search-prohibit-start'


def aws(cmd, inp=None, timeout=600):
    p = subprocess.run(AWS + [cmd], input=inp, capture_output=True, text=True, timeout=timeout)
    if p.returncode != 0:
        raise SystemExit(f'AWS command failed ({p.returncode}): {cmd}\n{p.stdout[-2000:]}\n{p.stderr[-2000:]}')
    return p.stdout


def mine_only(status, names):
    for line in status.splitlines():
        if not line.strip():
            continue
        path = line[3:]
        if path != 'proofs/README.md' and not any(path.startswith(f'proofs/{n}/') or path == f'proofs/{n}/' for n in names):
            return False
    return True


IDX = 'verification/maintainer-triage/check_index.py verification/maintainer-triage/github-issues-2026-12-14.json'


def cleanup(names):
    paths = ' '.join(f'proofs/{n}' for n in names)
    return aws(f'cd {TRK} && git reset -q -- proofs/README.md {IDX} {paths}; git checkout -- proofs/README.md {IDX}; rm -rf {paths}; git status --short | head -5')


plan = json.load(open(sys.argv[1]))
msg = sys.argv[2]
names = [p['name'] for p in plan]
lockf = open(os.path.join(HERE, '.tracker.lock'), 'w')
fcntl.flock(lockf, fcntl.LOCK_EX)
try:
    st = aws(f'cd {TRK} && git status --short')
    if st.strip():
        if not mine_only(st, [FIRST]):
            raise SystemExit('tracker checkout has changes that are not from the failed first attempt; not touching it:\n' + st)
        cleanup([FIRST])
    if aws(f'cd {TRK} && git status --short').strip():
        raise SystemExit('tracker checkout still dirty after cleanup')
    aws(f'cd {TRK} && git fetch -q origin && git merge -q --ff-only origin/main')
    print('BASE', aws(f'cd {TRK} && git rev-parse HEAD').strip())
    try:
        for p in plan:
            out = aws(f"cd {TRK} && python3 -B {RUNS}/publish_proof.py {p['src']} {p['name']}")
            print(out.strip())
            if 'WARNING: git ignores' in out:
                raise SystemExit('some files would be ignored by git: ' + p['name'])
            script = ('import sys\n'
                      f'p = "{TRK}/proofs/README.md"\n'
                      'row = sys.stdin.read().strip()\n'
                      's = open(p).read()\n'
                      f'if "{p["name"]}/" not in s:\n'
                      '    s = s.rstrip("\\n") + "\\n" + row + "\\n"\n'
                      '    open(p, "w").write(s)\n')
            aws(f"python3 -c '{script}'", inp=p['row'])
        print(aws(f'python3 {RUNS}/JQ-EXP-U14-VER-R2/index/apply_index.py').strip())
        env = dict(os.environ, TRACKER_LOCK_HELD='1')
        r = subprocess.run(['python3', os.path.join(HERE, 'gate_push.py'), msg], env=env,
                           capture_output=True, text=True, timeout=1800)
        tail = (r.stdout + r.stderr)[-3000:]
        print(tail)
        if 'PUSHED_COMMIT' not in tail:
            raise SystemExit('push failed')
    except BaseException:
        print('CLEANUP after failure:', cleanup(names))
        raise
    sha = subprocess.run(['git', 'ls-remote', 'https://github.com/faycalbaklouti/qubes-os-security-lab.git',
                          'refs/heads/main'], capture_output=True, text=True, timeout=60).stdout.split()[0]
    print(f'TRACKER_SHA={sha}')
    print('PUBLISH-ALL-DONE')
finally:
    fcntl.flock(lockf, fcntl.LOCK_UN)

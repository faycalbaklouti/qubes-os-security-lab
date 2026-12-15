import json, subprocess, sys
plan = json.load(open(sys.argv[1]))
log = open(sys.argv[2], 'a', buffering=1)
for p in plan:
    log.write('=== PUBLISH ' + p['name'] + '\n')
    r = subprocess.run(['python3', '/tmp/opencode/completion-20261212/publish_and_push.py', '--src', p['src'], '--name', p['name'], '--row', p['row'], '--msg', p['msg']], capture_output=True, text=True, timeout=3000)
    log.write(r.stdout[-4000:] + '\n' + r.stderr[-2000:] + '\n')
    log.write('RC ' + str(r.returncode) + ' ' + p['name'] + '\n')
    if r.returncode != 0 or 'TRACKER_SHA=' not in r.stdout:
        log.write('PUBLISH-FAILED ' + p['name'] + '\n')
        sys.exit(1)
log.write('PUBLISH-ALL-DONE\n')

import json
import sys
import time

sys.path.insert(0, '/home/user/perf2/bm')
import cloud

C = '/home/user/ovh3'
STATE = '/home/user/perf2/bm/server-state.json'
PUB = open('/home/user/.ssh/perf2-bm-ed25519.pub').read().strip()


def api(method, path, body=None, ok=(200,)):
    st, data = cloud.ovh(method, path, body, cred=C)
    if st not in ok:
        raise SystemExit(f'{method} {path} -> HTTP {st}: {data}')
    return data


def server():
    names = api('GET', '/dedicated/server')
    if len(names) != 1:
        raise SystemExit(f'expected exactly one dedicated server on this account, found {len(names)}')
    return names[0]


def boots(name, kind):
    out = []
    for bid in api('GET', f'/dedicated/server/{name}/boot?bootType={kind}'):
        b = api('GET', f'/dedicated/server/{name}/boot/{bid}')
        out.append((bid, b.get('kernel'), b.get('description')))
    return out


def wait_task(name, task_id, timeout=900):
    t0 = time.time()
    while time.time() - t0 < timeout:
        t = api('GET', f'/dedicated/server/{name}/task/{task_id}')
        if t.get('status') in ('done', 'cancelled', 'customerError', 'ovhError'):
            return t.get('status')
        time.sleep(10)
    return 'timeout'


cmd = sys.argv[1]
name = server()
if cmd == 'info':
    d = api('GET', f'/dedicated/server/{name}')
    keep = {k: d.get(k) for k in ('ip', 'datacenter', 'commercialRange', 'state', 'bootId', 'monitoring', 'os', 'efiBootloaderPath', 'rescueMail', 'powerState', 'supportLevel')}
    keep['name'] = name
    print(json.dumps(keep, indent=1))
    print('rescue boots:', boots(name, 'rescue'))
    print('disk boots:', boots(name, 'harddisk'))
    st, ipmi = cloud.ovh('GET', f'/dedicated/server/{name}/features/ipmi', cred=C)
    print('ipmi:', st, ipmi if st == 200 else str(ipmi)[:120])
    with open(STATE, 'w') as f:
        json.dump(keep, f, indent=1)
elif cmd == 'rescue':
    rescue = [b for b in boots(name, 'rescue') if 'rescue' in str(b[1])]
    pick = next((b for b in rescue if 'customer' in str(b[1])), rescue[0])
    api('PUT', f'/dedicated/server/{name}', {'monitoring': False, 'bootId': pick[0], 'rescueSshKey': PUB}, ok=(200, 204))
    task = api('POST', f'/dedicated/server/{name}/reboot')
    print('rescue boot', pick, 'reboot task', task.get('taskId'), wait_task(name, task['taskId']))
elif cmd == 'disk':
    disk = boots(name, 'harddisk')[0]
    body = {'bootId': disk[0]}
    if len(sys.argv) > 2:
        body['efiBootloaderPath'] = sys.argv[2]
    api('PUT', f'/dedicated/server/{name}', body, ok=(200, 204))
    task = api('POST', f'/dedicated/server/{name}/reboot')
    print('disk boot', disk, body.get('efiBootloaderPath'), 'reboot task', task.get('taskId'), wait_task(name, task['taskId']))
elif cmd == 'reboot':
    task = api('POST', f'/dedicated/server/{name}/reboot')
    print('reboot task', task.get('taskId'), wait_task(name, task['taskId']))
elif cmd == 'sol':
    api('POST', f'/dedicated/server/{name}/features/ipmi/access', {'type': 'serialOverLanSshKey', 'ttl': 15, 'sshKey': PUB}, ok=(200,))
    for _ in range(30):
        st, acc = cloud.ovh('GET', f'/dedicated/server/{name}/features/ipmi/access?type=serialOverLanSshKey', cred=C)
        if st == 200 and acc.get('value'):
            with open('/home/user/perf2/bm/sol-access.txt', 'w') as f:
                f.write(acc['value'] + '\n')
            print('SOL access written to /home/user/perf2/bm/sol-access.txt (expires', acc.get('expiration'), ')')
            break
        time.sleep(10)
    else:
        print('SOL access not ready')
else:
    raise SystemExit('usage: ovh_ded.py info|rescue|disk [efi path]|reboot|sol')

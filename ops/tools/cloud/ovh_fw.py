import sys
import time
import urllib.parse

sys.path.insert(0, '/home/user/perf2/bm')
import cloud

C = '/home/user/ovh3'
IP = '<host-ip>'
BLOCK = urllib.parse.quote(f'{IP}/32', safe='')
ALLOW = sys.argv[1:] or ['<host-ip>/32']


def api(method, path, body=None, ok=(200,)):
    st, data = cloud.ovh(method, path, body, cred=C)
    if st not in ok:
        raise SystemExit(f'{method} {path} -> HTTP {st}: {data}')
    return data


def wait(path, field='state', want='ok', timeout=300):
    t0 = time.time()
    while time.time() - t0 < timeout:
        st, d = cloud.ovh('GET', path, cred=C)
        if st == 200 and d.get(field) == want:
            return True
        time.sleep(5)
    return False


st, existing = cloud.ovh('GET', f'/ip/{BLOCK}/firewall', cred=C)
if st == 200 and IP not in existing:
    api('POST', f'/ip/{BLOCK}/firewall', {'ipOnFirewall': IP})
print('firewall object ready:', wait(f'/ip/{BLOCK}/firewall/{IP}'))
rules = []
for i, src in enumerate(ALLOW):
    rules.append((i, {'action': 'permit', 'protocol': 'tcp', 'source': src, 'destinationPort': 22, 'sequence': i}))
rules.append((len(ALLOW), {'action': 'deny', 'protocol': 'tcp', 'destinationPort': 22, 'sequence': len(ALLOW)}))
have = set(api('GET', f'/ip/{BLOCK}/firewall/{IP}/rule'))
for seq, rule in rules:
    if seq in have:
        api('DELETE', f'/ip/{BLOCK}/firewall/{IP}/rule/{seq}')
        wait(f'/ip/{BLOCK}/firewall/{IP}/rule/{seq}', want='__gone__', timeout=60)
    api('POST', f'/ip/{BLOCK}/firewall/{IP}/rule', rule)
for seq, _ in rules:
    print('rule', seq, 'ok:', wait(f'/ip/{BLOCK}/firewall/{IP}/rule/{seq}'))
api('PUT', f'/ip/{BLOCK}/firewall/{IP}', {'enabled': True}, ok=(200, 204))
print('enabled:', wait(f'/ip/{BLOCK}/firewall/{IP}', field='enabled', want=True))
for seq in sorted(api('GET', f'/ip/{BLOCK}/firewall/{IP}/rule')):
    r = api('GET', f'/ip/{BLOCK}/firewall/{IP}/rule/{seq}')
    print(seq, r.get('action'), r.get('protocol'), r.get('source'), r.get('destinationPort'), r.get('state'))

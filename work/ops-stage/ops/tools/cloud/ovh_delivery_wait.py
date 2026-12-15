import json, sys, time
sys.path.insert(0, '/home/user/perf2/bm')
import cloud
C = '/home/user/ovh3'
s = json.load(open('/home/user/perf2/bm/order-state.json'))
last = None
for _ in range(360):
    try:
        st1, status = cloud.ovh('GET', f"/me/order/{s['order']}/status", cred=C)
        st2, servers = cloud.ovh('GET', '/dedicated/server', cred=C)
        n = len(servers) if isinstance(servers, list) else -1
        line = f'order={status} servers={n}'
    except Exception as e:
        line, n = f'poll-error {str(e)[:60]}', -1
    if line != last:
        print(time.strftime('%H:%M:%S'), line, flush=True)
        last = line
    if n > 0:
        print('DELIVERED', flush=True)
        sys.exit(0)
    time.sleep(30)
print('DELIVERY_TIMEOUT', flush=True)
sys.exit(1)

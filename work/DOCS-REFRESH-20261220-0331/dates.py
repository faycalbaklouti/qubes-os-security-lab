
import re,sys,urllib.request
from datetime import datetime
urls = {
 'dom0-current': 'https://yum.qubes-os.org/r4.3/current/dom0/fc41/rpm/',
 'dom0-current-testing': 'https://yum.qubes-os.org/r4.3/current-testing/dom0/fc41/rpm/',
 'dom0-security-testing': 'https://yum.qubes-os.org/r4.3/security-testing/dom0/fc41/rpm/',
 'vm-fc41-current-testing': 'https://yum.qubes-os.org/r4.3/current-testing/vm/fc41/rpm/',
 'vm-fc42-current-testing': 'https://yum.qubes-os.org/r4.3/current-testing/vm/fc42/rpm/',
 'vm-fc42-current': 'https://yum.qubes-os.org/r4.3/current/vm/fc42/rpm/',
 'templates-community-testing': 'https://yum.qubes-os.org/r4.3/templates-community-testing/rpm/',
 'templates-itl': 'https://yum.qubes-os.org/r4.3/templates-itl/rpm/',
 'templates-itl-testing': 'https://yum.qubes-os.org/r4.3/templates-itl-testing/rpm/',
 'r4.4-dom0-current-testing': 'https://yum.qubes-os.org/r4.4/current-testing/dom0/fc43/rpm/',
}
cut = datetime(2026,12,19,21,28)
for name,u in urls.items():
    try:
        h = urllib.request.urlopen(u, timeout=60).read().decode('utf-8','replace')
    except Exception as e:
        print(name, 'ERR', e); continue
    rows = re.findall(r'href="([^"]+\.rpm)".*?(\d{4}-\d{2}-\d{2} \d{2}:\d{2}|\d{2}-[A-Za-z]{3}-\d{4} \d{2}:\d{2})', h)
    new=[]; newest=None
    for f,d in rows:
        try:
            dt = datetime.strptime(d, '%Y-%m-%d %H:%M') if d[4]=='-' else datetime.strptime(d, '%d-%b-%Y %H:%M')
        except Exception: continue
        if newest is None or dt>newest[1]: newest=(f,dt)
        if dt>=cut: new.append((dt,f))
    print(f"{name}: {len(rows)} rpms, newest {newest[1] if newest else None} {newest[0] if newest else ''}; after 21:28Z: {len(new)}")
    for dt,f in sorted(new)[:15]: print('   ', dt, f)

import urllib.request, urllib.error
urls = ['https://gitlab.com/api/v4/projects/QubesOS%2Fqubes-video-companion/pipelines/3187764399/jobs?per_page=100&include_retried=true',
        'https://gitlab.com/api/v4/projects/QubesOS%2Fqubes-video-companion/pipelines?ref=main&per_page=5&order_by=id&sort=desc',
        'https://gitlab.com/api/v4/projects/QubesOS%2Fqubes-builder-gentoo/pipelines/3189534412/bridges?per_page=100']
for u in urls:
    try:
        req = urllib.request.Request(u, headers={'User-Agent': 'r2-sweep'})
        with urllib.request.urlopen(req, timeout=30) as r:
            d = r.read()
            print('OK', r.status, len(d), 'RateLimit-Remaining', r.headers.get('RateLimit-Remaining'), u[-70:])
    except urllib.error.HTTPError as e:
        print('HTTP', e.code, e.reason, 'Retry-After', e.headers.get('Retry-After'), 'RateLimit-Remaining', e.headers.get('RateLimit-Remaining'), u[-70:]); print(e.read()[:200])
    except Exception as e:
        print('ERR', repr(e)[:200], u[-70:])

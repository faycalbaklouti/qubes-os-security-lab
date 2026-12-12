import datetime
import hashlib
import hmac
import json
import re
import time
import urllib.error
import urllib.parse
import urllib.request
import xml.etree.ElementTree as ET


def _http(url, method='GET', headers=None, body=None, timeout=60):
    req = urllib.request.Request(url, data=body, method=method, headers=headers or {})
    try:
        with urllib.request.urlopen(req, timeout=timeout) as r:
            return r.status, r.read()
    except urllib.error.HTTPError as e:
        return e.code, e.read()


def _aws_creds():
    t = open('/home/user/aws', encoding='utf-8').read()
    return (re.search(r'key:\s*(\S+)', t).group(1),
            re.search(r'secret_access_key=(\S+)', t).group(1),
            re.search(r'region=(\S+)', t).group(1))


def aws_region():
    return _aws_creds()[2]


def aws(service, params=None, method='GET', body=b'', headers=None, region=None, host=None, path='/'):
    ak, sk, default_region = _aws_creds()
    region = region or default_region
    host = host or f'{service}.{region}.amazonaws.com'
    now = datetime.datetime.now(datetime.timezone.utc)
    amzdate, date = now.strftime('%Y%m%dT%H%M%SZ'), now.strftime('%Y%m%d')
    query = '&'.join(f'{urllib.parse.quote(str(k), safe="-_.~")}={urllib.parse.quote(str(v), safe="-_.~")}'
                     for k, v in sorted((params or {}).items()))
    payload_hash = hashlib.sha256(body).hexdigest()
    h = {'host': host, 'x-amz-date': amzdate, 'x-amz-content-sha256': payload_hash}
    h.update({k.lower(): v for k, v in (headers or {}).items()})
    signed = ';'.join(sorted(h))
    canonical = '\n'.join([method, path, query, ''.join(f'{k}:{h[k].strip()}\n' for k in sorted(h)), signed, payload_hash])
    scope = f'{date}/{region}/{service}/aws4_request'
    to_sign = '\n'.join(['AWS4-HMAC-SHA256', amzdate, scope, hashlib.sha256(canonical.encode()).hexdigest()])
    k = ('AWS4' + sk).encode()
    for part in (date, region, service, 'aws4_request'):
        k = hmac.new(k, part.encode(), hashlib.sha256).digest()
    h['authorization'] = (f'AWS4-HMAC-SHA256 Credential={ak}/{scope}, SignedHeaders={signed}, '
                          f'Signature={hmac.new(k, to_sign.encode(), hashlib.sha256).hexdigest()}')
    url = f'https://{host}{path}' + (f'?{query}' if query else '')
    return _http(url, method, {k: v for k, v in h.items() if k != 'host'}, body if method != 'GET' else None)


def _strip_ns(e):
    for el in e.iter():
        if '}' in el.tag:
            el.tag = el.tag.split('}', 1)[1]
    return e


def ec2(action, region=None, **params):
    status, raw = aws('ec2', {'Action': action, 'Version': '2016-11-15', **params}, region=region)
    root = _strip_ns(ET.fromstring(raw))
    if status != 200:
        msgs = [f'{x.findtext("Code")}: {x.findtext("Message")}' for x in root.iter('Error')]
        raise RuntimeError(f'{action} HTTP {status}: {"; ".join(msgs) or raw[:300]!r}')
    return root


def aws_json(service, target, body, region=None):
    status, raw = aws(service, method='POST', body=json.dumps(body).encode(), region=region,
                      headers={'content-type': 'application/x-amz-json-1.1', 'x-amz-target': target})
    data = json.loads(raw or b'{}')
    if status != 200:
        raise RuntimeError(f'{target} HTTP {status}: {str(data)[:300]}')
    return data


def _ovh_creds(path):
    t = open(path, encoding='utf-8').read()
    return (re.search(r'key:\s*(\S+)', t).group(1),
            re.search(r'app_secret=(\S+)', t).group(1),
            re.search(r'consumer_key=(\S+)', t).group(1),
            re.search(r'realm=(\S+)', t).group(1).rstrip('/') + '/1.0')


def ovh(method, path, body=None, cred='/home/user/ovh'):
    ak, secret, ck, base = _ovh_creds(cred)
    status, raw = _http(base + '/auth/time')
    ts = raw.decode().strip() if status == 200 else str(int(time.time()))
    url = base + path
    data = json.dumps(body) if body is not None else ''
    sig = '$1$' + hashlib.sha1('+'.join([secret, ck, method, url, data, ts]).encode()).hexdigest()
    status, raw = _http(url, method, {'X-Ovh-Application': ak, 'X-Ovh-Consumer': ck, 'X-Ovh-Timestamp': ts,
                                      'X-Ovh-Signature': sig, 'Content-Type': 'application/json'},
                        data.encode() if data else None)
    try:
        return status, json.loads(raw or b'null')
    except ValueError:
        return status, raw[:300].decode('utf-8', 'replace')


def vultr(method, path, body=None):
    key = open('/home/user/vultr', encoding='utf-8').read().strip()
    status, raw = _http('https://api.vultr.com/v2' + path, method,
                        {'Authorization': f'Bearer {key}', 'Content-Type': 'application/json'},
                        json.dumps(body).encode() if body is not None else None)
    try:
        return status, json.loads(raw or b'null')
    except ValueError:
        return status, raw[:300].decode('utf-8', 'replace')

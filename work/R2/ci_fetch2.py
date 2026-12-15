#!/usr/bin/env python3
"""Gentle GitLab CI fetch for lane R2 (anonymous; gitlab.com rate-limits bursts).

For each PR pipeline whose continuous-integration/pullrequest status failed: list the jobs,
save the log of every failed job (reusing logs already on disk), and look up the same job
names in the latest pipelines of the PR's base branch. One request every SPACING seconds;
a 429 is waited out once per request (bounded).
usage: ci_fetch2.py ci_items.json OUTDIR
"""
import json
import os
import re
import sys
import time
import urllib.error
import urllib.parse
import urllib.request

ITEMS, OUT = sys.argv[1], sys.argv[2]
SPACING = 8
API = 'https://gitlab.com/api/v4/projects/'
ANSI = re.compile(r'\x1b\[[0-9;?]*[A-Za-z]|\x1b\][^\x07\x1b]*(?:\x07|\x1b\\)|section_(?:start|end):\d+:[^\r\n]*?\r|\r')
ERR = re.compile(r'error|fail|traceback|fatal|denied|timed out|no space|not found|not reproducible', re.I)
last = [0.0]


def get(url, raw=False):
    for _ in range(3):
        wait = SPACING - (time.time() - last[0])
        if wait > 0:
            time.sleep(wait)
        last[0] = time.time()
        try:
            req = urllib.request.Request(url, headers={'User-Agent': 'r2-sweep'})
            with urllib.request.urlopen(req, timeout=60) as r:
                data = r.read()
            return data if raw else json.loads(data)
        except urllib.error.HTTPError as e:
            if e.code == 429:
                ra = int(e.headers.get('Retry-After') or 60)
                print(f'429 on {url} retry-after {ra}s', flush=True)
                if ra > 1800:
                    break
                time.sleep(ra + 5)
                continue
            return f'ERROR HTTP {e.code}'.encode() if raw else {'_error': f'HTTP {e.code}'}
        except Exception as e:
            print(f'error on {url}: {e!r}', flush=True)
            time.sleep(5)
    return b'ERROR gave up' if raw else {'_error': 'gave up'}


os.makedirs(OUT, exist_ok=True)
items = json.load(open(ITEMS))
summary = []
for it in items:
    m = re.match(r'https://gitlab\.com/(.+?)/-/pipelines/(\d+)', it['url'])
    proj, pid = m.group(1), int(m.group(2))
    pe = urllib.parse.quote(proj, safe='')
    pr = f"{it['repo']}#{it['n']}"
    print('== pipeline', pr, it['url'], flush=True)
    jobs = get(f'{API}{pe}/pipelines/{pid}/jobs?per_page=100&include_retried=true')
    rec = {'pr': pr, 'pipeline': it['url'], 'base': it['base'], 'jobs': []}
    if isinstance(jobs, dict):
        rec['jobs_error'] = jobs
        summary.append(rec)
        continue
    for j in jobs:
        rec['jobs'].append({'id': j['id'], 'name': j['name'], 'stage': j['stage'], 'status': j['status'],
                            'allow_failure': j.get('allow_failure'), 'failure_reason': j.get('failure_reason'),
                            'url': j['web_url'], 'retried': j.get('retried', False), 'sha': (j.get('commit') or {}).get('id'),
                            'ref': j.get('ref'), 'finished': j.get('finished_at')})
    failed = [j for j in rec['jobs'] if j['status'] == 'failed' and not j['retried']]
    for j in failed:
        fn = f"{OUT}/{it['repo'].split('/')[1]}-{it['n']}-job{j['id']}.log"
        if not (os.path.exists(fn) and os.path.getsize(fn) > 200):
            log = ANSI.sub('', get(f"https://gitlab.com/{proj}/-/jobs/{j['id']}/raw", raw=True).decode('utf-8', 'replace'))
            with open(fn, 'w') as f:
                f.write(log)
            print('   saved log', os.path.basename(fn), len(log), flush=True)
        lines = ANSI.sub('', open(fn, errors='replace').read()).splitlines()
        j['log'] = os.path.basename(fn)
        j['log_lines'] = len(lines)
        j['err_lines'] = [l for l in lines if ERR.search(l) and 'FLAGS=' not in l][-25:]
        j['tail'] = lines[-25:]
    names = {j['name'] for j in failed}
    rec['base_pipelines'] = []
    bp = get(f"{API}{pe}/pipelines?ref={urllib.parse.quote(it['base'])}&per_page=5&order_by=id&sort=desc")
    if isinstance(bp, dict):
        rec['base_error'] = bp
    else:
        for p in bp[:2]:
            bj = get(f"{API}{pe}/pipelines/{p['id']}/jobs?per_page=100")
            same = [] if isinstance(bj, dict) else [
                {'name': x['name'], 'status': x['status'], 'url': x['web_url'], 'allow_failure': x.get('allow_failure'),
                 'failure_reason': x.get('failure_reason')} for x in bj if x['name'] in names]
            rec['base_pipelines'].append({'id': p['id'], 'url': p['web_url'], 'status': p['status'],
                                          'created': p['created_at'], 'sha': p['sha'], 'same_jobs': same,
                                          'error': bj if isinstance(bj, dict) else None})
            if names and {s['name'] for s in same} >= names:
                break
    summary.append(rec)
    with open(f'{OUT}/ci-summary.json', 'w') as f:
        json.dump(summary, f, indent=1)

with open(f'{OUT}/ci-summary.json', 'w') as f:
    json.dump(summary, f, indent=1)
for rec in summary:
    print('=====', rec['pr'], rec['pipeline'], 'base', rec['base'])
    if 'jobs_error' in rec:
        print('  JOBS ERROR', rec['jobs_error'])
        continue
    for j in rec['jobs']:
        if j['status'] not in ('success', 'skipped', 'manual', 'created') and not j['retried']:
            print('  JOB', j['name'], j['status'], j.get('failure_reason'),
                  'allow_failure' if j['allow_failure'] else 'blocking', j['url'])
    for j in rec['jobs']:
        if 'err_lines' in j:
            print('  --- errors', j['name'], j['log'], j['log_lines'], 'lines')
            for line in j['err_lines'][-10:]:
                print('     ', line[:240])
    for p in rec.get('base_pipelines', []):
        print('  BASE', p['url'], p['status'], (p['created'] or '')[:16], (p['sha'] or '')[:10],
              [(s['name'], s['status'], 'allow_failure' if s['allow_failure'] else 'blocking') for s in p['same_jobs']])
    if 'base_error' in rec:
        print('  BASE ERROR', rec['base_error'])

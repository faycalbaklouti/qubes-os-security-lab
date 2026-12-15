
import json, os, sys, glob
def load(d):
    ev = [json.loads(l) for l in open(d+'/events.jsonl')]
    at = [json.loads(l) for l in open(d+'/atspi.jsonl')] if os.path.exists(d+'/atspi.jsonl') else []
    att = []
    for l in open(d+'/att.log'):
        p = l.split(None, 2)
        if len(p) == 3:
            att.append((float(p[0]), p[2].strip()))
    tr = json.load(open(d+'/trial.json'))
    vault = open(d+'/vault.txt').read().strip()
    journal = open(d+'/journal.txt').read()
    return ev, at, att, tr, vault, journal

def covered(order, prompt_id):
    """Fraction of the prompt frame area covered by windows stacked above it, plus who covers."""
    idx = [i for i, s in enumerate(order) if s['id'] == prompt_id]
    if not idx: return None, []
    i = idx[0]; p = order[i]
    px0, py0, px1, py1 = p['x'], p['y'], p['x'] + p['w'], p['y'] + p['h']
    import itertools
    grid = [[0]*(p['w']) for _ in range(p['h'])]
    who = []
    for s in order[i+1:]:
        x0, y0, x1, y1 = max(px0, s['x']), max(py0, s['y']), min(px1, s['x']+s['w']), min(py1, s['y']+s['h'])
        if x0 < x1 and y0 < y1:
            who.append((s.get('vm'), s.get('name'), s['or'], s['w'], s['h']))
            for yy in range(y0 - py0, y1 - py0):
                row = grid[yy]
                for xx in range(x0 - px0, x1 - px0):
                    row[xx] = 1
    tot = sum(sum(r) for r in grid)
    return tot / (p['w'] * p['h']), who

def analyse(d):
    ev, at, att, tr, vault, journal = load(d)
    t0 = ev[0]['t']
    res = {'name': tr['name'], 'att_args': tr['att'], 'policy_default_target': bool(tr.get('policy'))}
    prompt_creates = [a['t'] for a in at if a.get('type') == 'window:create' and a.get('name') == 'Operation execution']
    acts = [a['t'] for a in at if a.get('type') == 'window:activate' and a.get('name') == 'Operation execution']
    deacts = [a['t'] for a in at if a.get('type') == 'window:deactivate']
    sens = [(a['t'], a['d1']) for a in at if a.get('type') == 'object:state-changed:sensitive' and a.get('name') == 'OK']
    texts = [(round(a['t']-t0,3), a.get('text')) for a in at if a.get('type','').startswith('object:text-changed')]
    res['prompt_create'] = round(prompt_creates[0]-t0, 3) if prompt_creates else None
    res['prompt_activate_events'] = [round(x-t0,3) for x in acts]
    res['prompt_deactivate_events'] = [round(x-t0,3) for x in deacts]
    res['ok_sensitive_changes'] = [(round(t-t0,3), v) for t, v in sens]
    res['entry_text_changes'] = texts[-8:]
    xact = [e for e in ev if e['kind']=='prompt-focus']
    res['x_prompt_active'] = round(xact[0]['t']-t0,3) if xact else None
    inputs = [(round(e['t']-t0,3), e.get('key') or ('click@%d,%d' % (e['x'], e['y'])), e['why']) for e in ev if e['kind'] in ('input-key','input-click')]
    res['inputs'] = inputs[:6] + (['...%d more' % (len(inputs)-6)] if len(inputs) > 6 else [])
    # coverage of the prompt at each input time
    stacks = [(e['t'], e['order']) for e in ev if e['kind']=='stack']
    pid = None
    for t, order in stacks:
        for s in order:
            if s.get('name') == 'Operation execution' and s.get('vm') == 'dom0':
                pid = s['id']
    cov = []
    for e in ev:
        if e['kind'] in ('input-key','input-click'):
            prior = [o for t, o in stacks if t <= e['t']]
            if prior and pid:
                c, who = covered(prior[-1], pid)
                cov.append((round(e['t']-t0,3), None if c is None else round(c,3), [w[:3] for w in who]))
    res['prompt_coverage_at_inputs'] = cov
    res['att_log'] = [(round(t - t0, 3), m) for t, m in att]
    dec = [l.split('qrexec: ',1)[1] for l in journal.splitlines() if 'qubes.Filecopy' in l and 'e2e-exp-u50-att' in l]
    res['policy_decision'] = dec
    res['vault'] = vault
    return res

if __name__ == '__main__':
    root = sys.argv[1]
    out = []
    for d in sorted(glob.glob(root + '/*/')):
        try:
            out.append(analyse(d.rstrip('/')))
        except Exception as ex:
            out.append({'name': d, 'error': repr(ex)})
    json.dump(out, open(root + '/analysis.json', 'w'), indent=1)
    for r in out:
        print(json.dumps(r)[:1500])

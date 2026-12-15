import json, glob, os
runs = []
for b in ['20261215T041328Z', '20261215T045820Z', '20261215T050404Z']:
    for d in sorted(glob.glob('/srv/lanes/EXP-U65/tmp/runs/%s/*/' % b)):
        n = os.path.basename(d.rstrip('/'))
        if not (n.startswith('f0') or n.startswith('c0')) or n.startswith(('f04', 'f05', 'f06')):
            continue
        runs.append(d.rstrip('/'))
for d in runs:
    ev = [json.loads(l) for l in open(d + '/events.jsonl')]
    t0 = ev[0]['t']
    prompts = [e for e in ev if e['kind'] == 'prompt-mapped']
    target = [p for p in prompts if '_NET_WM_STATE_FOCUSED' in (p.get('net_wm_state') or [])]
    if not target:
        print(os.path.basename(d), 'no focused prompt'); continue
    p = target[-1]
    pmap = p['t']
    act = [e['t'] for e in ev if e['kind'] == 'active' and e.get('name') == 'Operation execution' and e['t'] >= pmap - 0.5]
    covered_t = None
    for e in ev:
        if e['kind'] != 'stack' or e['t'] < pmap - 0.2:
            continue
        order = e['order']
        idx = [i for i, s in enumerate(order) if s.get('name') == 'Operation execution']
        if not idx:
            continue
        above = [s for s in order[idx[-1] + 1:] if s.get('vm') == 'untrusted' and s['or'] == 1]
        if above:
            covered_t = e['t']; break
    fr = [(int(l.split('\t')[0]), float(l.split('\t')[1])) for l in open(d + '/frames.tsv')]
    inside = [(f, round(t - pmap, 3)) for f, t in fr if pmap <= t <= (covered_t or pmap)]
    att = []
    for l in open(d + '/att.log'):
        q = l.split(None, 2)
        if len(q) == 3:
            att.append((float(q[1]), q[2].strip()))
    fo = [t for t, m in att if m.startswith('focus-out win=main')]
    cm = [t for t, m in att if m.startswith('cover mapped')]
    qube_gap = round(cm[0] - max([t for t in fo if t <= cm[0]]), 1) if cm and fo and [t for t in fo if t <= cm[0]] else None
    stack_prev = max([e['t'] for e in ev if e['kind'] == 'stack' and e['t'] < (covered_t or 0)] or [pmap])
    print('%-48s prompt->focus %s ms | qube focus-out->cover %s ms | dom0 stack: cover above prompt %d ms after the map (previous snapshot %d ms) | frames inside that gap: %s' % (
        os.path.basename(d), [round((a - pmap) * 1000) for a in act][:1], qube_gap, round((covered_t - pmap) * 1000) if covered_t else -1,
        round((stack_prev - pmap) * 1000), inside))

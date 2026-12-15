import json, glob, os
from PIL import Image
ref = Image.open('/srv/lanes/EXP-U65/tmp/runs/20261215T041328Z/c03-chain-after-answered-prompt/frames/f00038.png').convert('RGB')
pts = [(x, y) for y in range(245, 510, 2) for x in range(439, 841, 2) if (lambda p: p[0] > 110 and p[1] < 90 and p[2] > 140)(ref.getpixel((x, y)))]
print('purple reference points', len(pts), 'bbox', min(p[0] for p in pts), min(p[1] for p in pts), max(p[0] for p in pts), max(p[1] for p in pts))
def drawn(im):
    return sum(1 for x, y in pts if (lambda p: p[0] > 110 and p[1] < 90 and p[2] > 140)(im.getpixel((x, y)))) > 0.6 * len(pts)
for b in ['20261215T041328Z', '20261215T045820Z', '20261215T050404Z']:
    for d in sorted(glob.glob('/srv/lanes/EXP-U65/tmp/runs/%s/*/' % b)):
        d = d.rstrip('/')
        ev = [json.loads(l) for l in open(d + '/events.jsonl')]
        prompts = [e for e in ev if e['kind'] == 'prompt-mapped']
        if not prompts:
            continue
        fr = [(int(l.split('\t')[0]), float(l.split('\t')[1])) for l in open(d + '/frames.tsv')]
        out = []
        for p in prompts:
            nxt = [q['t'] for q in prompts if q['t'] > p['t']]
            end = nxt[0] if nxt else p['t'] + 8
            first = None
            for n, t in fr:
                if p['t'] <= t <= end and drawn(Image.open(d + '/frames/f%05d.png' % n).convert('RGB')):
                    first = (n, round(t - p['t'], 2)); break
            focused = '_NET_WM_STATE_FOCUSED' in (p.get('net_wm_state') or [])
            out.append('prompt %s %s: first frame with the prompt drawn %s' % (p.get('n', 1), 'focused' if focused else 'not focused', first))
        print(os.path.basename(d), ' | '.join(out))

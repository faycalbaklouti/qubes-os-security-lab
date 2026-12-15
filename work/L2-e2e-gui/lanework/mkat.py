#!/usr/bin/python3
"""mkat.py <repo> <n> <name> <sha> <marker> <out.json> [--img file:caption ...] [--replace old=>new ...] [--blocks summary=path ...]"""
import json, sys
repo, n, name, sha, marker, out = sys.argv[1:7]
rest = sys.argv[7:]
P = f'proofs/{name}'
raw = f'https://github.com/faycalbaklouti/qubes-os-security-lab/raw/{sha}/{P}'
readme = f'https://github.com/faycalbaklouti/qubes-os-security-lab/blob/{sha}/{P}/README.md'
txt = open(f'proof/{name}/tested-paragraph.md').read().strip().replace('<PROOF_URL>', readme)
imgs, repl, blocks, mode = [], {}, [], None
for a in rest:
    if a in ('--img', '--replace', '--blocks'): mode = a; continue
    if mode == '--img': f, c = a.split(':', 1); imgs.append((f, c))
    elif mode == '--replace': o, nw = a.split('=>', 1); repl[o] = nw
    elif mode == '--blocks': s, p = a.split('=', 1); blocks.append({"summary": s, "path": f'{P}/{p}'})
if imgs:
    txt += "\n\n<details><summary>Screenshots and screen recording (full dom0 screen; other test qubes' windows share it)</summary>\n\n"
    for f, c in imgs:
        txt += f"{c}\n![{f}]({raw}/{f})\n\n"
    txt += "</details>"
spec = {"target": {"repo": repo, "number": int(n)}, "tracker_sha": sha,
        "intro": "Full traces of the live run (verbatim console output; lab host names removed):",
        "insert_text": txt, "insert_marker": marker, "blocks": blocks}
if repl: spec["replace"] = repl
json.dump(spec, open(out, 'w'), indent=1)
print(out)

#!/usr/bin/env python3
# mkbodies.py <tracker_sha_10621> <tracker_sha_10936>: fill planned/*.template.md into planned/*.md
import re, sys
LANE = '/srv/qubes-lab/runs/completion-20261212/IF2'
ansi = re.compile(r'\x1b\[[0-9;]*[A-Za-z]')
def fill(tpl, sha):
    s = open(f'{LANE}/planned/{tpl}.template.md').read().replace('{SHA}', sha)
    def trace(m):
        summary, rel = m.group(1).split('=', 1)
        text = ansi.sub('', open(f'/srv/qubes-lab/tracker/proofs/{rel}', encoding='utf-8', errors='replace').read()).replace('\r', '').rstrip('\n')
        return '<details><summary>' + summary + '</summary>\n\n```\n' + text + '\n```\n\n</details>'
    s = re.sub(r'\{TRACE:([^}]*)\}', trace, s)
    open(f'{LANE}/planned/{tpl}.md', 'w').write(s)
    body = s.split('---8<--- PR body below this line ---8<---\n', 1)[1]
    print(tpl, 'body chars:', len(body), 'details blocks:', body.count('<details>'), 'last line:', body.rstrip().splitlines()[-1])
fill('pr-qubes-core-agent-linux-10621', sys.argv[1])
fill('pr-qubes-linux-utils-10936', sys.argv[2])

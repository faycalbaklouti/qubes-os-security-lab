#!/usr/bin/python3
"""Fill the traces into the PR text: build_body.py TEMPLATE RUN_OUT_DIR HARNESS_DIR OUT"""

import re
import sys

template, run_dir, harness_dir, out = sys.argv[1:5]
sources = {
    'environment.log': run_dir + '/environment.log',
    'before-main.log': run_dir + '/before-main.log',
    'after-fix.log': run_dir + '/after-fix.log',
    'reverted.log': run_dir + '/reverted.log',
    'checks.log': run_dir + '/checks.log',
    'function-check.err': harness_dir + '/final-run.err',
    'function-check.md': harness_dir + '/final-table.md',
}


def fill(match):
    with open(sources[match.group(1)], errors='backslashreplace') as f:
        text = f.read().rstrip('\n')
    if '```' in text:
        sys.exit('a fence inside ' + match.group(1))
    return text


with open(template) as f:
    body = re.sub(r'\{\{([\w.-]+)\}\}', fill, f.read())
with open(out, 'w') as f:
    f.write(body)
visible = re.sub(r'<details>.*?</details>\n*', '', body, flags=re.S)
print('%d characters (GitHub limit 65536), %d visible words, %d folds'
      % (len(body), len(visible.split()), body.count('<details>')))

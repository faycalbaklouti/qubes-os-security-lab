#!/usr/bin/env python3
import re
import sys

PROOF = '/srv/lanes/EXP-U56-F01-WRITER/proof/xen__x86-fred-eretu-event-leak'
TEMPLATE = '/srv/lanes/EXP-U56-F01-WRITER/README.template.md'
DELIVERY = re.compile(r'Using (FRED|IDT) event delivery')


def lines_of(rel):
    with open(f'{PROOF}/{rel}', errors='strict', newline='') as fh:
        return [ln.rstrip('\r') for ln in fh.read().split('\n')]


def first(lines, pattern, start=0):
    for i in range(start, len(lines)):
        if re.search(pattern, lines[i]):
            return i
    sys.exit(f'pattern {pattern!r} not found')


def pick(rel, mode):
    ls = lines_of(rel)
    keep = [first(ls, DELIVERY.pattern)]
    if mode == 'xtf':
        a = first(ls, r'^--- Xen Test Framework ---')
        b = first(ls, r'^Test result:', a)
    elif mode == 'xdom':
        a = first(ls, r'^XDOM: receiver console')
        b = first(ls, r'^Test result:', a)
    elif mode == 'dom0':
        for pat in (r'^DOM0V: init on', r'^DOM0V: started dom0-victim', r'^dom0-victim:', r'^DOM0V: probe domU created'):
            keep.append(first(ls, pat))
        a = first(ls, r'^DOM0V: probe console')
        b = first(ls, r'^Test result:', a)
    else:
        sys.exit('bad mode ' + mode)
    keep += range(a, b + 1)
    out, prev = [], None
    for i in sorted(set(keep)):
        if prev is not None and i != prev + 1:
            out.append('[...]')
        out.append(ls[i])
        prev = i
    return '\n'.join(out)


def fold(match):
    summary, rel, mode = match.group(1), match.group(2), match.group(3)
    return (f'<details>\n<summary>{summary}</summary>\n\n'
            f'Excerpt of [`{rel}`]({rel}); `[...]` marks left-out lines.\n\n'
            f'```text\n{pick(rel, mode)}\n```\n</details>')


text = open(TEMPLATE).read()
text = re.sub(r'^\{\{FOLD\|([^|]+)\|([^|]+)\|([^}]+)\}\}$', fold, text, flags=re.M)
open(f'{PROOF}/README.md', 'w').write(text)
print('written', len(text))

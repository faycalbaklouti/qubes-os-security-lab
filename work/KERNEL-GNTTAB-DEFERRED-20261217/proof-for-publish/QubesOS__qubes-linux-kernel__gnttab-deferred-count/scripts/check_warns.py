import glob
import re
import sys

verbose = '-v' in sys.argv
for path in sorted(glob.glob('/root/gnttab-test/runs/*/dmesg.txt')):
    text = open(path, errors='replace').read()
    blocks = re.split(r'\n(?=.*-{12}\[ cut here \]-{12})', text)
    kinds = {}
    for b in blocks:
        if 'WARNING:' not in b:
            continue
        b = b.split('---[ end trace')[0]
        site = re.search(r'WARNING: \S+ at (\S+)', b)
        rax = re.search(r'RAX: ([0-9a-f]+)', b)
        irq = '<IRQ>' in b
        task = b.split('</IRQ>', 1)[-1] if irq else ''
        under = 'gnttab_add_deferred' if 'gnttab_add_deferred' in task else ('other task' if irq else 'no IRQ frame')
        comm = re.search(r'Comm: (\S+)', b)
        key = (site.group(1) if site else '?', rax.group(1) if rax else '?', under, comm.group(1) if comm else '?')
        kinds[key] = kinds.get(key, 0) + 1
        if verbose and under != 'gnttab_add_deferred':
            lines = [ln for ln in b.splitlines() if re.search(r'WARNING|Comm:|RAX:|<IRQ>|</IRQ>|<TASK>|call_timer_fn|run_timer|softirq|ksoftirqd|RIP: 0010', ln)]
            print('   ', path.split('/runs/')[1], '\n      ' + '\n      '.join(lines[:14]))
    for key, n in kinds.items():
        print(f'{path.split("/runs/")[1]}: {n} x site={key[0]} RAX={key[1]} under-IRQ={key[2]} comm={key[3]}')

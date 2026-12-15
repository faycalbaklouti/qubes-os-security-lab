#!/usr/bin/env python3
"""anaconda-addon#30: does black need the parentheses ryrona2 asked about? Runs black on the PR head file and on a variant without them."""
import os, subprocess, sys, urllib.request
D = '/srv/qubes-lab/runs/completion-20261212/R2/anaconda-addon-30'
os.makedirs(D, exist_ok=True)
sha, black = sys.argv[1], sys.argv[2]
url = f'https://raw.githubusercontent.com/QubesOS/qubes-anaconda-addon/{sha}/org_qubes_os_initial_setup/gui/spokes/qubes_os.py'
src = urllib.request.urlopen(url, timeout=60).read().decode()
old = "        self.qubes_data.allow_usb_keyboard = (\n            self.choice_allow_usb_keyboard.get_selected()\n        )\n"
new = "        self.qubes_data.allow_usb_keyboard = self.choice_allow_usb_keyboard.get_selected()\n"
assert old in src, 'wrapped block not found'
with open(f'{D}/qubes_os.head.py', 'w') as f:
    f.write(src)
with open(f'{D}/qubes_os.noparens.py', 'w') as f:
    f.write(src.replace(old, new))
print('head sha', sha)
print('one-line version length:', len(new.rstrip('\n')))
print(subprocess.run([black, '--version'], capture_output=True, text=True).stdout.strip())
for fn in ['qubes_os.head.py', 'qubes_os.noparens.py']:
    r = subprocess.run([black, '--check', '--diff', f'{D}/{fn}'], capture_output=True, text=True)
    print('=====', fn, 'black --check exit', r.returncode)
    print(r.stdout[-3000:])
    print(r.stderr[-800:])

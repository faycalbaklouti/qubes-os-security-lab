#!/usr/bin/env python3
import hashlib, subprocess, sys
KREL = open('/srv/lanes/USBIP-YL-V3/w/k/base/kernel.release').read().strip()
A = f'/srv/lanes/USBIP-YL-V3/w/k/base/mods/lib/modules/{KREL}/kernel/drivers/usb/usbip'
B = f'/srv/lanes/USBIP-YL-V3/w/k/inst-mainline-rebuild/lib/modules/{KREL}/kernel/drivers/usb/usbip'

def sections(path):
    out = subprocess.run(['readelf', '-W', '-S', path], capture_output=True, text=True).stdout
    names = []
    for line in out.splitlines():
        line = line.strip()
        if line.startswith('[') and ']' in line and not line.startswith('[Nr]'):
            parts = line.split(']', 1)[1].split()
            if parts and parts[1] != 'NULL':
                names.append(parts[0])
    res = {}
    for n in names:
        data = subprocess.run(['objcopy', '-O', 'binary', f'--only-section={n}', path, '/dev/stdout'], capture_output=True).stdout
        res[n] = hashlib.sha256(data).hexdigest()[:16]
    return res

for ko in ('usbip-core.ko', 'vhci-hcd.ko', 'usbip-host.ko'):
    a, b = sections(f'{A}/{ko}'), sections(f'{B}/{ko}')
    same = sorted(n for n in a if n in b and a[n] == b[n])
    diff = sorted(n for n in a if n in b and a[n] != b[n])
    only_a = sorted(set(a) - set(b))
    only_b = sorted(set(b) - set(a))
    print(f'{ko}: identical={len(same)} differ={diff} only_in_tree_build={only_a} only_M_build={only_b}')
    print('   code/data identical:', {n: (a.get(n) == b.get(n)) for n in ('.text', '.init.text', '.exit.text', '.rodata', '.data', '.bss', '.rodata.str1.1', '.rodata.str1.8') if n in a or n in b})

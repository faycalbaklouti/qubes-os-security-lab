TARGET = ('QubesOS/qubes-core-admin-linux', 250)
CACHE = '/tmp/opencode/CL-other/items/QubesOS__qubes-core-admin-linux__250.md'
NEW = '''`qubes-vm-update --just-print-progress`, whose output the updater GUI reads, has two problems. It takes any number at the end of a qube's stderr line as progress (`nan`, `inf`, `-3`, `250`), which can get that qube's update reported as failed. And it reprints every qube's bar, twice, whenever any qube's progress changes.

The reprinting costs the GUI a lot when many qubes report at once. Measured on an x86 server CPU (not in a qube), with the GUI's `read_stderrs()`/`handle_err_line()` on a GLib loop fed by the real bars (no GTK window; medians of 5 runs that differ by under 3 MiB):

| GUI side | main | this PR |
|---|---|---|
| 8 qubes sending 1000 values each at once: lines read | 128064 | 96 |
| same: idle callbacks queued | 256016 | 192 |
| same: peak RSS | 216 MiB | 49.5 MiB |
| one of 8 qubes alternating two values 5000 times: peak RSS | 152 MiB | 53 MiB |

Related to QubesOS/qubes-issues#10473 (not a fix); not seen in a real update.'''
def transform(b, h):
    first = b.split('\n\n', 1)[0]
    assert first.startswith('`qubes-vm-update --just-print-progress`, which the updater GUI reads')
    assert '128064' in first and '(one of 8 qubes alternating two values 5000 times: 152 vs 53 MiB)' in first
    return NEW + b[len(first):]

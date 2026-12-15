#!/usr/bin/env python3
"""Build the four final bodies from the K1a kits (clarity-judged)."""
import os
import re

HERE = os.path.dirname(os.path.abspath(__file__))
TRK = 'https://github.com/faycalbaklouti/qubes-os-security-lab'
SHA = {
    'i-1': 'c8e9380799b9b9636e563e3f0e7e6114e2964d9e',
    'i-4': '4d2d04ed392a8d3df8d9d85b4969076a5cfca147',
    'ss': '94b5a931f01d64176059886f718041956f58c39c',
    'kp': '5b3e3b4d4a0ed5e29e2f5946c0091e6de47eb7a8',
}
SUFFIX = {'i-1': '[bug:low]', 'i-4': '[bug:low]', 'ss': '[bug:low]', 'kp': '[bug:mid]'}
NAME = {
    'i-1': 'QubesOS__qubes-app-yubikey__empty-key-login',
    'i-4': 'QubesOS__qubes-app-linux-split-gpg__trusted-key',
    'ss': 'nil0x42__qubes-screenshooter__unstripped-send',
    'kp': 'codewhitesec__qubes-keepass__xfce-window-id',
}


def readme(k):
    return f'{TRK}/blob/{SHA[k]}/proofs/{NAME[k]}/README.md'


def raw(k, path):
    return f'{TRK}/raw/{SHA[k]}/proofs/{NAME[k]}/{path}'


def read(p):
    return open(os.path.join(HERE, p), encoding='utf-8').read()


def block(text, prefix, new_summary=None, intro=None, drop=None):
    """Return the <details> block whose summary starts with prefix."""
    m = re.search(r'<details><summary>' + re.escape(prefix) + r'.*?</summary>\n(.*?)\n</details>', text, re.S)
    if not m:
        raise SystemExit(f'block not found: {prefix}')
    inner = m.group(1)
    if drop:
        for rx in drop:
            inner, n = re.subn(rx, '', inner, flags=re.M | re.S)
            if not n:
                raise SystemExit(f'drop pattern not found in {prefix}: {rx}')
    summ = new_summary or re.search(r'<summary>(.*?)</summary>', m.group(0)).group(1)
    head = f'<details><summary>{summ}</summary>\n\n'
    if intro:
        head += intro + '\n\n'
    return head + inner.strip('\n') + '\n\n</details>'


def split_title(t):
    m = re.match(r'Title: (.*)\n\n', t)
    return m.group(1).strip(), t[m.end():]


def i1():
    title, body = split_title(read('i-1/pr-summary.md'))
    full = read('i-1/pr.md')
    body = body.replace('\nWritten with AI assistance.\n', '').rstrip() + '\n'
    old = 'no physical YubiKey or NitroKey was used. Log and scripts: <PROOF_URL>'
    assert body.count(old) == 1
    body = body.replace(old, 'no physical YubiKey or NitroKey was used. I also did not test lightdm or the screen '
                             'locker themselves, only the `yubikey` PAM stack they include.')
    body += f'''
Full log, test script, dom0 restore check and a container run with shellcheck: [proof README]({readme('i-1')})

{block(full, 'Before: shipped yk-auth', 'Before: shipped 1.3.1-1.fc41, all cases (Y = YubiKey, N = NitroKey3)')}
{block(full, 'After: patched build', 'After: RPM built from this branch, all cases')}
{block(full, 'Token stand-ins', 'Software stand-ins for ykchalresp and nitropy in the throwaway USB qube')}

Written with AI assistance.
'''
    return title, body


def i4():
    title, body = split_title(read('i-4/issue-summary.md'))
    full = read('i-4/issue.md')
    title = title.replace('[low priority] ', '')
    body = body.replace('\nWritten with AI assistance.\n', '').rstrip() + '\n'
    old = 'I ran these steps between real qubes on Qubes OS 4.3.2. Logs: <PROOF_URL>'
    assert body.count(old) == 1
    body = body.replace(old, f'I ran these steps between real qubes on Qubes OS 4.3.2 (real hardware). '
                             f'Logs and scripts, including the same run on a build of main: [proof README]({readme("i-4")})')
    act = 'It survives `gpg --update-trustdb`'
    assert body.count(act) == 1
    body = body.replace(act, '''From the run with the shipped 2.0.87:

```
$ [client B] qubes-gpg-client --status-fd 1 --verify < signed-by-third-party.asc | grep -E 'GOODSIG|TRUST_'
[GNUPG:] GOODSIG 69352036C6DF41CB Third Party <third@e2e.test>
[GNUPG:] TRUST_UNDEFINED 0 pgp
$ [client A] qubes-gpg-client --trusted-key 4235EAD2B9603E826202F6EC69352036C6DF41CB -k >/dev/null; echo $?
gpg: key 69352036C6DF41CB marked as ultimately trusted
...
exit 0
$ [client B] qubes-gpg-client --status-fd 1 --verify < signed-by-third-party.asc | grep -E 'GOODSIG|TRUST_'
[GNUPG:] GOODSIG 69352036C6DF41CB Third Party <third@e2e.test>
[GNUPG:] TRUST_ULTIMATE 0 pgp
```

''' + act)
    patch = f'{TRK}/blob/{SHA["i-4"]}/proofs/{NAME["i-4"]}/patch/0001-Disallow-trusted-key.patch'
    assert body.count('<PATCH_URL>') == 1
    body = body.replace('<PATCH_URL>', f'[0001-Disallow-trusted-key.patch]({patch})')
    selfcheck = [r'^### 5\. self-checks in the backend\n.*?(?=^### 6\.)',
                 r'^corrected check after clean-up:\n\(end of output\)\n',
                 r'^corrected check:\n4235EAD2B9603E826202F6EC69352036C6DF41CB\n\(end of output\)\n']
    note = '(The output of my own trust self-check script is left out here; it is in the raw log.)'
    b1 = block(full, 'Before: qubes-gpg-split 2.0.87',
               'Before: qubes-gpg-split 2.0.87 as shipped (reproduction, clean-up attempts, normal use)',
               intro=note, drop=selfcheck)
    b2 = block(full, 'After: build of the patch', 'With the patch (reproduction and normal use)', intro=note,
               drop=[r'^### 5\. self-checks in the backend\n.*?(?=^### 7\.)',
                     r'^corrected check:\n\(end of output\)\n'])
    b3 = block(full, 'After: patched backend, client A uses',
               'With the patch in the backend, client A using an unpatched client binary', intro=note,
               drop=[r'^corrected check:\n\(end of output\)\n?'])
    body += f'''
{b1}
{b2}
{b3}

Written with AI assistance.
'''
    return title, body


def ss():
    title, body = split_title(read('nil0x42__qubes-screenshooter/pr-summary.md'))
    full = read('nil0x42__qubes-screenshooter/pr.md')
    body = body.replace('\nWritten with AI assistance.\n', '').rstrip() + '\n'
    vid = re.search(r'\nWhole-screen recording of the run.*?<VIDEO:[^>]+>\n', body, re.S)
    assert vid
    body = body.replace(vid.group(0), '')
    for m in re.findall(r'<IMG_URL:([^>]+)>', body):
        body = body.replace(f'<IMG_URL:{m}>', raw('ss', m))
    body += f'''
Full log, test scripts, every whole-screen capture and received file, two screen recordings, a dom0 restore check and an Xvfb run of the same cases: [proof README]({readme('ss')})

{block(full, 'State B (no xwininfo)', 'No xwininfo: upstream, then this branch')}
{block(full, 'State C (no ImageMagick)', 'No ImageMagick: upstream, then this branch')}
{block(full, 'Environment and state A', 'Normal case, xwininfo and ImageMagick installed: upstream, then this branch')}

Written with AI assistance.
'''
    return title, body


def kp():
    title, body = split_title(read('codewhitesec__qubes-keepass/pr-summary.md'))
    full = read('codewhitesec__qubes-keepass/pr.md')
    body = body.replace('\nWritten with AI assistance.\n', '').rstrip() + '\n'
    vid = re.search(r'\nWhole-screen recording of both runs.*?<VIDEO:[^>]+>\n', body, re.S)
    assert vid
    body = body.replace(vid.group(0), '')
    for m in re.findall(r'<IMG_URL:([^>]+)>', body):
        body = body.replace(f'<IMG_URL:{m}>', raw('kp', m))
    after_note = ('Exit status 124 is the test harness timing out after 120 s: `qvm-run` keeps waiting for '
                  '`qubes-keepass.py` in the vault after the copy. Upstream behaves the same once it gets that far; '
                  'from a keyboard shortcut this runs in the background.')
    body += f'''
Full logs, test scripts, whole-screen captures and a screen recording: [proof README]({readme('kp')})

{block(full, 'Before: upstream script', 'Before: upstream script (bash -x), then the app qube clipboard')}
{block(full, 'After: patched script', 'After: this branch (bash -x), rofi, Return, clipboard, cleared after the timeout', intro=after_note)}
{block(full, 'Supporting: real xfwm4', 'xfwm4 and i3 under Xvfb in a Fedora 41 container (qvm-run stubbed)')}

Written with AI assistance.
'''
    return title, body


def check(name, title, body):
    left = re.findall(r'<PROOF_URL>|<IMG_URL[^>]*>|<VIDEO[^>]*>|<PATCH_URL>|<ISSUE>|\bperf2bm\b|<local-dispvm>', body)
    assert not left, (name, left)
    assert len(body) < 65000, (name, len(body))
    assert body.rstrip().endswith('Written with AI assistance.'), name
    assert body.count('<details>') == body.count('</details>'), name
    assert body.count('````') % 2 == 0, name


if __name__ == '__main__':
    os.makedirs(os.path.join(HERE, 'final'), exist_ok=True)
    for name, fn in (('i-1', i1), ('i-4', i4), ('ss', ss), ('kp', kp)):
        t, b = fn()
        t = re.sub(r'^\[low priority\] ', '', t) + ' ' + SUFFIX[name]
        assert re.search(r'\[(bug|sec|perf|feat):(low|mid|high)\]$', t)
        check(name, t, b)
        open(os.path.join(HERE, 'final', f'{name}.md'), 'w').write(f'Title: {t}\n\n{b}')
        print(name, len(b), t)

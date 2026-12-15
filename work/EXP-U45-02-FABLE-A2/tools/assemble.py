import hashlib
import re

W = '/srv/lanes/EXP-U45-02-FABLE-A2/work'
old_text = open(f'{W}/old/EXP-U45-02-FABLE/texts/pr-body.md').read()
start = old_text.index('\n<details>\n') + 1
end = old_text.rindex('\n</details>\n') + len('\n</details>')
folds = old_text[start:end]

LINK_LINES = [
    ('Log: [setup.log](PROOF_BASE/logs/setup.log).',
     'Logs in [logs/](PROOF_BASE/logs): `setup.log` and `no-collection.log`.'),
    ('Log: [arm-patched.log](PROOF_BASE/logs/arm-patched.log).',
     'Logs in [logs/](PROOF_BASE/logs): `arm-patched.log` up to the import, `prompt-*.out` for the prompt, '
     'then `arm-patched-cancel.log`, `arm-patched-accept.log` and `arm-patched-normal-use.log`.'),
    ('Complete logs: [main](PROOF_BASE/logs/full-main-test.log), [run 1](PROOF_BASE/logs/full-branch-run1-test.log), '
     '[run 2](PROOF_BASE/logs/full-branch-run2-test.log), [run 3](PROOF_BASE/logs/full-branch-run3-test.log).',
     'Complete logs in [logs/](PROOF_BASE/logs): `full-main-test.log`, `full-branch-run1-test.log` to '
     '`full-branch-run3-test.log`, and `full-runs-journal.log` for the journal excerpt.'),
    ('Complete outputs: [main](PROOF_BASE/lint/lint-main.txt), [this branch](PROOF_BASE/lint/lint-branch.txt).',
     'Complete outputs in [lint/](PROOF_BASE/lint): `lint-main.txt` and `lint-branch.txt`.'),
]
new_folds = folds
for old_line, new_line in LINK_LINES:
    assert new_folds.count(old_line) == 1, old_line
    new_folds = new_folds.replace(old_line, new_line)

head = open(f'{W}/texts/pr-body.head.md').read()
trailer = open(f'{W}/texts/pr-body.trailer.md').read()
body = head.rstrip('\n') + '\n\n' + new_folds + '\n\n' + trailer
open(f'{W}/texts/pr-body.md', 'w').write(body)

fence = re.compile(r'```\n.*?\n```', re.S)
print('trace blocks identical to the queued body:', fence.findall(folds) == fence.findall(new_folds),
      len(fence.findall(new_folds)))
print('fold lines changed:', sum(a != b for a, b in zip(folds.split('\n'), new_folds.split('\n'))),
      'line count equal:', folds.count('\n') == new_folds.count('\n'))
print('chars', len(body), 'visible head chars', len(head.split('<details>')[0]))
print('details open/close', body.count('<details>'), body.count('</details>'), 'summary', body.count('<summary>'))
for ph in ('PROOF_URL', 'PROOF_BASE', 'TRACKER_SHA'):
    print(ph, body.count(ph))
sha = '0' * 40
base = ('https://github.com/faycalbaklouti/qubes-os-security-lab/blob/' + sha
        + '/proofs/QubesOS__qubes-ansible-collections__split-gpg-import-prompt')
sub = body.replace('PROOF_URL', base + '/README.md').replace('PROOF_BASE', base).replace('TRACKER_SHA', sha)
print('after substitution chars', len(sub), 'margin to 65536:', 65536 - len(sub),
      '| with CRLF line ends:', len(sub) + sub.count('\n'))
print('sha256', hashlib.sha256(body.encode()).hexdigest())

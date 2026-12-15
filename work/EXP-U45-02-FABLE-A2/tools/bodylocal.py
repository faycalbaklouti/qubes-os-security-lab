W = '/srv/lanes/EXP-U45-02-FABLE-A2/work'
name = 'QubesOS__qubes-ansible-collections__split-gpg-import-prompt'
b = open(W + '/texts/pr-body.md').read()
b = b.replace('https://github.com/faycalbaklouti/qubes-os-security-lab/raw/TRACKER_SHA/proofs/' + name + '/', name + '/')
b = b.replace('PROOF_URL', name + '/README.md').replace('PROOF_BASE', name)
open(W + '/render-src/pr-body-local.md', 'w').write(b)
print('left placeholders:', [p for p in ('PROOF_URL', 'PROOF_BASE', 'TRACKER_SHA') if p in b])

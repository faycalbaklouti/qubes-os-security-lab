import os, glob
os.chdir('/srv/qubes-lab/tracker')
p = glob.glob('advisories/02-outside-threat-model-worth-fixing/55-*.md')[0]
s = open(p).read()
E = [('symlink leak end-to-end on both', 'symlink leak with the real tools (Corrected 12 Dec: in a private namespace with a stand-in for `qubesd`; dom0 was never contacted, so this is not a live-Qubes result) on both'),
     ('symlink extraction in `dom0`)', 'symlink extraction in `dom0`; Corrected 12 Dec: the chain was shown with the real `wyng` and `wyng-util-qubes` against a stand-in for `qubesd` in a private namespace, not on a live dom0)')]
for o, n in E:
    assert s.count(o) == 1, o
    s = s.replace(o, n)
open(p, 'w').write(s); print('ok')

import os
M='/srv/qubes-lab/runs/completion-20261212/MV2'
U={'mirage__qubes-mirage-firewall__242':('mirage__qubes-mirage-firewall__242-mv2','1c0ed8da6d579199d05ac99f1469cf76bd08cf8a'),
   'palainp__qubes-mirage-dnshole__13':('palainp__qubes-mirage-dnshole__13-mv2','0017c2be7d4b197ffffd770ff8ef942de654af20'),
   'mirage__mirage-qubes__84':('mirage__mirage-qubes__84-mv2','c3e82c0e8fc3087f0211b5ea65fa0f8423a4489e'),
   'reynir__qubes-mirage-ssh-agent__20':('reynir__qubes-mirage-ssh-agent__20-mv2','0dbef8665341b639fc1bbee240e1522edf7f7fbe')}
for d,(p,sha) in U.items():
    url='https://github.com/faycalbaklouti/qubes-os-security-lab/blob/%s/proofs/%s/README.md'%(sha,p)
    tr=open(os.path.join(M,'proof',p,'traces.md')).read()
    for f in os.listdir(os.path.join(M,'drafts',d)):
        fp=os.path.join(M,'drafts',d,f)
        if not f.endswith('.md'): continue
        s=open(fp).read()
        s=s.replace('<PROOF_URL>',url).replace('<TRACES>',tr)
        open(fp,'w').write(s)
        print(fp,len(s),'<' in s and ('<PROOF_URL>' in s or '<TRACES>' in s))
open(os.path.join(M,'drafts/mirage__qubes-mirage-firewall__242/title.txt'),'w').write('rules: apply specialtarget=dns limits when proto= is set [sec:mid]\n')
open(os.path.join(M,'drafts/mirage__mirage-qubes__84/title.txt'),'w').write('Fix read_line, clipboard decoding, 64-byte QubesDB paths and negative body sizes [bug:low]\n')
open(os.path.join(M,'drafts/reynir__qubes-mirage-ssh-agent__20/title.txt'),'w').write('Accept the Qubes 4.1+ service name and bound message length [bug:mid]\n')
open(os.path.join(M,'drafts/palainp__qubes-mirage-dnshole__13/title.txt'),'w').write('Enforce client source-IP anti-spoofing and inspect DNS first [bug:mid] (unchanged)\n')

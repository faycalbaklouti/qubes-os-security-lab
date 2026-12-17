
import hashlib,shutil,subprocess,sys
L="/srv/qubes-lab/runs/completion-20261212/EXP-U56-F01-WRITER-A2"
url="https://github.com/faycalbaklouti/qubes-os-security-lab/blob/30df593d4b5621e0f37277967c9616f3d70324d6/proofs/xen__x86-fred-eretu-event-leak/README.md"
p=L+'/PLAN.md'; s=open(p,encoding='utf-8').read()
reps=[("The judge checked an older origin/main (499ab267) and searched outside the ops mirror, so it missed the page.",
       "The judge checked on 15 December at 23:15 UTC (origin/main 499ab267). The page was published on 16 December at 00:48 UTC, after the hold."),
      ("(sha256 9116687215bc..., the item's proof_readme_sha256)",
       "(sha256 9116687215bc4e6df319361d8e40453974c3c4e2c666e52ddf280eda96ceefd0, the proof_readme_sha256 field of JUDGE-QUEUE/items/EXP-U56-F01-WRITER-A2.json)"),
      ("- Mail line 57: replace PROOF_URL with ",
       "- Mail: replace the single literal token PROOF_URL (alone on line 57; the hold says line 56) with ")]
for a,b in reps:
    assert s.count(a)==1,a
    s=s.replace(a,b)
open(p,'w',encoding='utf-8').write(s)
m=L+'/planned/xen-fred-eretu-mail.txt'
old=open(m,'rb').read()
assert hashlib.sha256(old).hexdigest()=='de38f03e9e148e43890a1dc26ad0363b4b38cdf2dc3a1ab2b9d95857469ddc6d'
assert old.count(b'PROOF_URL')==1 and old.count(b'\nPROOF_URL\n')==1
keep=L+'/planned/xen-fred-eretu-mail.txt.with-placeholder-de38f03e'
shutil.copy2(m,keep)
new=old.replace(b'\nPROOF_URL\n',('\n'+url+'\n').encode())
open(m,'wb').write(new)
print('new sha256',hashlib.sha256(new).hexdigest())
r=subprocess.run(['diff',keep,m],capture_output=True,text=True); print(r.stdout)

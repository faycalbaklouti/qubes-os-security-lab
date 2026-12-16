
import json,hashlib,os,sys
R='/srv/qubes-lab/runs/completion-20261212'; LD=R+'/PREJUDGE-20261216-1042-1'
bundles={'RESUBMIT-V3-core-qrexec-2-PR-257':'dc3fba3a2ecf0189b69159512acdbab6c08b30bff5760f09fe153e3aa02fde95','RESUBMIT-V3-desktop-linux-common-PR-83':'6864a0521f12b8338a9d5bbeaef28f479043f2e9cb65a6d5d30414e4a7804bc2','RESUBMIT-V3-desktop-linux-manager-PR-363':'becbd2038148d3814adde36225796b1df68a3b54d392f9314909af2f0782f57b','RESUBMIT-V3-desktop-linux-manager-PR-365':'e54185b7eb8e6671b6e0c6da550c24e50e9ca4b83df076bca9531939aa5d90e7','RESUBMIT-V3-desktop-linux-manager-PR-366':'9f32aa1b104331e78f271abea44652a26d6f335e80bbbc713bbfd07390a6cb36'}
sh=lambda p: hashlib.sha256(open(p,'rb').read()).hexdigest()
for f in sorted(os.listdir(LD+'/verdicts-staged')):
    i=f[:-5]; v=json.load(open(LD+'/verdicts-staged/'+f)); it=json.load(open(R+'/JUDGE-QUEUE/items/'+f))
    ok = sh(it['body_file'])==v['body_sha256']
    if i in bundles:
        b=[p for p in it['planned'] if p.endswith('.bundle')][0]
        ok = ok and sh(b)==bundles[i] and it['tree_hash']==v['tree_hash']
    if 'title_file' in it: ok = ok and open(it['title_file']).read().strip()==v['title']
    if not ok: print('MISMATCH',i); continue
    tmp=R+'/JUDGE-QUEUE/verdicts/.'+f+'.tmp'
    with open(tmp,'w') as o: json.dump(v,o,indent=1,ensure_ascii=False)
    os.rename(tmp, R+'/JUDGE-QUEUE/verdicts/'+f)
    print('installed',i,v['decision'])

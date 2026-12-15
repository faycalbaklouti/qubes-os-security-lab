import re,subprocess,sys,os
D='/tmp/opencode/JQ4-L2b'
def tf(sha,path):
    return subprocess.run(['ssh','-o','BatchMode=yes','-o','ControlMaster=no','-o','ControlPath=none','aws',f'git -C /srv/qubes-lab/tracker show {sha}:{path}'],check=True,capture_output=True,timeout=120).stdout.decode('utf-8','replace').rstrip('\n')
def rep(m):
    sha,path=m.group(1),m.group(2)
    t=tf(sha,path)
    fence='````' if '```' in t else '```'
    return f'{fence}text\n{t}\n{fence}'
for k in sys.argv[1:]:
    src=open(f'{D}/tpl/{k}.md').read()
    out=re.sub(r'\{\{TRACE:([0-9a-f]+):([^}]+)\}\}',rep,src)
    open(f'{D}/new/{k}.md','w').write(out)
    o=out.count('<details>');c=out.count('</details>')
    print(k,len(out),'details',o,c,'last:',out.rstrip().splitlines()[-1])

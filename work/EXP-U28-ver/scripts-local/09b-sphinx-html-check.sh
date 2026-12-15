#!/bin/bash
cd /srv/qubes-lab/runs/completion-20261212/EXP-U28-ver/sphinx
head -12 ../logs/09-sphinx-strict.txt
echo "== strict logs: any WARNING/ERROR lines"
grep -n -E "WARNING|ERROR" strict-base.log strict-all.log | head
python3 - <<'PY'
import re, html
def body(p):
    return open(p, encoding='utf-8').read()
a = body('strict-all/html/user/how-to-guides/how-to-back-up-restore-and-migrate.html')
m = re.search(r'<div class="admonition important">(.*?)</div>', a, re.S)
print('== migration note markup:'); print(re.sub(r'\s+', ' ', m.group(1))[:900] if m else 'NOT FOUND')
v = body('strict-all/html/project-security/verifying-signatures.html')
hl = re.findall(r'<span class="hll">(.*?)</span>\n', v, re.S)
print('== highlighted lines on the patched signatures page:')
for h in hl: print('   ', html.unescape(re.sub(r'<[^>]+>', '', h))[:160])
vb = body('strict-base/html/project-security/verifying-signatures.html')
hl = re.findall(r'<span class="hll">(.*?)</span>\n', vb, re.S)
print('== highlighted lines on the base signatures page:')
for h in hl: print('   ', html.unescape(re.sub(r'<[^>]+>', '', h))[:160])
f = body('strict-all/html/user/security-in-qubes/firewall.html')
for pat in [r'The <code[^>]*><span class="pre">\+444</span></code> argument limits.*?</p>', r'<div class="admonition note">.*?When you limit.*?</div>']:
    m = re.search(pat, f, re.S)
    print('== firewall markup:', re.sub(r'\s+', ' ', re.sub(r'<[^>]+>', '', m.group(0)))[:500] if m else 'NOT FOUND ' + pat[:40])
b = body('strict-all/html/user/how-to-guides/backup-emergency-restore-v4.html')
i = b.find('All parts verified')
print('== emergency restore step 8 block (text):'); print(html.unescape(re.sub(r'<[^>]+>', '', b[i-700:i+900])))
PY

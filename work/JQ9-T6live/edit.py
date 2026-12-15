import re
T='/srv/qubes-lab/tracker/'
P='https://github.com/faycalbaklouti/qubes-os-security-lab/blob/'
p17=P+'83ea9210321f4302e87897c9b4f2aa301dea135f/proofs/t6-live__stubdom-viewer-disconnect/README.md'
p05=P+'8c6daa1d58d08155333e09d0f3faf356d856a4a0/proofs/t6-live__stubdom-xen-pt-patch0005/README.md'
psalt=P+'c4e22c89503f85c1f35340549aa53654f429cf3b/proofs/t6-live__mgmt-salt-disp-mgmt-name-collision/README.md'
iss='https://github.com/QubesOS/qubes-issues/issues/11403'
f=T+'docs/not-sent-accounting-2026-12-12.md'
s=open(f).read()
def rep(a,b):
    global s
    assert s.count(a)==1,a[:80]; s=s.replace(a,b)
rep("viewer disconnect | Not sent; would justify a submission | ","viewer disconnect | Not sent: refuted live (corrected 12 Dec) | ")
rep("Without that, it is a crash after an admin action. |",
 "Without that, it is a crash after an admin action. **Corrected 12 Dec:** the live run did not reproduce it. On bare-metal R4.3, 10 viewer kills (5 TERM, 5 KILL) during continuous console redraws per build: the shipped, rebuilt stock and patched stubdomains all kept the qube running and attached a new viewer, 10/10 each. Stock logs `viewer disconnected, waiting for new connection`, never `EOF`. Nothing to send ([proof]("+p17+")). |")
rep("`Patch0005` | Not sent; `Patch0005` would justify a submission | ",
 "`Patch0005` | `Patch0005`: filed as minor issue [`qubes-issues#11403`]("+iss+") (corrected 12 Dec); the rest not sent | ")
rep("and patched writes the right one. |",
 "and patched writes the right one. **Corrected 12 Dec:** reproduced live on real VT-d hardware (bare-metal R4.3, onboard xHCI passed to an HVM qube). With the stock stubdomain, a 4-byte BAR0 write with decode on reads back the new address while the device still answers at the old one (`old=0x01200080 new=0xffffffff`) until `COMMAND` is rewritten; cache line size, interrupt line and `COMMAND` read back host-merged values (`0x00`/`0x10`/`0x0102` instead of `0x10`/`0x0b`/`0x0002`). The fixed build remaps at once; normal use works with both. Guest-only, no security impact. Filed as minor issue [`qubes-issues#11403`]("+iss+"), no PR; `main` has the same line but was not tested ([proof]("+p05+")). |")
rep("would show whether that is more than a mixed-up Salt run. |",
 "would show whether that is more than a mixed-up Salt run. **Corrected 12 Dec:** closed as low impact, not sent. `qubesctl` applies TemplateVMs first and other targets in a second pool, so `whonix-workstation-18` and `whonix-workstation-18-dvm` never share a disposable (3/3 runs correct). Two targets of the same class with a common prefix make the second fail cleanly with `already exists` and leave the first correct, with no mixed state (3/3) ([proof]("+psalt+")). |")
open(f,'w').write(s)
c=T+'verification/maintainer-triage/check_index.py'
t=open(c).read()
a="*range(11371, 11401)}"
assert t.count(a)==1; t=t.replace(a,"*range(11371, 11401), 11403}"); open(c,'w').write(t)
import json
j=T+'verification/maintainer-triage/github-issues-2026-12-12.json'
d=json.load(open(j))
if not any(i['number']==11403 for i in d['issues']):
    d['issues'].append({"number":11403,"state":"open","title":"stubdom xen_pt: 4-byte config writes skip the save-back in Patch0005 (1 << 32) [bug:low]","html_url":iss,"created_at":"2026-12-12T16:14:51Z","updated_at":"2026-12-12T16:14:51Z","labels":["P: minor"]})
    d['issue_count']=len(d['issues'])
open(j,'w').write(json.dumps(d,indent=2,ensure_ascii=False)+'\n')

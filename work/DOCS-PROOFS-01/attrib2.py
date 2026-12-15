import json,sys,re
d = json.load(open('/srv/qubes-lab/runs/completion-20261212/RESUBMIT-ATTRIB/attribution.json'))
dirs = sys.argv[1:]
found = {}
lanes = {}
for x in d['attribution']:
    for step, lst in x.get('steps', {}).items():
        if not isinstance(lst, list): continue
        for e in lst:
            if not isinstance(e, dict): continue
            lane = str(e.get('session_or_lane'))
            lname = lane.split(' [')[0]
            if e.get('model') and e.get('share') is not None:
                lanes.setdefault(lname, {}).setdefault(e['model'], set()).add(e.get('share'))
            b = str(e.get('basis')) + ' ' + str(e.get('evidence'))
            for dname in dirs:
                if ('proofs/' + dname + ' ') in b + ' ' or ('proofs/' + dname + ')') in b or b.rstrip().endswith('proofs/' + dname):
                    found.setdefault(dname, set()).add((x['item'], step, e.get('model'), e.get('share'), lname))
for dname in dirs:
    print('==', dname)
    for t in sorted(found.get(dname, []), key=str): print('    ', t)
print()
print('LANE -> models (from all attribution entries):')
for l in sorted(lanes):
    if re.match(r'^(L5|L4|L8|EXP-U(8|9|12|13|15|25)|K2|J4|I3|QUBSD|B2F|TR-|JQ)', l):
        print('   ', l, {m: sorted(s, key=str) for m, s in lanes[l].items()})

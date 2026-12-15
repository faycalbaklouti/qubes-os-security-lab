
import glob, json, os
W = '/srv/lanes/USBIP-YL-V2/w'
res = {}
for p in sorted(glob.glob(f'{W}/logs/runs/*/result.json')):
    r = json.load(open(p))
    res[f"{r['tag']}__{r['test']}__r{r['rep']}"] = r
json.dump(res, open(f'{W}/logs/results.json', 'w'), indent=1)
print(len(res), 'runs in results.json')

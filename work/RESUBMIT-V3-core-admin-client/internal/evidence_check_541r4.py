
import json, os, re, sys
folder = sys.argv[1]
text = open(os.path.join(folder, 'README.md'), errors='replace').read()
refs = set()
for m in re.finditer(r'\]\(([^)\s]+)\)', text):
    t = m.group(1).split('#', 1)[0]
    if t and not re.match(r'[a-z][a-z0-9+.-]*:', t) and not t.startswith(('/', '../')):
        refs.add(t)
for m in re.finditer(r'`((?:logs|traces|screenshots|raw|captures|video)/[^`\s]+)`', text):
    refs.add(m.group(1).rstrip('.,;:'))
print("REFS", len(refs), sorted(refs))
print("MISSING", json.dumps(sorted(r for r in refs if not os.path.exists(os.path.normpath(os.path.join(folder, r))))))

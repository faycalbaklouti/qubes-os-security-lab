import json, re, sys
sys.stdout.reconfigure(errors='backslashreplace')
rows = [json.loads(l) for l in open(sys.argv[1])]
print('| archive | main 75ca7bdb | patched | as expected |')
print('|---|---|---|---|')
def short(text):
    # a long run of one character would make the table too wide to read;
    # the case name says how long the run is
    return re.sub(r'(.)\1{15,}', lambda m: m.group(1) * 8 + '...', text)
def cell(r):
    bits = [r['outcome'] if r['outcome'] != 'published' else 'published (%d entries)' % r['entries']]
    if r['outcome'] != 'published' and r['build_dir'] != 'absent':
        bits.append('build dir left: %s, %d entries' % (r['build_dir'], r['entries']))
    if r['build_dir'].startswith('link'):
        bits.append('build dir is a ' + r['build_dir'])
    if r['outside_changed']:
        bits.append('OUTSIDE FILES MOVED')
    if r['links_leaving_their_directory']:
        bits.append('links: ' + ', '.join('%s -> %s' % tuple(x) for x in r['links_leaving_their_directory'][:3]).replace('|', '/'))
    if r['left_behind']:
        bits.append('left behind: %s' % r['left_behind'])
    return short('; '.join(bits))
for r in rows:
    extra = ''
    if r['patched']['outcome'] == 'published':
        extra = ' (%d differences from main)' % r['tree_differences_from_main']
    print('| %s | %s | %s%s | %s |' % (r['case'], cell(r['main']), cell(r['patched']), extra, 'yes' if r['patched_as_expected'] else 'NO'))

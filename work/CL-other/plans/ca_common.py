import re
def slim(b, excerpt):
    blocks = list(re.finditer(r'<details><summary>(.*?)</summary>.*?</details>\n?', b, re.S))
    links = {}
    for m in blocks:
        s = m.group(1)
        if s.startswith(('Build:', 'Setup:', 'Restore')):
            links[s.split(':')[0].split(' ')[0]] = re.search(r'Full file: (\S+)', m.group(0)).group(1)
    assert set(links) == {'Build', 'Setup', 'Restore'}, links
    for m in reversed(blocks):
        if m.group(1).startswith(('Build:', 'Setup:', 'Restore')):
            b = b[:m.start()] + b[m.end():]
    intro = 'Full traces of the end-to-end runs (verbatim; lab host names removed):'
    assert b.count(intro) == 1
    extra = (f'How the RPMs were built, the versions and file hashes, and the restore of the stock packages afterwards: '
             f'[build]({links["Build"]}), [setup]({links["Setup"]}), [restore]({links["Restore"]}).')
    b = b.replace(intro, excerpt.rstrip('\n') + '\n\n' + intro + '\n\n' + extra, 1)
    b = re.sub(r'\n{4,}', '\n\n\n', b)
    return b

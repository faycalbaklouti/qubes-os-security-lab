#!/usr/bin/python3
import html.parser
import sys


class Pre(html.parser.HTMLParser):
    def __init__(self):
        super().__init__()
        self.blocks, self.depth = [], 0

    def handle_starttag(self, tag, attrs):
        if tag == 'pre':
            self.depth += 1
            self.blocks.append('')

    def handle_endtag(self, tag):
        if tag == 'pre':
            self.depth -= 1

    def handle_data(self, data):
        if self.depth:
            self.blocks[-1] += data


def blocks(path):
    p = Pre()
    p.feed(open(path, encoding='utf-8').read())
    return p.blocks


mode, path = sys.argv[1], sys.argv[2]
found = blocks(path)
if mode == 'count':
    print(len(found))
elif mode == 'restore':
    for b in found:
        if 'scrypt dec -P qubes.xml.000.enc' in b or "private.img.*.enc" in b:
            for line in b.rstrip('\n').split('\n'):
                print('    ' + line)
            print()
elif mode == 'firewall':
    for b in found:
        for line in b.split('\n'):
            if line.strip().startswith('qubes.ConnectTCP'):
                print('    ' + ' '.join(line.split()))

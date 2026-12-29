#!/usr/bin/env python3
"""Print C function definitions, struct blocks or single lines from a source file.

Used by the harnesses so they compile the driver source itself instead of a
hand-written copy.

  extract_c.py FILE --fn NAME [--fn NAME ...]     whole function definitions
  extract_c.py FILE --fn-opt NAME                 the same, silently skipped when the file has no NAME
  extract_c.py FILE --struct HEADER               'HEADER {' ... '};' block, or
                                                  a 'typedef struct _X {' ... '} X, *PX;' block
  extract_c.py FILE --line REGEX                  every line that matches REGEX
"""
import re
import sys


def function(lines, name):
    pat = re.compile(r'^(?:[A-Za-z_][\w \t\*]*[ \t\*])?' + re.escape(name) + r'\s*\(')
    for i, line in enumerate(lines):
        if not pat.match(line) or line.rstrip().endswith(';'):
            continue
        start = i
        while start > 0:
            prev = lines[start - 1].rstrip()
            if (not prev or prev.endswith(';') or prev.endswith('}') or
                    prev.startswith('#') or prev.startswith('/') or prev.startswith(' *')):
                break
            start -= 1
        end = i
        while lines[end].rstrip() != '}':
            end += 1
        return lines[start:end + 1]
    raise SystemExit('function %s not found' % name)


def block(lines, header):
    for i, line in enumerate(lines):
        if line.startswith(header):
            end = i
            while not re.match(r'^\}.*;\s*$', lines[end]):
                end += 1
            return lines[i:end + 1]
    raise SystemExit('block %s not found' % header)


def main(argv):
    path = argv[1]
    lines = open(path, encoding='utf-8', errors='replace').read().split('\n')
    out = []
    i = 2
    while i < len(argv):
        kind, arg = argv[i], argv[i + 1]
        i += 2
        if kind == '--fn':
            out += function(lines, arg) + ['']
        elif kind == '--fn-opt':
            try:
                out += function(lines, arg) + ['']
            except SystemExit:
                pass
        elif kind == '--struct':
            out += block(lines, arg) + ['']
        elif kind == '--line':
            out += [l for l in lines if re.search(arg, l)]
        else:
            raise SystemExit('bad option ' + kind)
    sys.stdout.write('\n'.join(out) + '\n')


main(sys.argv)

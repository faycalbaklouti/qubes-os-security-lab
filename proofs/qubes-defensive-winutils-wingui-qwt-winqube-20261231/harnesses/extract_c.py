#!/usr/bin/env python3
"""Print C function definitions, struct blocks, macros or single lines from a source file.

The harnesses compile the shipped source instead of a hand-written copy of it.

  extract_c.py FILE --fn NAME [--fn NAME ...]     whole function definitions
  extract_c.py FILE --fn-opt NAME                 the same, silently skipped when the file has no NAME
  extract_c.py FILE --struct HEADER               'HEADER {' ... '};' block, or
                                                  a 'typedef struct _X {' ... '} X, *PX;' block
  extract_c.py FILE --struct-opt HEADER           the same, silently skipped when the file has no HEADER
  extract_c.py FILE --macro NAME                  a #define NAME, with its backslash continuations
  extract_c.py FILE --line REGEX                  every line that matches REGEX

The file is read as bytes and decoded as latin-1, and carriage returns are
dropped, so a file with CRLF line ends gives the same output as with LF.
"""
import re
import sys


def is_definition(lines, i):
    """True if the declaration that starts at line i has a body: a '{' comes before any ';'."""
    for line in lines[i:]:
        for ch in line.split('//')[0]:
            if ch == '{':
                return True
            if ch == ';':
                return False
    return False


def function(lines, name):
    pat = re.compile(r'^(?:[A-Za-z_][\w \t\*]*[ \t\*])?' + re.escape(name) + r'\s*\(')
    for i, line in enumerate(lines):
        if not pat.match(line) or not is_definition(lines, i):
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


def macro(lines, name):
    pat = re.compile(r'^\s*#\s*define\s+' + re.escape(name) + r'\b')
    for i, line in enumerate(lines):
        if pat.match(line):
            end = i
            while lines[end].rstrip().endswith('\\'):
                end += 1
            return lines[i:end + 1]
    raise SystemExit('macro %s not found' % name)


def main(argv):
    path = argv[1]
    text = open(path, 'rb').read().decode('latin-1').replace('\r', '')
    lines = text.split('\n')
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
        elif kind == '--struct-opt':
            try:
                out += block(lines, arg) + ['']
            except SystemExit:
                pass
        elif kind == '--macro':
            out += macro(lines, arg) + ['']
        elif kind == '--line':
            out += [l for l in lines if re.search(arg, l)]
        else:
            raise SystemExit('bad option ' + kind)
    sys.stdout.write('\n'.join(out) + '\n')


main(sys.argv)

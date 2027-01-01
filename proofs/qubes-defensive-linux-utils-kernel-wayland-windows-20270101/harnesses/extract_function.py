"""Print one function definition from a C source file, unchanged.

usage: extract_function.py FILE NAME

The definition starts at the line that holds NAME followed by "(" after a
return type at the start of the line, and ends at the first line that is just
"}". Used where compiling the whole file would need a full toolchain SDK, so
the check compiles the real function body against small stand-in types.
"""
import re
import sys


def main(path, name):
    with open(path, encoding='utf-8', newline='') as source:
        text = source.read()
    start = re.search(r'^(?:static\s+|__declspec\([^)]*\)\s*)*[A-Za-z_][\w\s\*]*?\b%s\(' % re.escape(name), text, re.M)
    if start is None:
        sys.exit('function %s not found in %s' % (name, path))
    end = re.compile(r'^\}\r?$', re.M).search(text, start.start())
    if end is None:
        sys.exit('end of %s not found in %s' % (name, path))
    sys.stdout.write(text[start.start():end.end()] + '\n')


main(sys.argv[1], sys.argv[2])

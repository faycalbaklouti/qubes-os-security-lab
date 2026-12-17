#!/usr/bin/python3
import json, socket, sys, time

SHIFTED = {'_': 'minus', '|': 'backslash', '>': 'dot', '<': 'comma', '&': '7', '"': 'apostrophe', '$': '4',
           ':': 'semicolon', '*': '8', '(': '9', ')': '0', '!': '1', '@': '2', '#': '3', '%': '5', '^': '6',
           '+': 'equal', '?': 'slash', '{': 'bracket_left', '}': 'bracket_right', '~': 'grave_accent'}
PLAIN = {' ': 'spc', '\n': 'ret', '-': 'minus', '=': 'equal', ';': 'semicolon', '/': 'slash', '.': 'dot',
         ',': 'comma', "'": 'apostrophe', '\\': 'backslash', '[': 'bracket_left', ']': 'bracket_right', '`': 'grave_accent'}

def connect(path):
    s = socket.socket(socket.AF_UNIX)
    s.connect(path)
    f = s.makefile('rw')
    f.readline()
    cmd(f, {'execute': 'qmp_capabilities'})
    return f

def cmd(f, obj):
    f.write(json.dumps(obj) + '\n')
    f.flush()
    while True:
        r = json.loads(f.readline())
        if 'return' in r or 'error' in r:
            return r

def keys(f, names):
    return cmd(f, {'execute': 'send-key', 'arguments': {'keys': [{'type': 'qcode', 'data': n} for n in names], 'hold-time': 60}})

def typechar(f, c):
    if c.isalpha():
        return keys(f, ['shift', c.lower()] if c.isupper() else [c])
    if c.isdigit():
        return keys(f, [c])
    if c in PLAIN:
        return keys(f, [PLAIN[c]])
    if c in SHIFTED:
        return keys(f, ['shift', SHIFTED[c]])
    raise SystemExit('no key for %r' % c)

f = connect(sys.argv[1])
mode = sys.argv[2]
if mode == 'keys':
    print(keys(f, sys.argv[3].split('-')))
elif mode == 'text':
    for c in sys.argv[3].replace('\\n', '\n'):
        r = typechar(f, c)
        if 'error' in r:
            raise SystemExit(r)
        time.sleep(0.03)
    print('typed', len(sys.argv[3]))
elif mode == 'screendump':
    print(cmd(f, {'execute': 'screendump', 'arguments': {'filename': sys.argv[3]}}))

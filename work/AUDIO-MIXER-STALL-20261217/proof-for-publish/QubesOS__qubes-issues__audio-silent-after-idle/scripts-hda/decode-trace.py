#!/usr/bin/python3
# Decode an ftrace dump of the hda events into one line per event: time, event,
# and for codec verbs the node, the verb name and the payload, pairing each
# GET_POWER_STATE with the codec's answer (setting and actual power state).
# Usage: decode-trace.py TRACE [--power]   (--power keeps only power-state
# verbs, runtime PM and PCM open/close/trigger)
import re
import sys

VERBS = {0x705: 'SET_POWER_STATE', 0xf05: 'GET_POWER_STATE', 0x706: 'SET_CHANNEL_STREAMID',
         0xf06: 'GET_CONV', 0x707: 'SET_PIN_WIDGET_CONTROL', 0xf07: 'GET_PIN_WIDGET_CONTROL',
         0xf00: 'PARAMETERS', 0x2: 'SET_STREAM_FORMAT', 0xa: 'GET_STREAM_FORMAT',
         0x3: 'SET_AMP_GAIN_MUTE', 0xb: 'GET_AMP_GAIN_MUTE'}
PS = {0: 'D0', 1: 'D1', 2: 'D2', 3: 'D3', 4: 'D3cold'}
power_only = '--power' in sys.argv
line_re = re.compile(r'\s(\d+\.\d+): (\w+): (.*)$')
pending = None
for line in open(sys.argv[1]):
    m = line_re.search(line)
    if not m:
        continue
    t, ev, rest = m.groups()
    if ev == 'hda_send_cmd':
        val = int(re.search(r'val=0x([0-9a-f]+)', rest).group(1), 16)
        nid = (val >> 20) & 0x7f
        if (val >> 16) & 0x7 == 0x7:
            verb, payload = (val >> 8) & 0xfff, val & 0xff
        else:
            verb, payload = (val >> 8) & 0xf00, val & 0xffff
            verb >>= 8
        name = VERBS.get(verb, 'verb 0x%x' % verb)
        pending = (name, nid)
        if power_only and 'POWER' not in name:
            continue
        extra = ' -> %s' % PS.get(payload, payload) if name == 'SET_POWER_STATE' else ''
        print('%s send nid 0x%02x %s payload 0x%x%s' % (t, nid, name, payload, extra))
    elif ev == 'hda_get_response':
        val = int(re.search(r'val=0x([0-9a-f]+)', rest).group(1), 16)
        if pending and pending[0] == 'GET_POWER_STATE':
            print('%s resp nid 0x%02x GET_POWER_STATE = 0x%08x (setting %s, actual %s)' % (
                t, pending[1], val, PS.get(val & 0xf, val & 0xf), PS.get((val >> 4) & 0xf, (val >> 4) & 0xf)))
        elif not power_only:
            print('%s resp 0x%08x' % (t, val))
    else:
        print('%s %s %s' % (t, ev, rest.strip()))

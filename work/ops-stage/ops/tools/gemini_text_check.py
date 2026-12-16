"""Usage on a lane host, script on ssh stdin: python3 - LANE AWS_PATH [patch]. Prints OK or FAIL.

FAIL when a line of the text (only added lines with `patch`) appears in the arguments of a Gemini tool call in the
lane: text Gemini wrote. A Gemini read puts the text in the tool result instead, so it does not count. Also FAIL when
the lane has no transcript on this host: then nobody can tell which model wrote the text.
"""
import glob
import json
import subprocess
import sys


def strings(value):
    if isinstance(value, str):
        yield value
    elif isinstance(value, dict):
        for v in value.values():
            yield from strings(v)
    elif isinstance(value, list):
        for v in value:
            yield from strings(v)


def main():
    lane, path = sys.argv[1], sys.argv[2]
    patch = sys.argv[3:] == ['patch']
    text = subprocess.run(['ssh', '-o', 'BatchMode=yes', 'aws', 'cat', path], capture_output=True, text=True, check=True).stdout
    raw = text.splitlines()
    if patch:
        raw = [ln[1:] for ln in raw if ln.startswith('+') and not ln.startswith('+++')]
    lines = {ln.strip() for ln in raw if len(ln.strip()) > 25}
    written = []
    transcripts = sorted(glob.glob(f'/srv/lanes/{lane}/attempt-*/out.jsonl')) + glob.glob(f'/srv/lanes/{lane}/out.jsonl')
    if not transcripts:
        print(f'FAIL no transcript of {lane} on this host, so its authorship cannot be checked')
        return
    for f in transcripts:
        with open(f, 'rb') as fh:
            for line in fh:
                if b'message_end' not in line or b'gemini' not in line:
                    continue
                try:
                    msg = json.loads(line).get('message') or {}
                except ValueError:
                    continue
                if msg.get('role') != 'assistant' or 'gemini' not in (msg.get('model') or ''):
                    continue
                for part in msg.get('content') or []:
                    if part.get('type') == 'toolCall':
                        written.append('\n'.join(strings(part.get('arguments'))))
    shared = [ln for ln in lines if any(ln[:80] in w for w in written)]
    print(f'FAIL {len(shared)} of {len(lines)} lines appear in text a Gemini model wrote in {lane}' if shared else 'OK')


main()

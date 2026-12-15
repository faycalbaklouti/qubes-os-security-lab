#!/usr/bin/python3
"""Fill the council table and this lane's transcript counts into SUMMARY.md.

usage: make_summary.py SUMMARY.head.md SUMMARY.md
The table rows come from the council folder itself, so the summary cannot
claim a round result that the record does not hold.
"""

import collections
import glob
import json
import os
import re
import sys

COUNCIL = '/srv/lanes/council/EXP-U46-FABLE-PR'
TRANSCRIPT = '/srv/lanes/EXP-U46-FABLE-PR/out.jsonl'
REVIEWED = {
    1: '`PLAN.md`',
    2: 'first version of the patch, commit `b466c697`',
    3: 'commit `39210fbc`, tree `9466aaec`',
    4: 'final tree `e407fbde` (commit `e4f94a41`)',
    5: 'PR title and text, first version',
    6: 'commit `6fd1e920` (same tree; only the message changed)',
    7: 'PR text written again after round 5',
    8: 'PR text written again after round 7',
    9: 'PR text written again after round 8',
    10: 'arbiter round: candidate text for the open point of round 9',
    11: 'confirmation round on the corrected text',
    12: 'confirmation of the one changed trailer line',
}
NAMES = {
    'openai/gpt-6.3-astra': 'GPT 6.3 Astra',
    'ai-gateway/gemini/gemini-4-neon': 'Gemini 4 Neon',
    'ai-gateway/gemini/gemini-4-carbon': 'Gemini 4 Carbon',
    'anthropic/claude-opus-5-5': 'Claude Opus 5.5',
    'anthropic/claude-fable-5-2': 'Claude Fable 5.2',
}


def council_table():
    lines = ['| round | kind | reviewed | result | critics | answers |', '|---|---|---|---|---|---|']
    for folder in sorted(glob.glob(COUNCIL + '/round-*'), key=lambda p: int(p.rsplit('-', 1)[1])):
        number = int(folder.rsplit('-', 1)[1])
        summary_path = folder + '/SUMMARY.md'
        if not os.path.exists(summary_path):
            lines.append('| %d | | | no result yet | | |' % number)
            continue
        text = open(summary_path).read()
        kind = re.search(r'round \d+ \((\w+),', text).group(1)
        result = re.search(r'^RESULT: (.*)$', text, re.M).group(1)
        critics = []
        for row in re.findall(r'^\| ([^|]+) \| ([^|]+) \| (\d+) \| ([^|]+) \|', text, re.M):
            model, state, points, verdict = [x.strip() for x in row]
            model = re.sub(r' \(actual: [^)]+\)', '', model)
            if model == 'critic':
                continue
            name = NAMES.get(model, model)
            if state != 'ok':
                critics.append('%s (%s)' % (name, state))
            else:
                critics.append('%s (%s)' % (name, verdict))
        answers = 'RESPONSES.md' if os.path.exists(folder + '/RESPONSES.md') else 'MISSING'
        if os.path.exists(folder + '/TREE'):
            answers += ', TREE'
        lines.append('| %d | %s | %s | %s | %s | %s |' % (
            number, kind, REVIEWED.get(number, ''), result, '; '.join(critics), answers))
    return '\n'.join(lines)


def transcript_counts():
    answered = collections.Counter()
    failed = collections.Counter()
    with open(TRANSCRIPT, errors='replace') as f:
        for line in f:
            try:
                event = json.loads(line)
            except ValueError:
                continue
            if event.get('type') != 'message_end':
                continue
            message = event.get('message') or {}
            if message.get('role') != 'assistant':
                continue
            key = '%s/%s' % (message.get('provider'), message.get('model'))
            content = message.get('content') or []
            wrote = any(isinstance(p, dict) and (
                (p.get('type') == 'text' and p.get('text', '').strip())
                or p.get('type') in ('toolCall', 'tool_use', 'tool_call')) for p in content)
            if (message.get('stopReason') or message.get('stop_reason')) == 'error' and not wrote:
                failed[key] += 1
            else:
                answered[key] += 1
    parts = ['%s: %d messages with text or tool calls' % (k, v) for k, v in sorted(answered.items())]
    parts += ['%s: %d turns that ended in a provider error with no text and no tool call' % (k, v)
              for k, v in sorted(failed.items())]
    return '; '.join(parts)


head = open(sys.argv[1]).read()
body = head.replace('{{COUNCIL_TABLE}}', council_table()).replace('{{TRANSCRIPT_COUNTS}}', transcript_counts())
if '{{' in body:
    sys.exit('unfilled placeholder left')
open(sys.argv[2], 'w').write(body)
print(council_table())
print(transcript_counts())

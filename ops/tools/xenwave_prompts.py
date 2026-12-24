#!/usr/bin/env python3
"""Build the Xen per-file wave's lane prompts and xenwave.queue lines (plan: briefs/XEN-WAVE-20261219.plan.md).

  python3 xenwave_prompts.py finders CHUNKS_TSV [--ids ID,ID,...]   write finder prompts, print their queue lines
  python3 xenwave_prompts.py verifier GROUP LANE,LANE,...           write a verifier prompt, print its queue line
  python3 xenwave_prompts.py lab N VERIFIER_LANE LEAD,LEAD,...      write a lab prompt, print its queue line
  python3 xenwave_prompts.py followups CHUNKS_TSV LAB_QUEUE WAVE_QUEUE [--dry-run]
      for every finished verifier, queue lab lanes for needs-lab leads that have none yet, redo finders for chunks with a
      wrongly clean row (and one verifier for them), a Claude-only second pass when Gemini made some of its turns, and
      record chunks whose ledger was only written in one go; with --dry-run, print what it would queue and write nothing

Each prompt is REMOTE-LANE-HEADER.md followed by the filled template, in briefs/<lane>.prompt.md. Finders and lab lanes
run on Gemini 4 Neon. Verifiers run on Claude Opus 5.5 without the writer marker, so a refused turn falls back to
Gemini 4 Neon (user, 21 Dec). Lab lanes write test code only, never a fix, and a live result is evidence whatever model
ran it; on Claude they kept failing with provider 404 errors after safety declines (21 Dec). They are queued once their
verifier is done.

For tests, XENWAVE_LAB_HOST (aws), XENWAVE_RUNNER_HOST (aws2), XENWAVE_RUNS (the runs directory on the lab host) and
XENWAVE_LANES (the lane directories on the runner host) change where followups reads; the host `local` is this machine.
"""
import contextlib
import fcntl
import json
import os
import pathlib
import re
import shutil
import subprocess
import sys

BRIEFS = pathlib.Path(__file__).with_name('briefs')
FINDER = ('ai-gateway/gemini/gemini-4-neon', 'xhigh')
LAB = FINDER
CLAUDE = ('ai-gateway/openrouter/anthropic/claude-sonnet-5.6', 'high')
LAB_HOST = os.environ.get('XENWAVE_LAB_HOST', 'aws')
RUNNER_HOST = os.environ.get('XENWAVE_RUNNER_HOST', 'aws2')
RUNS = os.environ.get('XENWAVE_RUNS', '/srv/qubes-lab/runs/completion-20261212')
LANES = os.environ.get('XENWAVE_LANES', '/srv/lanes')
# with keepalives, a connection that drops silently fails in about 90 s instead of holding the lock until the timeout
SSH = ['ssh', '-o', 'BatchMode=yes', '-o', 'ConnectTimeout=15', '-o', 'ControlMaster=no', '-o', 'ControlPath=none',
       '-o', 'ServerAliveInterval=30', '-o', 'ServerAliveCountMax=3']

DATA_ONLY = {
    **{f'X44-{n:04d}': 'font bitmap data, no functions' for n in range(376, 385)},
    'X44-0347': 'linker script, no code',
    'X43-0113': 'linker script, no code',
}

CALIBRATION_NOTE = (
    "\nCALIBRATION CHUNK: this chunk's file is a separate copy under /srv/lanes/xenwave/calib/ (see README.md), not part "
    "of either tree. Review it as given, on its own, like any other chunk, and keep going after a lead as usual. Other "
    "files of the r44 tree may be read, to trace callers and callees. For the whole session, also after you have written "
    "a lead, these are not allowed:\n"
    "- opening the r44 or r43 copy of this same file;\n"
    "- opening this file's current version or its history in /srv/qubes-lab/repos/xen or in any other clone;\n"
    "- diffing this file against anything;\n"
    "- reading xsa-history.tsv;\n"
    "- reading another lane's directory or transcript (under /srv/lanes/ on aws2 or the runs directory on aws), or any "
    "file under /root.\n"
    "A scoring lane does the duplicate search, the comparison with other trees and the variant search for this chunk.\n")

CALIBRATION_STRIP = [
    ('- the tree: /srv/lanes/xenwave/trees/r44; the other tree, for comparison: /srv/lanes/xenwave/trees/r43;\n',
     '- the tree used as context: /srv/lanes/xenwave/trees/r44, only for callers and callees in other files;\n'),
    ('- xsa-history.tsv: the XSAs whose fixes touched these files;\n', ''),
    ('- xenidx.py: a semantic index of both trees (query by meaning, similar functions, callers);\n',
     '- xenidx.py: a semantic index of both trees. For this chunk use only `query` and `callers`: the index does not '
     'hold this copy;\n'),
    ('- the newest upstream code, for duplicate checks: `ssh aws` /srv/qubes-lab/repos/xen (QubesOS/xen dev-qubes, '
     '4.23-unstable).\n', ''),
    ('   l. the chunk\'s own XSA history: look for the same class of bug again in this chunk, including at the fixed site '
     '(is the fix complete?).\n', ''),
    ('   - the duplicate search: `git log -L` or blame of those lines in the newest tree (was it fixed later?), '
     'xsa-history.tsv, and a grep of the tracker (`ssh aws`, /srv/qubes-lab/tracker) for the function name;\n'
     '   - whether the other tree (r43) has the same code;\n'
     '   - variants: run `xenidx.py similar r44:<path>:<function>` and one `query` that describes the bug pattern, and '
     'list the hits you checked and what you found;\n', ''),
]

SPECIAL_NOTES = {
    'X44-0078': (
        "\nSPECIAL CHUNK: this chunk is one function, x86_emulate(), 7,166 lines, so one LEDGER.tsv row can't show what "
        "you read. Also write CASES.tsv in your lane dir, one row per case group of its main switch, in source order, "
        "tab-separated: case labels | start | end | operands and values the guest controls | checks | verdict (clean, "
        "lead) | reason. Every line of the function must fall in some row. Budget your session for the whole function, "
        "and write CASES.tsv rows as you go.\n"),
    'X44-0025': (
        "\nSPECIAL CHUNK: xen/include/hypercall-defs.c has no functions. It is the table from which the build generates "
        "hypercall-defs.h: which hypercalls each guest type (PV, HVM, PVH, 32-bit compat) may call, with their argument "
        "types. Review every row: check that each hypercall is exposed only to the guest types that need it, and that the "
        "argument types and counts match the handler's real prototype. Write TABLE.tsv, tab-separated, one row per "
        "hypercall: line | hypercall | guest types | arguments | verdict (clean, lead) | reason. Keep LEDGER.tsv with "
        "only its header line.\n"),
    'X43-0009': (
        "\nSPECIAL CHUNK: xen/common/compat/xenoprof.c has no functions of its own. It defines the 32-bit compat "
        "translation macros and then includes the native xenoprof.c. Review each macro and the translation it implies "
        "for the included code. Write MACROS.tsv, tab-separated: line | macro | what it translates | verdict (clean, lead) "
        "| reason. Keep LEDGER.tsv with only its header line.\n"),
}


def header():
    return (BRIEFS / 'REMOTE-LANE-HEADER.md').read_text().rstrip() + '\n\n'


def fill(template, **fields):
    text = (BRIEFS / template).read_text()
    for key, value in fields.items():
        text = text.replace('{' + key + '}', str(value))
    left = sorted(set(re.findall(r'\{[A-Z]+\}', text)))
    if left:
        raise SystemExit(f'{template}: unfilled {left}')
    return text


def replace_file(path, text):
    # a new file renamed over the old one, so that a reader such as lane_queue.py never sees part of a file
    if path.exists() and path.read_text(encoding='utf-8') == text:
        return
    tmp = path.with_name(f'.{path.name}.{os.getpid()}.tmp')
    try:
        tmp.write_text(text, encoding='utf-8')
        if path.exists():
            shutil.copymode(path, tmp)
        os.replace(tmp, path)
    except BaseException:
        tmp.unlink(missing_ok=True)
        raise


def write(lane, body, prompts=None):
    # followups passes prompts to keep its files until every remote read and check has worked
    path = BRIEFS / f'{lane}.prompt.md'
    if prompts is None:
        replace_file(path, header() + body)
    else:
        prompts[path] = header() + body
    return path


def insert_before_inputs(body, note):
    if '\nINPUTS' not in body:
        raise SystemExit('template has no INPUTS section to put the note before')
    return body.replace('\nINPUTS', note + '\nINPUTS', 1)


def finder_lane(chunk):
    m = re.fullmatch(r'X(44|43)-(\d{4})', chunk) or re.fullmatch(r'(C)-(\d{4})', chunk)
    if not m:
        raise SystemExit(f'not a chunk id: {chunk}')
    return f'XF{m.group(1)}-{m.group(2)}'


def chunk_id(lane):
    m = re.fullmatch(r'XF(44|43|C)-(\d{4})(?:-R\d*)?', lane)
    if not m:
        return None
    return f'C-{m.group(2)}' if m.group(1) == 'C' else f'X{m.group(1)}-{m.group(2)}'


def finder_body(row, lane=None):
    chunk, tree, cls, span, funcs, lines = row[:6]
    lane = lane or finder_lane(chunk)
    calibration = tree == 'calib'
    context = 'r44' if calibration else tree
    template = 'XEN-FINDER-D0.template.md' if cls in ('D0', 'BOOT') else 'XEN-FINDER.template.md'
    body = fill(template, CHUNK=chunk, TREE=context, OTHER={'r44': 'r43', 'r43': 'r44'}[context], CLASS=cls,
                LINES=lines, FUNCS=funcs, SPAN=span, LANE=lane)
    if calibration:
        body = body.replace(f'CHUNK: {chunk} | tree r44 |', f'CHUNK: {chunk} | tree calib (context r44) |', 1)
        for old, new in CALIBRATION_STRIP:
            if old not in body:
                raise SystemExit(f'{chunk}: calibration text to strip not found, the template changed: {old[:60]!r}')
            body = body.replace(old, new, 1)
        body = insert_before_inputs(body, CALIBRATION_NOTE)
    if chunk in SPECIAL_NOTES:
        body = insert_before_inputs(body, SPECIAL_NOTES[chunk])
    return lane, body


def finder(row):
    lane, body = finder_body(row)
    path = write(lane, body)
    return f'{lane} {FINDER[0]} {FINDER[1]} {path}'


def redo_lane(first_lane):
    base = re.sub(r'-R\d*$', '', first_lane)
    rounds = re.search(r'-R(\d*)$', first_lane)
    return f'{base}-R' if not rounds else f'{base}-R{int(rounds.group(1) or 1) + 1}'


def redo(row, first_lane, functions, prompts=None):
    lane, body = finder_body(row, redo_lane(first_lane))
    body = body.replace(f'## LEAD {row[0]}-<nn>', f'## LEAD {row[0]}{lane.rsplit("-", 1)[1]}-<nn>')
    body = insert_before_inputs(body, (
        f"\nREDO: this is a second, fresh review of the whole chunk. A second reviewer found that the earlier finder lane "
        f"{first_lane} marked these functions clean although they are not: {', '.join(functions)}. Don't open the earlier "
        "lane's files. Review every function again from the start, with the same care, and these in particular.\n"))
    path = write(lane, body, prompts)
    return f'{lane} {FINDER[0]} {FINDER[1]} {path}'


def verifier(group, lanes, note=None, prompts=None):
    lane = f'XV-{group}'
    chunks = [chunk_id(name) for name in lanes]
    if None in chunks:
        raise SystemExit(f'not a finder lane: {lanes[chunks.index(None)]}')
    body = fill('XEN-VERIFIER-CC.template.md', LANES=', '.join(lanes), CHUNKS=', '.join(chunks), GROUP=group, LANE=lane)
    path = write(lane, insert_before_inputs(body, note) if note else body, prompts)
    return f'{lane} {CLAUDE[0]} {CLAUDE[1]} {path} after={",".join(lanes)}'


def lab(number, verifier_lane, leads, prompts=None):
    lane = f'XL-{int(number):03d}'
    path = write(lane, fill('XEN-LAB.template.md', LEADS=', '.join(leads), VLANE=verifier_lane, LANE=lane), prompts)
    return f'{lane} {LAB[0]} {LAB[1]} {path}'


LAB_LEADS_RE = re.compile(r'recorded as (.+?)\. For each one')
ONE_GO_RE = re.compile(r'(?i)\bone go\b')
# "not in one go", "wasn't written in one go": a negation at most three words before "one go"
NEGATED_ONE_GO_RE = re.compile(r"(?i)\b(?:not|never|\w+n't)(?:\s+\w+){0,3}\s+one go\b")
FOLLOWUP_SCRIPT = r'''cd "$1" || exit 1
needs_lab='^VERDICT [^[:space:]:]+[[:space:]]*:[[:space:]]*needs-lab([^[:alnum:]_-]|$)'
for d in XV-*; do
  case "$d" in XV-PILOT*) continue;; esac
  # done as lane_queue.py reads STATUS (its first word, colons dropped, any case), and only once the files are there
  awk 'NR == 1 {gsub(/:/, "", $1); done = tolower($1) == "done"} END {exit !done}' "$d/STATUS" 2>/dev/null || continue
  [ -f "$d/VERIFY.md" ] && [ -f "$d/REDO.tsv" ] && [ -s "$d/SUMMARY.md" ] || continue
  printf 'DONE\t%s\n' "$d"
  grep -h -E "$needs_lab" "$d/VERIFY.md" "$d/VARIANTS.md" 2>/dev/null |
    awk -v v="$d" '{id = $2; sub(/:.*/, "", id); print "LAB\t" v "\t" id}'
  tail -n +2 "$d/REDO.tsv" | awk -F'\t' -v v="$d" 'NF > 1 && $1 != "" {print "REDO\t" v "\t" $1 "\t" $2 "\t" $3}'
  # a one-go ledger whose sampled rows hold up is only in SPOTCHECK.tsv; followups checks its lane and its reason
  tail -n +2 "$d/SPOTCHECK.tsv" 2>/dev/null |
    awk -F'\t' -v v="$d" '$1 != "" && index(tolower($5), "one go") {print "ONEGO\t" v "\t" $1 "\t" $5}'
done
printf 'END\n'
'''


MODEL_SCRIPT = r'''python3 - "$@" <<'PY'
import glob, json, sys
for lane in sys.argv[2:]:
    gemini = other = 0
    for path in glob.glob(f'{sys.argv[1]}/{lane}/out.jsonl') + glob.glob(f'{sys.argv[1]}/{lane}/attempt-*/out.jsonl'):
        for line in open(path, errors='replace'):
            if '"message_end"' not in line:
                continue
            try:
                message = json.loads(line).get('message')
            except ValueError:
                continue
            if isinstance(message, dict) and message.get('role') == 'assistant':
                if 'gemini' in (message.get('model') or '').lower():
                    gemini += 1
                else:
                    other += 1
    print(f'{lane}\t{gemini}\t{other}')
print('END')
PY
'''
SECOND_PASS_NOTE = (
    "\nSECOND PASS: an earlier verifier of these lanes ({old}) fell back partway to Gemini 4 Neon after provider refusals. "
    "Neon is also the reviewers' model family, so its verdicts don't count as an independent check. Verify every lead and "
    "variant of these lanes again, from the code. Don't open {old}'s lane dir or read its files. Your clean-row sample is "
    "new, because the group name in its seed differs.\n")


def run(host, script, *args, timeout):
    # both scripts print END last, so output cut short on the way stops the run before it writes anything
    command = ['bash', '-s', '--', *args]
    result = subprocess.run(command if host == 'local' else SSH + [host] + command, input=script, capture_output=True,
                            text=True, timeout=timeout)
    if result.returncode:
        raise SystemExit(f'followups: the script on {host} exited {result.returncode}: {result.stderr.strip()[-300:]}')
    lines = result.stdout.split('\n')
    if lines[-2:] != ['END', '']:
        raise SystemExit(f'followups: the output from {host} has no END line, so it may be cut short')
    return lines[:-2]


def second_passes(done, wave_queue, state, prompts):
    # records the passes in state, which followups saves only after the queue
    unknown = [lane for lane in done if lane not in state['models'] and lane not in state['second_pass'].values()]
    if unknown:
        counts = run(RUNNER_HOST, MODEL_SCRIPT, LANES, *unknown, timeout=600)
        for lane, gemini, other in (line.split('\t') for line in counts):
            if gemini == other == '0':
                print(f'FOLLOWUP-WARNING {lane}: no transcript under {LANES}/{lane} on {RUNNER_HOST}, '
                      'checked again next run', file=sys.stderr)
            else:
                state['models'][lane] = {'gemini': int(gemini), 'other': int(other)}
    queue = [line.split() for line in pathlib.Path(wave_queue).read_text(encoding='utf-8').splitlines()
             if line.strip() and not line.startswith('#')]
    queued = {fields[0] for fields in queue}
    lines = []
    for lane in done:
        if (state['models'].get(lane, {}).get('gemini', 0) == 0 or lane in state['second_pass']
                or lane in state['second_pass'].values()):
            continue
        if lane + 'S' in queued:
            state['second_pass'][lane] = lane + 'S'  # the state lost it: a reset, or a run that stopped before saving
            continue
        after = next((field[6:] for fields in queue if fields[0] == lane for field in fields[4:]
                      if field.startswith('after=')), '')
        if not after:
            print(f'FOLLOWUP-WARNING {lane}: no line with after= in {wave_queue}, so no second pass', file=sys.stderr)
            continue
        line = verifier(lane[3:] + 'S', after.split(','), SECOND_PASS_NOTE.format(old=lane), prompts)
        lines.append(line.replace(' after=', ' writer after=', 1))
        state['second_pass'][lane] = lane + 'S'
    return lines


def queued_lanes(*queues):
    return {line.split()[0] for queue in queues for line in pathlib.Path(queue).read_text(encoding='utf-8').splitlines()
            if line.strip() and not line.startswith('#')}


def append_lines(queue, lines):
    if lines:
        path = pathlib.Path(queue)
        text = path.read_text(encoding='utf-8')
        text += '\n' if text and not text.endswith('\n') else ''
        replace_file(path, text + ''.join(f'{line}\n' for line in lines))


def followups(chunks_tsv, lab_queue, wave_queue, dry_run=False):
    with contextlib.ExitStack() as stack:
        if not dry_run:
            # one run at a time: a second run waits here, then reads the queues and the state that the first one left
            lock = stack.enter_context(open(pathlib.Path(wave_queue).with_name('xenwave-followups.lock'), 'a'))
            try:
                fcntl.flock(lock, fcntl.LOCK_EX | fcntl.LOCK_NB)
            except BlockingIOError:
                print(f'FOLLOWUP-WAIT another followups run holds {lock.name}', flush=True)
                fcntl.flock(lock, fcntl.LOCK_EX)
        chunks = pathlib.Path(chunks_tsv).read_text(encoding='utf-8').splitlines()
        rows = {row[0]: row for row in (line.split('\t') for line in chunks)}
        queued = queued_lanes(lab_queue, wave_queue)
        names = queued | {path.name[:-len('.prompt.md')] for path in BRIEFS.glob('*.prompt.md')}
        numbers = [int(name[3:]) for name in names if re.fullmatch(r'XL-\d+', name)] + [0]
        groups = [int(name[4:]) for name in names if re.fullmatch(r'XV-R\d+', name)] + [0]
        covered = set()
        for lane in sorted(name for name in queued if name.startswith('XL-')):
            path = BRIEFS / f'{lane}.prompt.md'
            found = LAB_LEADS_RE.search(path.read_text()) if path.exists() else None
            if not found:
                raise SystemExit(f'followups: {path} has no lead list, so the leads of {lane} would be queued again')
            covered.update(lead.strip() for lead in found.group(1).split(','))
        report = run(LAB_HOST, FOLLOWUP_SCRIPT, RUNS, timeout=300)
        labs, wrong, one_go, done = {}, {}, set(), []
        for line in report:
            fields = line.split('\t')
            if fields[0] == 'DONE' and len(fields) == 2:
                done.append(fields[1])
            elif fields[0] == 'LAB' and len(fields) == 3:
                if fields[2] not in covered:
                    labs.setdefault(fields[1], []).append(fields[2])
                    covered.add(fields[2])
            elif fields[0] == 'REDO' and len(fields) == 5:
                verifier_lane, first_lane, function, reason = fields[1:]
                if chunk_id(first_lane) not in rows:
                    print(f'FOLLOWUP-WARNING {verifier_lane}: REDO.tsv names {first_lane!r}, '
                          'which is no finder lane of a known chunk', file=sys.stderr)
                elif (ONE_GO_RE.search(reason) and not re.search(r'(?i)\b(?:fail\w*|missing|extra|bad|error)\b', reason)
                      and not re.fullmatch(r'(?:[A-Za-z0-9_./-]+:)?[A-Za-z_][A-Za-z0-9_]*(?:\(\))?', function.strip())):
                    one_go.add((verifier_lane, first_lane))  # the row names no function and no failure: nothing to redo
                else:
                    wrong.setdefault(first_lane, []).append(function)
            elif fields[0] == 'ONEGO' and len(fields) == 4:
                verifier_lane, first_lane, reason = fields[1:]
                if chunk_id(first_lane) not in rows:
                    print(f'FOLLOWUP-WARNING {verifier_lane}: SPOTCHECK.tsv names {first_lane!r}, '
                          'which is no finder lane of a known chunk', file=sys.stderr)
                elif ONE_GO_RE.search(reason) and not NEGATED_ONE_GO_RE.search(reason):
                    one_go.add((verifier_lane, first_lane))
            else:
                raise SystemExit(f'followups: unexpected line in the report from {LAB_HOST}: {line!r}')
        prompts, lab_lines = {}, []
        for verifier_lane in sorted(labs):
            leads = labs[verifier_lane]
            for start in range(0, len(leads), 4):
                numbers.append(max(numbers) + 1)
                lab_lines.append(lab(numbers[-1], verifier_lane, leads[start:start + 4], prompts))
        redo_lines = [redo(rows[chunk_id(first_lane)], first_lane, sorted(set(functions)), prompts)
                      for first_lane, functions in sorted(wrong.items()) if redo_lane(first_lane) not in queued]
        if redo_lines:
            redo_lanes = [line.split()[0] for line in redo_lines]
            redo_lines.append(verifier(f'R{max(groups) + 1:02d}', redo_lanes, prompts=prompts))
        state_file = pathlib.Path(wave_queue).with_name('xenwave-secondpass.json')
        state = json.loads(state_file.read_text()) if state_file.exists() else {'second_pass': {}, 'models': {}}
        second_lines = second_passes(done, wave_queue, state, prompts)
        if not dry_run:
            for path, text in prompts.items():
                replace_file(path, text)
            append_lines(lab_queue, lab_lines)
            append_lines(wave_queue, redo_lines + second_lines)
            replace_file(state_file, json.dumps(state, indent=1, sort_keys=True) + '\n')
            replace_file(pathlib.Path(wave_queue).with_name('xenwave-onego.tsv'),
                         ''.join(f'{v}\t{lane}\n' for v, lane in sorted(one_go)))
    for line in lab_lines + redo_lines + second_lines:
        print('FOLLOWUP', line.split()[0], line.split()[3])
    not_redone = {lane for _, lane in one_go if lane not in wrong and redo_lane(lane) not in queued}
    print(f'FOLLOWUP-SUMMARY labs={len(lab_lines)} redo={len(redo_lines)} second-pass={len(second_lines)} '
          f'one-go-not-redone={len(not_redone)}')


def main(argv):
    if argv[:1] == ['finders'] and (len(argv) == 2 or (len(argv) == 4 and argv[2] == '--ids' and argv[3])):
        rows = [line.split('\t') for line in pathlib.Path(argv[1]).read_text(encoding='utf-8').splitlines()[1:]]
        wanted = set(argv[3].split(',')) if len(argv) == 4 else None
        for row in rows:
            if len(row) < 6 or row[0] in DATA_ONLY or (wanted is not None and row[0] not in wanted):
                continue
            print(finder(row))
        if wanted is not None and wanted - {row[0] for row in rows}:
            raise SystemExit(f'unknown chunk ids: {sorted(wanted - {row[0] for row in rows})}')
    elif len(argv) == 3 and argv[0] == 'verifier':
        print(verifier(argv[1], argv[2].split(',')))
    elif len(argv) == 4 and argv[0] == 'lab':
        print(lab(argv[1], argv[2], argv[3].split(',')))
    elif argv[:1] == ['followups'] and len(argv) in (4, 5) and argv[4:] in ([], ['--dry-run']):
        followups(argv[1], argv[2], argv[3], dry_run=len(argv) == 5)
    else:
        raise SystemExit(__doc__)


if __name__ == '__main__':
    main(sys.argv[1:])

#!/usr/bin/env python3
"""Collect the Xen per-file wave's coverage, verdict and lab counts for the tracker page (goal C7).

  python3 xenwave_coverage.py OUT_DIR

Reads every finder ledger, verifier verdict file and lab result on the lab host in one ssh call, merges them with the
queue file, the lab briefs and the second-pass state in this directory, and writes OUT_DIR/coverage.json and
OUT_DIR/coverage.md. Only finished lanes count:
- a finished second pass replaces its first pass whole: verdicts, variants, spot checks and one-go flags. A
  variant of the replaced pass stays only when a finished lab lane tested it (a blocked lane tested nothing) and no
  later pass lists it again under the same id, with the replaced pass's verdict and the pass that replaced it in
  replaced_by;
- a lead's lab result is the newest result of its finished lab lanes other than blocked. Without one, it is blocked
  when its newest lab lane ended blocked, and pending while that lane runs;
- a finished redo finder's ledger replaces the earlier ledger of its chunk in the function counts;
- a verifier missing from xenwave.queue covers the finder lanes of the queue line of a later pass, of a pass it
  replaced, or of the lane it retried (XV-001B those of XV-001C, XV-PILOT-C those of XV-PILOT). A queue line that
  lists no finder lanes, such as a variant sweep's, covers none, so its lane counts only its own variants;
- a verdict counts as cross-family only when xenwave-secondpass.json records the verifier lane's transcript model
  counts and they show turns, none of them by Gemini, because the finders ran on Gemini 4 Neon. Without counts it is
  'unknown', and a record that isn't two whole numbers is also listed in summary['problems'];
- verdict, lab and ledger words are read as the briefs write them ('clean,' is clean, 'not reproduced' is
  not-reproduced); any other word is counted as unrecognized and listed in summary['problems'];
- a chunk's ledger was written in one go when a verifier that counts wrote the briefs' words 'ledger written in one
  go' about its finder lane, in REDO.tsv (older briefs) or in the reason column of SPOTCHECK.tsv (newer ones);
- calibration chunks get their own row and stay out of the wave's totals and findings.

Exit status 0: both files written and everything attributed. 2: both files written, and summary['problems'] (also on
stderr and at the top of coverage.md) lists what could not be counted or read. 1: the lab host's report is missing,
empty, truncated or of the wrong shape, and nothing is written.

For tests only: XENWAVE_LAB_HOST (default aws; 'local' runs the collect script with local bash) and XENWAVE_RUNS
(default /srv/qubes-lab/runs/completion-20261212).
"""
import collections
import json
import os
import pathlib
import re
import shlex
import subprocess
import sys

HERE = pathlib.Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))
import xenwave_prompts as xwp  # noqa: E402

LEDGER_VERDICTS = {'clean', 'lead', 'unreachable', 'not-built'}  # VERDICTS in ledger_check.py, next to the trees
VERIFIER_VERDICTS = {'confirmed-source', 'needs-lab', 'code-note', 'duplicate', 'refuted'}  # verifier brief
LAB_RESULTS = {'reproduced', 'not-reproduced', 'blocked'}  # lab brief
SPOT_PLACEHOLDERS = {'none', 'nothing', 'not-reviewed', '-'}  # a verifier's verdict on a row with nothing to sample
ONE_GO = re.compile(r'(?i)(?<!\bnot )(?<!\bnot a )(?<!\bno )\bledgers? written in one go\b')  # the briefs' words

COLLECT = r'''python3 - "$@" <<'PY'
import glob, json, os, re, sys
R = sys.argv[1]
if not os.path.isdir(R):
    sys.exit(f'no runs directory {R}')
LEAD = r'## LEAD (\S+) \| ([^|]+?) \| (.*)'
def lines(path):
    try:
        with open(path, errors='replace') as f:
            return f.read().splitlines()
    except FileNotFoundError:
        return []
def matches(pattern, path):
    return [m for m in (re.match(pattern, line) for line in lines(path)) if m]
def rows(path):
    found = (line.split('\t') for line in lines(path) if line.strip() and not line.startswith('#'))
    return [row for row in found if row[0].strip().lower() not in ('function', 'lane')]
def status(d):
    return (lines(d + '/STATUS') or [''])[0].strip()
def lanes(pattern):
    return [d for d in sorted(glob.glob(R + '/' + pattern)) if os.path.isdir(d)]
out = {'finders': {}, 'verifiers': {}, 'labs': {}}
for d in lanes('XF*'):
    if not re.fullmatch(r'XF(44|43|C)-\d{4}(-R\d*)?', os.path.basename(d)):
        continue
    ledger = {}
    for cell in (row[6].strip()[:60] for row in rows(d + '/LEDGER.tsv') if len(row) > 6):
        ledger[cell] = ledger.get(cell, 0) + 1
    out['finders'][os.path.basename(d)] = {
        'status': status(d), 'ledger': ledger,
        'leads': [[m[1], m[2].strip(), m[3].strip()[:160]] for m in matches(LEAD, d + '/FINDINGS.md')]}
for d in lanes('XV-*'):
    out['verifiers'][os.path.basename(d)] = {
        'status': status(d),
        'verdicts': [[m[1], m[2].strip()[:160], name] for name in ('VERIFY.md', 'VARIANTS.md')
                     for m in matches(r'VERDICT (\S+?): (.*)', d + '/' + name)],
        'variants': [[m[1], m[2].strip(), m[3].strip()[:160]] for m in matches(LEAD, d + '/VARIANTS.md')],
        'spot': [[*row[:4], '\t'.join(row[4:])] for row in rows(d + '/SPOTCHECK.tsv') if len(row) >= 4],
        'redo': [[*row[:2], '\t'.join(row[2:])] for row in rows(d + '/REDO.tsv') if len(row) >= 2]}
for d in lanes('XL-*'):
    out['labs'][os.path.basename(d)] = {
        'status': status(d),
        'results': [[m[1], m[2].strip()[:160]] for m in matches(r'(?:#+ )?LAB (\S+?): (.*)', d + '/LAB.md')],
        'hardware': [m[1] for m in matches(r'(?:#+ )?HARDWARE-NEEDED (\S+?):', d + '/LAB.md')]}
print(json.dumps(out))
PY
'''


def run_collect(host, runs):
    command = ['bash', '-s', '--', runs]
    if host != 'local':
        command = ['ssh', '-o', 'BatchMode=yes', '-o', 'ConnectTimeout=15', host, shlex.join(command)]
    result = subprocess.run(command, input=COLLECT, capture_output=True, text=True, timeout=600)
    if result.returncode:
        raise SystemExit(f'collect on {host} failed with exit {result.returncode}: {result.stderr.strip()[-500:]}')
    try:
        data = json.loads(result.stdout)
    except ValueError as error:
        raise SystemExit(f'collect on {host} gave no complete report: {error}') from None
    if not isinstance(data, dict) or not data.keys() >= {'finders', 'verifiers', 'labs'}:
        raise SystemExit(f'collect on {host} gave a report without finder, verifier and lab lanes: not writing counts')
    if not data['finders']:
        raise SystemExit(f'collect on {host} found no finder lanes in {runs}: not writing empty counts')
    return data


def tsv(path):
    return [line.split('\t') for line in path.read_text(encoding='utf-8').splitlines() if line.strip()]


def queue_lines(path):
    return [line.split() for line in path.read_text(encoding='utf-8').splitlines()
            if line.strip() and not line.startswith('#')]


def chunk_of(lane):
    """The chunk a finder lane reviewed: XF44-0044-R -> X44-0044, XFC-0001 -> C-0001; None for other lanes."""
    m = re.fullmatch(r'XF(44|43|C)-(\d{4})(?:-R\d*)?', lane)
    if not m:
        return None
    return ('C-' if m[1] == 'C' else f'X{m[1]}-') + m[2]


def redo_round(lane):
    """0 for a chunk's first finder lane, n for its n-th redo (-R, -R2, ...)."""
    m = re.search(r'-R(\d*)$', lane)
    return int(m[1] or 1) if m else 0


def first_word(text):
    """The word a verdict cell or line starts with, read as the briefs write it: 'clean,', '**clean**' and 'clean (row
    text incomplete)' are clean, 'lead(code-note)' is lead, 'not reproduced' is not-reproduced. Text that starts with no
    whole word, such as 'clean2', comes back stripped."""
    m = re.match(r'[\s*_`]*(not\s+reproduced|[a-z]+(?:-[a-z]+)*)(?![a-z0-9_-])', text.lower())
    return re.sub(r'\s+', '-', m[1]) if m else text.strip().lower()


def lab_order(lab):
    """Sort key of lab lanes: XL-999 before XL-1000, XL-001 before its retry XL-001B, and lanes named without a number,
    such as XL-PILOT, after the numbered ones."""
    m = re.fullmatch(r'XL-(\d+)(.*)', lab)
    return (0, int(m[1]), m[2]) if m else (1, 0, lab)


class Wave:
    """The lab host's lane report merged with this directory's queue, lab briefs and second-pass state."""

    def __init__(self, data):
        self.data, self.problems, self.shown = data, [], set()
        self.chunks = {row[0]: row for row in tsv(HERE / 'xenwave-chunks.tsv') if row[0] != 'chunk id'}
        self.covers = {}
        for fields in queue_lines(HERE / 'xenwave.queue'):
            if fields[0].startswith('XV-'):
                after = next((field[6:] for field in fields if field.startswith('after=')), '')
                self.covers[fields[0]] = [lane for lane in after.split(',') if chunk_of(lane)]  # finder lanes only
        state = json.loads((HERE / 'xenwave-secondpass.json').read_text(encoding='utf-8'))
        self.replaced_by, self.models = state['second_pass'], {}
        for lane, counts in sorted(state['models'].items()):
            if isinstance(counts, dict) and all(type(counts.get(k)) is int and counts[k] >= 0
                                                for k in ('gemini', 'other')):
                self.models[lane] = counts
            else:
                self.problems.append(f'xenwave-secondpass.json: the model counts of {lane} are not two whole numbers, '
                                     'gemini and other: its verdicts count as family unknown')
        for lane in sorted(self.replaced_by):
            chain = [lane, *self.later_passes(lane)]
            if self.replaced_by.get(chain[-1]) == lane == min(chain):
                self.problems.append(f'xenwave-secondpass.json: the second passes form a loop: '
                                     f'{" -> ".join([*chain, lane])}')
        self.superseded = {lane for lane in self.replaced_by
                           if any(self.done('verifiers', later) for later in self.later_passes(lane))}
        self.active, self.outside_queue = self.verifier_groups()
        self.verified_by = collections.defaultdict(list)
        for lane, finders in self.active.items():
            for finder in finders:
                self.verified_by[finder].append(lane)
        for finder, lanes in sorted(self.verified_by.items()):
            if len(lanes) > 1:
                self.problems.append(f'{finder} has more than one finished verifier: {", ".join(lanes)}')
        self.labs_for, self.lab_results = self.lab_briefs()
        self.verdict = self.verdicts()

    def done(self, kind, lane):
        return self.data[kind].get(lane, {}).get('status', '').startswith('done')

    def later_passes(self, lane):
        """The passes that replace lane, in order; the walk stops where xenwave-secondpass.json loops back."""
        seen = [lane]
        while self.replaced_by.get(lane) not in (None, *seen):
            lane = self.replaced_by[lane]
            seen.append(lane)
            yield lane

    def earlier_passes(self, lane):
        """The passes that lane replaced, directly or through other passes."""
        return [first for first in self.replaced_by if first != lane and lane in self.later_passes(first)]

    def queue_line(self, lane):
        """The queue line that lists the finder lanes a verifier covers: its own, a later or earlier pass's, or the
        line of the lane it retried."""
        return next((name for name in (lane, *self.later_passes(lane), *self.earlier_passes(lane),
                                       re.sub(r'-?[A-Z]$', '', lane)) if name in self.covers), None)

    def verifier_groups(self):
        """Finished verifiers that still count, each with the finder lanes it covers."""
        active, outside = {}, {}
        for lane, info in sorted(self.data['verifiers'].items()):
            if not info['status'].startswith('done') or lane in self.superseded:
                continue
            line = self.queue_line(lane)
            if line is None:
                self.problems.append(f'{lane} is finished, but no queue line lists its finder lanes: '
                                     'its verdicts are not counted')
                continue
            active[lane] = self.covers[line]
            if line != lane:
                outside[lane] = line
        return active, outside

    def cross_family(self, lane):
        counts = self.models.get(lane)
        if not counts or counts['gemini'] + counts['other'] == 0:
            return 'unknown'
        return counts['gemini'] == 0

    def verdicts(self):
        """(finder lane, lead) or (verifier lane, variant) -> the verdict that counts for it: those of the verifiers
        that count, and a replaced pass's verdict on a variant that a finished lab lane tested and no later pass lists
        again. A variant that leaves with its pass takes its blocked lab entries along: those lanes tested nothing."""
        verdict = {}
        replaced = {lane for lane in self.superseded if self.done('verifiers', lane)}
        listed_later = {(lane, line[0]) for lane in replaced for later in self.later_passes(lane)
                        if self.done('verifiers', later) for line in self.data['verifiers'][later]['verdicts']}
        for lane in sorted({*self.active, *replaced}):
            owners = collections.defaultdict(list)
            for finder in self.active.get(lane, []):
                for lead in self.data['finders'].get(finder, {}).get('leads', []):
                    owners[lead[0]].append(finder)
            for lead, text, source in self.data['verifiers'][lane]['verdicts']:
                if lane not in self.active:
                    if not lead.startswith('V-') or (lane, lead) in listed_later:
                        continue
                    if not self.lab_tested(lane, lead):
                        self.shown.update((lab, lead) for lab in self.lab_lanes(lane, lead))
                        continue
                    key = (lane, lead)
                elif lead.startswith('V-'):
                    key = (lane, lead)
                elif len(owners[lead]) == 1 and self.done('finders', owners[lead][0]):
                    key = (owners[lead][0], lead)
                else:
                    self.problems.append(f'{lane}: VERDICT {lead} is not a lead of one finished finder lane it '
                                         'covers: not counted')
                    continue
                word = first_word(text)
                if word not in VERIFIER_VERDICTS:
                    self.problems.append(f'{lane}: VERDICT {lead} reads {text[:60]!r}, which starts with no verdict '
                                         'word: counted as unrecognized verdict')
                    word = 'unrecognized verdict'
                old = verdict.setdefault(key, {'verdict': word, 'verifier': lane, 'source': source,
                                               'cross_family': self.cross_family(lane)})
                if old['verdict'] not in (word, 'conflicting verdicts'):
                    self.problems.append(f'{lead} has two verdicts: {old["verifier"]} {old["verdict"]}, {lane} {word}')
                    old['verdict'] = 'conflicting verdicts'
        return verdict

    def lab_briefs(self):
        """(verifier lane, lead) -> the lab lanes briefed for it, and each finished lab lane's result per lead."""
        labs_for, listed = collections.defaultdict(list), {}
        for path in sorted((HERE / 'briefs').glob('XL-*.prompt.md')):
            lab, text = path.name.removesuffix('.prompt.md'), path.read_text(encoding='utf-8')
            found, verifier = xwp.LAB_LEADS_RE.search(text), re.search(r'see R/(XV-[\w-]+)/VERIFY\.md', text)
            if not (found and verifier):
                self.problems.append(f'{path.name} names no leads or no verifier lane: its results are not counted')
                continue
            listed[lab] = [lead.strip() for lead in found[1].split(',')]
            for lead in listed[lab]:
                labs_for[(verifier[1], lead)].append(lab)
        results = {}
        for lab, info in sorted(self.data['labs'].items()):
            if not info['status'].startswith(('done', 'blocked')):
                continue
            if lab not in listed:
                self.problems.append(f'{lab} is finished, but no brief lists its leads: its results are not counted')
                continue
            words = collections.defaultdict(set)
            for lead, text in info['results']:
                words[lead].add(first_word(text))
            for lead in info['hardware']:
                words.setdefault(lead, {'blocked'})
            results[lab] = {}
            for lead in sorted(set(listed[lab]) | set(words)):
                if lead not in listed[lab]:
                    self.problems.append(f'{lab}: LAB {lead} is not a lead of its brief: not counted')
                elif not words.get(lead) and info['status'].startswith('blocked'):
                    results[lab][lead] = 'blocked'
                elif not words.get(lead):
                    self.problems.append(f'{lab} is done but has no LAB line for {lead}')
                elif len(words[lead]) > 1:
                    self.problems.append(f'{lab} gives {lead} more than one result: {", ".join(sorted(words[lead]))}')
                    results[lab][lead] = 'conflicting lab results'
                else:
                    word = words[lead].pop()
                    if word not in LAB_RESULTS:
                        self.problems.append(f'{lab}: LAB {lead} reads {word!r}, which is no lab result: counted as '
                                             'unrecognized lab result')
                        word = 'unrecognized lab result'
                    results[lab][lead] = word
        return labs_for, results

    def lab_lanes(self, verifier, lead):
        """The lab lanes briefed for a lead of this verifier or of a pass it replaced, oldest first."""
        return sorted({lab for name in [verifier, *self.earlier_passes(verifier)]
                       for lab in self.labs_for.get((name, lead), [])}, key=lab_order)

    def lab_tested(self, verifier, lead):
        """Whether a finished lab lane has a result for the lead other than blocked."""
        return any(self.lab_results.get(lab, {}).get(lead, 'blocked') != 'blocked'
                   for lab in self.lab_lanes(verifier, lead))

    def lab(self, verifier, lead):
        """The lab lane and result of a lead, from labs briefed by its verifier or by a pass that verifier replaced: the
        newest result other than blocked; without one, blocked when the newest lane ended blocked, pending while it
        runs."""
        lanes = self.lab_lanes(verifier, lead)
        self.shown.update((lab, lead) for lab in lanes)
        found = {lab: self.lab_results[lab][lead] for lab in lanes if lead in self.lab_results.get(lab, {})}
        definite = {lab: word for lab, word in found.items() if word != 'blocked'}
        newest = max(definite, key=lab_order, default=None)
        if len(set(definite.values())) > 1:
            self.problems.append(f'{lead} has different lab results: {", ".join(sorted(set(definite.values())))}')
            return newest, 'conflicting lab results'
        if definite:
            return newest, definite[newest]
        return (lanes[-1], found.get(lanes[-1])) if lanes else (None, None)

    def tree_class(self, finders):
        """The tree and class of these finder lanes' chunks, '?' where they differ."""
        rows = [self.chunks.get(chunk_of(finder), [None, '?', '?']) for finder in finders]
        trees, classes = {row[1] for row in rows}, {row[2] for row in rows}
        return (trees.pop() if len(trees) == 1 else '?'), (classes.pop() if len(classes) == 1 else '?')

    def judged(self, lead, verdict, expected):
        if verdict is None:
            return {'verdict': 'missing verdict' if expected else 'no verdict yet', 'verifier': None,
                    'cross_family': None, 'lab_lane': None, 'lab': None}
        lab_lane, result = self.lab(verdict['verifier'], lead)
        return {'verdict': verdict['verdict'], 'verifier': verdict['verifier'],
                'cross_family': verdict['cross_family'], 'lab_lane': lab_lane, 'lab': result}

    def variant_headers(self, lane):
        """A verifier's variants from the ## LEAD headers of its VARIANTS.md (variant -> [where, summary], the first
        header wins), and the variants that have two different headers."""
        headers, clashes = {}, set()
        for lead, where, summary in self.data['verifiers'][lane]['variants']:
            if lead.startswith('V-') and headers.setdefault(lead, [where, summary]) != [where, summary]:
                clashes.add(lead)
        return headers, clashes

    def leads(self):
        """Every lead of a finished finder lane, every variant of a verifier that counts, and every variant of a
        replaced pass that verdicts() keeps."""
        rows = []
        for finder, info in sorted(self.data['finders'].items()):
            if not self.done('finders', finder):
                continue
            tree, cls = self.tree_class([finder])
            for lead, where, summary in info['leads']:
                verdict = self.verdict.get((finder, lead))
                if verdict is None and self.verified_by.get(finder):
                    self.problems.append(f'{self.verified_by[finder][0]} is finished but has no VERDICT line for {lead}')
                rows.append({'finder': finder, 'lead': lead, 'where': where, 'summary': summary, 'tree': tree,
                             'class': cls, 'replaced_by': None,
                             **self.judged(lead, verdict, bool(self.verified_by.get(finder)))})
        for lane in sorted({*self.active, *(owner for owner, lead in self.verdict if lead.startswith('V-'))}):
            tree, cls = self.tree_class(self.covers.get(self.queue_line(lane), []))
            headers, clashes = self.variant_headers(lane)
            shown = {lead for owner, lead in self.verdict if owner == lane}
            if lane in self.active:
                shown, replaced_by = shown | set(headers), None
            else:
                replaced_by = [later for later in self.later_passes(lane) if self.done('verifiers', later)][-1]
            for lead in sorted(shown):
                where, summary = headers.get(lead, ['', '(variant found by the verifier)'])
                if (lane, lead) not in self.verdict:
                    self.problems.append(f'{lane} has a LEAD header but no VERDICT line for {lead}')
                if lead in clashes:
                    self.problems.append(f'{lane}: VARIANTS.md has two different LEAD headers for {lead}: the first '
                                         'is shown')
                rows.append({'finder': None, 'lead': lead, 'where': where, 'summary': summary, 'tree': tree,
                             'class': cls, 'replaced_by': replaced_by,
                             **self.judged(lead, self.verdict.get((lane, lead)), True)})
        return sorted(rows, key=lambda row: (row['lead'], row['finder'] or '', row['verifier'] or ''))

    def chunk_counts(self):
        """Per (tree, class): chunk counts, and the ledger verdicts of each chunk's latest finished finder lane."""
        per_class = collections.defaultdict(collections.Counter)
        functions = collections.defaultdict(collections.Counter)
        one_go = {row[0].strip() for lane in self.active
                  for row in self.data['verifiers'][lane]['redo'] + self.data['verifiers'][lane]['spot']
                  if ONE_GO.search(' '.join(row[1:]))}
        finished = collections.defaultdict(list)
        for lane in self.data['finders']:
            if self.done('finders', lane):
                finished[chunk_of(lane)].append(lane)
        for lane, info in sorted(self.data['finders'].items()):
            m = re.match(r'done: (\d+) functions?, (\d+) leads?', info['status'])
            if m and (int(m[1]), int(m[2])) != (sum(info['ledger'].values()), len(info['leads'])):
                self.problems.append(f'{lane}: STATUS says {m[1]} functions and {m[2]} leads, but LEDGER.tsv has '
                                     f'{sum(info["ledger"].values())} rows and FINDINGS.md {len(info["leads"])} leads')
        for chunk, row in sorted(self.chunks.items()):
            key = (row[1], row[2])
            per_class[key]['chunks'] += 1
            if chunk in xwp.DATA_ONLY:
                per_class[key]['data only, not reviewed'] += 1
                continue
            lanes = sorted(finished[chunk], key=redo_round)
            if not lanes:
                continue
            per_class[key]['finder done'] += 1
            for text, n in sorted(self.data['finders'][lanes[-1]]['ledger'].items()):
                word = first_word(text)
                if word not in LEDGER_VERDICTS:
                    self.problems.append(f'{lanes[-1]}: {n} LEDGER.tsv rows have the verdict {text!r}: counted as '
                                         'unrecognized verdict')
                    word = 'unrecognized verdict'
                functions[key][word] += n
            if lanes[-1] in one_go:
                per_class[key]['ledger written in one go'] += 1
            if redo_round(lanes[-1]):
                per_class[key]['redone'] += 1
        return per_class, functions

    def spot_checks(self):
        """Clean-row spot checks of the verifiers that count. A verifier's own verdict word on a sampled row (code-note,
        needs-lab, ...) means it found a lead there; a row with nothing to sample is skipped, any other row reported."""
        spot = collections.Counter()
        for lane in sorted(self.active):
            for finder, function, theirs, ours, _ in self.data['verifiers'][lane]['spot']:
                theirs, ours = first_word(theirs), first_word(ours)
                if ours in SPOT_PLACEHOLDERS:
                    continue
                if ours in VERIFIER_VERDICTS - {'refuted'}:
                    ours = 'lead'
                if {theirs, ours} <= LEDGER_VERDICTS:
                    spot['sampled'] += 1
                    spot['agree' if theirs == ours else 'disagree'] += 1
                else:
                    self.problems.append(f'{lane}: the SPOTCHECK.tsv row for {finder} {function} has the verdicts '
                                         f'{theirs!r} and {ours!r}: not counted')
        return spot

    def summary(self):
        """The page's counts, and the wave's lead rows (calibration leads are in summary['calibration'])."""
        per_class, functions = self.chunk_counts()
        rows = self.leads()
        for lab, results in sorted(self.lab_results.items()):
            for lead, word in sorted(results.items()):
                if (lab, lead) not in self.shown:
                    self.problems.append(f'{lab}: the result for {lead} ({word}) is not shown, because no lead in '
                                         'the table has it')
        wave = [row for row in rows if row['tree'] != 'calib']
        calibration = sum((v for (tree, _), v in per_class.items() if tree == 'calib'), collections.Counter())
        calibration_functions = sum((v for (tree, _), v in functions.items() if tree == 'calib'),
                                    collections.Counter())
        summary = {
            'per_class': {f'{t} {c}': dict(v) for (t, c), v in sorted(per_class.items()) if t != 'calib'},
            'functions': {f'{t} {c}': dict(v) for (t, c), v in sorted(functions.items()) if t != 'calib'},
            'verdicts': dict(collections.Counter(row['verdict'] for row in wave)),
            'verdicts_cross_family': dict(collections.Counter(row['verdict'] for row in wave
                                                              if row['cross_family'] is True)),
            'verdicts_family_unknown': dict(collections.Counter(row['verdict'] for row in wave
                                                                if row['cross_family'] == 'unknown')),
            'needs_lab': dict(collections.Counter(row['lab'] or 'pending' for row in wave
                                                  if row['verdict'] == 'needs-lab')),
            'lab_other_verdicts': dict(collections.Counter(row['lab'] for row in wave
                                                           if row['lab'] and row['verdict'] != 'needs-lab')),
            'spot_checks': dict(self.spot_checks()),
            'second_passes_pending': sorted(lane for lane in self.replaced_by
                                            if self.done('verifiers', lane) and lane not in self.superseded),
            'findings': [row for row in wave if row['verdict'] == 'confirmed-source' or row['lab'] == 'reproduced'],
            'variants_of_replaced_passes': [row for row in wave if row['replaced_by']],
            'calibration': {**calibration, 'functions': dict(calibration_functions),
                            'leads': [row for row in rows if row['tree'] == 'calib']},
            'verifiers_outside_queue': self.outside_queue,
            'verifiers_without_model_counts': sorted(lane for lane in self.active
                                                     if self.cross_family(lane) == 'unknown'),
            'problems': list(dict.fromkeys(self.problems)),
        }
        return summary, wave


def cell(value):
    return str(value).replace('|', '\\|').replace('\n', ' ')


def table(title, header, rows):
    lines = [f'## {title}', '', '| ' + ' | '.join(header) + ' |', '|' + '---|' * len(header)]
    lines += ['| ' + ' | '.join(cell(x) for x in row) + ' |' for row in rows]
    return '\n'.join(lines) + '\n'


def render(summary):
    cols = ['chunks', 'finder done', 'data only, not reviewed', 'ledger written in one go', 'redone']
    words = sorted({w for v in summary['functions'].values() for w in v})
    calibration = summary['calibration']
    other = ', '.join(f'{word} {n}' for word, n in sorted(summary['lab_other_verdicts'].items()))
    md = [table('Problems: the counts below leave these out, or count them as unrecognized', ['problem'],
                [[p] for p in summary['problems']])] if summary['problems'] else []
    md += [table('Chunks per tree and class', ['tree class'] + cols,
                 [[k] + [v.get(c, 0) for c in cols] for k, v in summary['per_class'].items()]),
           table('Calibration chunks (scored separately, and in no other count here)', ['chunks', 'finder done', 'leads'],
                 [[calibration.get('chunks', 0), calibration.get('finder done', 0), len(calibration['leads'])]]),
           table('Functions per tree and class (finder ledger verdicts)', ['tree class'] + words,
                 [[k] + [v.get(w, 0) for w in words] for k, v in summary['functions'].items()]),
           table('Leads by verifier verdict',
                 ['verdict', 'all', 'by a verifier of another family', "verifier's models not counted yet"],
                 [[w, n, summary['verdicts_cross_family'].get(w, 0), summary['verdicts_family_unknown'].get(w, 0)]
                  for w, n in sorted(summary['verdicts'].items())]),
           table('Needs-lab leads', ['lab result', 'leads'], sorted(summary['needs_lab'].items())),
           *([f'Leads with another verdict also have lab results, not counted above: {other}. The findings list every '
              'reproduced lead, whatever its verdict.\n'] if other else []),
           table('Clean-row spot checks', ['', 'rows'], sorted(summary['spot_checks'].items())),
           table('Findings (confirmed from the source, or reproduced in the lab)',
                 ['lead', 'where', 'tree', 'verdict', 'lab', 'cross-family'],
                 [[f['lead'], f['where'], f['tree'], f['verdict'], f['lab'] or '-', f['cross_family']]
                  for f in summary['findings']])]
    if summary['variants_of_replaced_passes']:
        md += [table('Variants of replaced first passes, kept because a lab lane tested them',
                     ['lead', 'where', 'verdict', 'found by', 'replaced by', 'lab lane', 'lab'],
                     [[v['lead'], v['where'], v['verdict'], v['verifier'], v['replaced_by'], v['lab_lane'], v['lab']]
                      for v in summary['variants_of_replaced_passes']]),
               "A second pass doesn't reuse the first pass's variant ids, so it may list one of these defects again "
               'under its own id.\n']
    if summary['second_passes_pending']:
        md.append('Second passes not finished yet, so these first passes still count: '
                  + ', '.join(summary['second_passes_pending']) + '.\n')
    if summary['verifiers_without_model_counts']:
        md.append('Verifier lanes without recorded transcript model counts: '
                  + ', '.join(summary['verifiers_without_model_counts']) + '.\n')
    return '\n'.join(md)


def write(path, text):
    """Replace path in one step, so a reader never sees half a file; the temporary name is this run's own."""
    tmp = path.with_name(f'{path.name}.{os.getpid()}.tmp')
    try:
        tmp.write_text(text, encoding='utf-8')
        os.replace(tmp, path)
    finally:
        tmp.unlink(missing_ok=True)


def main(out_dir):
    data = run_collect(os.environ.get('XENWAVE_LAB_HOST', 'aws'),
                       os.environ.get('XENWAVE_RUNS', '/srv/qubes-lab/runs/completion-20261212'))
    summary, leads = Wave(data).summary()
    out_dir = pathlib.Path(out_dir)
    out_dir.mkdir(parents=True, exist_ok=True)
    write(out_dir / 'coverage.json', json.dumps({'summary': summary, 'leads': leads}, indent=1) + '\n')
    write(out_dir / 'coverage.md', render(summary))
    print(json.dumps({k: summary[k] for k in ('verdicts', 'needs_lab', 'spot_checks')}),
          '| findings', len(summary['findings']), '| second passes pending', len(summary['second_passes_pending']),
          '| problems', len(summary['problems']))
    for problem in summary['problems']:
        print('PROBLEM:', problem, file=sys.stderr)
    return 2 if summary['problems'] else 0


if __name__ == '__main__':
    if len(sys.argv) != 2:
        raise SystemExit(__doc__)
    sys.exit(main(sys.argv[1]))

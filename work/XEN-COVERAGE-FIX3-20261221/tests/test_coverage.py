"""Hermetic tests of xenwave_coverage.py: fake lanes under tmp_path, collected with XENWAVE_LAB_HOST=local."""
import json
import os
import pathlib
import shutil
import subprocess
import sys

import pytest

SANDBOX = pathlib.Path(__file__).resolve().parent.parent
SOURCE = pathlib.Path(os.environ.get('COVERAGE_UNDER_TEST', SANDBOX))  # ORIG/ runs these tests on the earlier code
HEADERS = {'LEDGER.tsv': 'function\tstart\tend\tcallers\tuntrusted inputs\tchecks\tverdict\treason',
           'SPOTCHECK.tsv': 'lane\tfunction\treviewer verdict\tyour verdict\treason',
           'REDO.tsv': 'lane\tfunction\treason'}
CHUNKS = [('X44-0001', 'r44', 'G'), ('X44-0002', 'r44', 'G'), ('X44-0003', 'r44', 'G'), ('X44-0011', 'r44', 'G'),
          ('X44-0044', 'r44', 'G'), ('X44-0347', 'r44', 'BOOT'), ('X43-0099', 'r43', 'BOOT'), ('C-0001', 'calib', 'G')]
QUEUE = ['# Xen per-file wave. LANE MODEL THINK PROMPT [writer] [after=DEP,...]',
         'XF44-0001 ai-gateway/gemini/gemini-4-neon xhigh briefs/XF44-0001.prompt.md',
         'XV-PILOT anthropic/claude-opus-5-5 max briefs/XV-PILOT.prompt.md writer after=XF44-0003',
         'XV-001 anthropic/claude-opus-5-5 max briefs/XV-001.prompt.md after=XF44-0001,XF44-0002',
         'XV-002 anthropic/claude-opus-5-5 max briefs/XV-002.prompt.md after=XF44-0011',
         'XV-005 anthropic/claude-opus-5-5 max briefs/XV-005.prompt.md after=XF44-0044',
         'XV-048 anthropic/claude-opus-5-5 max briefs/XV-048.prompt.md after=XF43-0099',
         'XV-R01 anthropic/claude-opus-5-5 max briefs/XV-R01.prompt.md after=XF44-0044-R',
         'XV-001C anthropic/claude-opus-5-5 max briefs/XV-001C.prompt.md writer after=XF44-0001,XF44-0002',
         'XV-002B anthropic/claude-opus-5-5 max briefs/XV-002B.prompt.md writer after=XF44-0011']
DONE = 'done: 2 leads verified, 1 needs-lab, 0 redo'
LAB_DONE = 'done: 1 reproduced, 0 not reproduced, 0 blocked'


class World:
    """An orchestrator dir holding the collector and its input files, and a runs dir of fake lane outputs."""

    def __init__(self, root):
        self.here, self.runs, self.out = root / 'orchestrator', root / 'runs', root / 'out'
        (self.here / 'briefs').mkdir(parents=True)
        for name in ('xenwave_coverage.py', 'xenwave_prompts.py'):
            shutil.copy(SOURCE / name, self.here / name)
        self.put(self.here / 'xenwave-chunks.tsv', ['chunk id\ttree\tclass\tfiles and line ranges\tfunctions\tlines']
                 + [f'{chunk}\t{tree}\t{cls}\txen/f.c:1-90\t2\t90' for chunk, tree, cls in CHUNKS])
        self.put(self.here / 'xenwave.queue', QUEUE)
        self.put(self.here / 'xenwave-onego.tsv', [])  # followups writes it; the ORIG/ comparison run reads it
        self.state = {'models': {'XV-001B': {'gemini': 44, 'other': 22}, 'XV-002': {'gemini': 66, 'other': 57},
                                 'XV-005': {'gemini': 0, 'other': 182}},
                      'second_pass': {'XV-001B': 'XV-001C', 'XV-002': 'XV-002B'}}
        self.save_state()

    @staticmethod
    def put(path, lines):
        path.parent.mkdir(parents=True, exist_ok=True)
        path.write_text(''.join(line + '\n' for line in lines))

    def save_state(self):
        (self.here / 'xenwave-secondpass.json').write_text(json.dumps(self.state))

    def finder(self, lane, functions, leads, done=True):
        self.put(self.runs / lane / 'LEDGER.tsv', [HEADERS['LEDGER.tsv']]
                 + [f'{name}\t1\t9\tdo_op\tindex\tnone\t{verdict}\treason' for name, verdict in functions])
        self.put(self.runs / lane / 'FINDINGS.md', [f'## LEAD {lead} | {where} | {summary}\n\ndetails\n'
                                                     for lead, where, summary in leads])
        if done:
            self.put(self.runs / lane / 'STATUS', [f'done: {len(functions)} functions, {len(leads)} leads'])

    def verifier(self, lane, status, verdicts=(), variants=(), spot=()):
        (self.runs / lane).mkdir(parents=True)
        self.put(self.runs / lane / 'VERIFY.md', [f'VERDICT {lead}: {word}\n\nreasoning\n' for lead, word in verdicts])
        self.put(self.runs / lane / 'VARIANTS.md', [f'## LEAD {lead} | {where} | {summary}\nVERDICT {lead}: {word}\n'
                                                     for lead, where, summary, word in variants])
        self.put(self.runs / lane / 'SPOTCHECK.tsv', [HEADERS['SPOTCHECK.tsv']] + ['\t'.join(row) + '\tok' for row in spot])
        self.put(self.runs / lane / 'REDO.tsv', [HEADERS['REDO.tsv']])
        if status:
            self.put(self.runs / lane / 'STATUS', [status])

    def lab_brief(self, lab, verifier, leads):
        self.put(self.here / 'briefs' / f'{lab}.prompt.md', [
            f'TASK: Test, in a live lab, the possible code defects that the Xen per-file review recorded as '
            f'{", ".join(leads)}. For each one, check whether the code behaves as the verifier predicted. The verifier '
            f'marked them needs-lab: see R/{verifier}/VERIFY.md, or VARIANTS.md for leads whose id starts with V-.'])

    def lab(self, lab, status, lines):
        self.put(self.runs / lab / 'LAB.md', lines)
        if status:
            self.put(self.runs / lab / 'STATUS', [status])

    def finish_second_pass(self, verdicts=(('X44-0011-01', 'refuted'), ('X44-0011-02', 'needs-lab'))):
        self.verifier('XV-002B', DONE, verdicts=verdicts, spot=[('XF44-0011', 'd1', 'clean', 'clean')],
                      variants=[('V-002B-01', 'xen/common/d.c:401', 'second-pass variant', 'code-note')])

    def run(self, **env):
        env = {**os.environ, 'XENWAVE_LAB_HOST': 'local', 'XENWAVE_RUNS': str(self.runs), **env}
        return subprocess.run([sys.executable, '-B', str(self.here / 'xenwave_coverage.py'), str(self.out)],
                              env=env, capture_output=True, text=True, timeout=120)

    def coverage(self):
        proc = self.run()
        assert proc.returncode in (0, 2), proc.stderr
        return json.loads((self.out / 'coverage.json').read_text()), proc


@pytest.fixture
def world(tmp_path):
    w = World(tmp_path)
    w.finder('XF44-0001', [('a1', 'clean'), ('a2', 'lead')], [('X44-0001-01', 'xen/common/a.c:10', 'first lead')])
    w.finder('XF44-0002', [('b1', 'clean'), ('b2', 'lead')], [('X44-0002-01', 'xen/common/b.c:20', 'second lead')])
    w.finder('XF44-0003', [('c1', 'clean'), ('c2', 'lead')], [('X44-0003-01', 'xen/common/c.c:30', 'pilot lead')])
    w.finder('XF44-0011', [('d1', 'clean'), ('d2', 'lead'), ('d3', 'lead')],
             [('X44-0011-01', 'xen/common/d.c:40', 'third lead'), ('X44-0011-02', 'xen/common/d.c:41', 'fourth lead')])
    w.finder('XF44-0044', [('e1', 'clean'), ('e2', 'lead')], [('X44-0044-01', 'xen/common/e.c:50', 'fifth lead')])
    w.finder('XF44-0044-R', [('e1', 'clean'), ('e2', 'lead'), ('e3', 'lead'), ('e4', 'unreachable')],
             [('X44-0044R-01', 'xen/common/e.c:50', 'redo lead'), ('X44-0044R-02', 'xen/common/e.c:55', 'redo lead')])
    w.finder('XF43-0099', [('g1', 'lead')], [('X43-0099-01', 'xen/arch/x86/g.c:60', 'partial lead')], done=False)
    w.finder('XFC-0001', [('f1', 'clean'), ('f2', 'lead')], [('C-0001-01', 'calib/1/xen/irq.c:70', 'calibration lead')])
    w.verifier('XV-001', 'blocked: refused twice')
    w.verifier('XV-001B', DONE, verdicts=[('X44-0001-01', 'needs-lab'), ('X44-0002-01', 'needs-lab')],
               variants=[('V-001B-01', 'xen/common/b.c:200', 'variant of the second lead', 'confirmed-source')],
               spot=[('XF44-0001', 'a1', 'clean', 'clean'), ('XF44-0002', 'b1', 'clean', 'clean')])
    w.verifier('XV-001C', '')
    w.verifier('XV-002', DONE, verdicts=[('X44-0011-01', 'code-note'), ('X44-0011-02', 'needs-lab')],
               variants=[('V-002-01', 'xen/common/d.c:400', 'first-pass variant', 'needs-lab')],
               spot=[('XF44-0011', 'd1', 'clean', 'clean')])
    w.verifier('XV-005', DONE, verdicts=[('X44-0044-01', 'refuted')], spot=[('XF44-0044', 'e1', 'clean', 'clean')])
    w.verifier('XV-PILOT', 'blocked: refused twice')
    w.verifier('XV-PILOT-C', DONE, verdicts=[('X44-0003-01', 'code-note')], spot=[('XF44-0003', 'c1', 'clean', 'clean')])
    w.verifier('XV-PILOT-G', 'blocked: no source review', spot=[('XF44-0003', 'c1', 'clean', 'not-reviewed')])
    w.lab_brief('XL-001', 'XV-001B', ['X44-0001-01'])
    w.lab('XL-001', LAB_DONE, ['## LAB X44-0001-01: reproduced', '', 'decisive lines'])
    w.lab_brief('XL-002', 'XV-002', ['X44-0011-02', 'V-002-01'])
    return w


def lead(cov, lead_id):
    rows = [row for row in cov['leads'] + cov['summary'].get('calibration', {}).get('leads', [])
            if row['lead'] == lead_id]
    assert len(rows) == 1, f'{lead_id}: {rows}'
    return rows[0]


def lead_ids(cov):
    return [row['lead'] for row in cov['leads']]


def test_consistent_lanes_give_no_problems_and_exit_0(world):
    proc = world.run()
    assert (proc.returncode, json.loads((world.out / 'coverage.json').read_text())['summary'].get('problems')) == (0, [])


def test_verifier_outside_the_queue_counts_for_its_groups_finder_lanes(world):
    cov, _ = world.coverage()
    assert [lead(cov, x)['verifier'] for x in ('X44-0001-01', 'X44-0003-01', 'V-001B-01')] == [
        'XV-001B', 'XV-PILOT-C', 'XV-001B']


def test_finished_verifier_without_a_queue_group_is_reported(world):
    world.verifier('XV-077', DONE, verdicts=[('X44-0044-01', 'needs-lab')])
    cov, proc = world.coverage()
    assert proc.returncode == 2 and any('XV-077' in p for p in cov['summary']['problems'])


def test_finished_second_pass_replaces_the_first_pass_variants_and_verdicts(world):
    world.finish_second_pass()
    cov, _ = world.coverage()
    assert ('V-002-01' in lead_ids(cov), lead(cov, 'X44-0011-01')['verifier']) == (False, 'XV-002B')


def test_finished_second_pass_spot_checks_replace_the_first_pass_ones(world):
    shutil.rmtree(world.runs / 'XV-PILOT-G')
    world.finish_second_pass()
    cov, _ = world.coverage()
    assert cov['summary']['spot_checks'] == {'sampled': 5, 'agree': 5}


def test_lead_left_without_a_verdict_by_a_finished_second_pass_is_reported(world):
    world.finish_second_pass(verdicts=[('X44-0011-01', 'refuted')])
    cov, proc = world.coverage()
    assert (proc.returncode, lead(cov, 'X44-0011-02')['verdict']) == (2, 'missing verdict')


@pytest.mark.parametrize('record', [None, {'gemini': 0, 'other': 0}], ids=['no record', 'no turns counted'])
def test_verdict_is_cross_family_only_with_recorded_gemini_free_counts(world, record):
    world.state['models'].pop('XV-005')
    if record:
        world.state['models']['XV-005'] = record
    world.save_state()
    cov, _ = world.coverage()
    assert (lead(cov, 'X44-0044-01')['cross_family'], cov['summary']['verdicts_cross_family']) == ('unknown', {})


def test_spot_checks_skip_comments_headers_placeholders_and_unfinished_lanes(world):
    world.put(world.runs / 'XV-005' / 'SPOTCHECK.tsv', [
        '# Sample: 3 clean rows per reviewer ledger', '# XF44-0044 has two clean rows', HEADERS['SPOTCHECK.tsv'],
        'XF44-0044\te1\tclean\tclean (row text incomplete)\tverdict unaffected',
        'XF44-0044\te9\tclean\tlead (code-note)\tthe finder missed the index',
        'XF44-0044\t(no clean rows)\tnone\tnone\tnothing to sample',
        'XF44-0044\t(no clean or unreachable rows)\tlead 2, not-built 2\tnothing to sample\t-'])
    cov, _ = world.coverage()
    assert cov['summary']['spot_checks'] == {'sampled': 6, 'agree': 5, 'disagree': 1}


@pytest.mark.parametrize('damage', ['missing runs dir', 'empty runs dir', 'unreadable STATUS'])
def test_unusable_lab_report_fails_and_leaves_the_earlier_output(world, damage):
    world.out.mkdir()
    (world.out / 'coverage.json').write_text('earlier\n')
    if damage == 'unreadable STATUS':
        (world.runs / 'XV-005' / 'STATUS').unlink()
        (world.runs / 'XV-005' / 'STATUS').mkdir()
    else:
        shutil.rmtree(world.runs)
        if damage == 'empty runs dir':
            world.runs.mkdir()
    proc = world.run()
    assert (proc.returncode, (world.out / 'coverage.json').read_text(), (world.out / 'coverage.md').exists()) == (
        1, 'earlier\n', False)


def test_two_verdicts_for_one_lead_in_one_lane_are_reported(world):
    with open(world.runs / 'XV-005' / 'VERIFY.md', 'a') as f:
        f.write('VERDICT X44-0044-01: needs-lab\n')
    cov, proc = world.coverage()
    assert (proc.returncode, lead(cov, 'X44-0044-01')['verdict']) == (2, 'conflicting verdicts')


def test_verdict_for_a_lead_its_finder_lanes_lack_is_reported(world):
    with open(world.runs / 'XV-005' / 'VERIFY.md', 'a') as f:
        f.write('VERDICT X44-0044-09: refuted\n')
    cov, proc = world.coverage()
    assert proc.returncode == 2 and any('X44-0044-09' in p for p in cov['summary']['problems'])


def test_verifier_of_a_calibration_lane_matches_its_leads(world):
    world.put(world.here / 'xenwave.queue', [*QUEUE, 'XV-C01 anthropic/claude-opus-5-5 max p.md after=XFC-0001'])
    world.verifier('XV-C01', DONE, verdicts=[('C-0001-01', 'refuted')])
    cov, _ = world.coverage()
    assert lead(cov, 'C-0001-01')['verdict'] == 'refuted'


def test_variant_location_and_summary_come_from_its_lead_header(world):
    cov, _ = world.coverage()
    row = lead(cov, 'V-002-01')
    assert (row['where'], row['summary']) == ('xen/common/d.c:400', 'first-pass variant')


def test_lab_result_of_an_unfinished_lab_lane_is_ignored(world):
    world.lab('XL-002', '', ['LAB X44-0011-02: reproduced'])
    cov, _ = world.coverage()
    assert (lead(cov, 'X44-0011-02')['lab'], 'X44-0011-02' in [f['lead'] for f in cov['summary']['findings']]) == (
        None, False)


def test_lab_result_written_as_a_heading_counts(world):
    cov, _ = world.coverage()
    assert (lead(cov, 'X44-0001-01')['lab'], 'X44-0001-01' in [f['lead'] for f in cov['summary']['findings']]) == (
        'reproduced', True)


def test_retried_lab_lane_with_a_suffix_counts(world):
    world.lab_brief('XL-001B', 'XV-001B', ['X44-0002-01'])
    world.lab('XL-001B', 'done: 0 reproduced, 1 not reproduced, 0 blocked', ['LAB X44-0002-01: not-reproduced'])
    cov, _ = world.coverage()
    assert (lead(cov, 'X44-0002-01')['lab_lane'], lead(cov, 'X44-0002-01')['lab']) == ('XL-001B', 'not-reproduced')


def test_lab_lane_is_not_attached_to_a_lead_without_a_verdict(world):
    world.lab_brief('XL-004', 'XV-R01', ['X44-0044R-01'])
    cov, _ = world.coverage()
    assert lead(cov, 'X44-0044R-01')['lab_lane'] is None


def test_first_pass_lab_result_stays_with_its_lead_after_the_second_pass(world):
    world.finish_second_pass()
    world.lab('XL-002', LAB_DONE, ['## LAB X44-0011-02: reproduced', '## LAB V-002-01: reproduced'])
    cov, _ = world.coverage()
    assert (lead(cov, 'X44-0011-02')['verifier'], lead(cov, 'X44-0011-02')['lab']) == ('XV-002B', 'reproduced')


def test_variant_of_a_replaced_pass_stays_when_a_lab_has_a_result_for_it(world):
    world.finish_second_pass()
    world.lab('XL-002', LAB_DONE, ['## LAB X44-0011-02: reproduced', '## LAB V-002-01: reproduced'])
    cov, proc = world.coverage()
    row = lead(cov, 'V-002-01')
    assert (proc.returncode, row['verifier'], row['replaced_by'], row['lab'],
            [f['lead'] for f in cov['summary']['findings'] if f['replaced_by']]) == (
        0, 'XV-002', 'XV-002B', 'reproduced', ['V-002-01'])


def test_lab_result_for_a_lead_no_row_has_is_reported(world):
    world.lab_brief('XL-005', 'XV-002', ['V-002-07'])
    world.lab('XL-005', LAB_DONE, ['## LAB V-002-07: reproduced'])
    cov, proc = world.coverage()
    assert proc.returncode == 2 and any('V-002-07' in p for p in cov['summary']['problems'])


def test_lead_of_a_lab_blocked_on_hardware_shows_blocked(world):
    world.lab('XL-002', 'blocked: hardware AMD Zen 4', ['HARDWARE-NEEDED X44-0011-02: an AMD Zen 4 host for SVM'])
    cov, _ = world.coverage()
    assert (lead(cov, 'X44-0011-02')['lab'], lead(cov, 'V-002-01')['lab'], cov['summary']['needs_lab']) == (
        'blocked', 'blocked', {'reproduced': 1, 'pending': 1, 'blocked': 2})


def test_two_results_for_one_lead_in_one_lab_are_reported(world):
    world.lab('XL-001', LAB_DONE, ['LAB X44-0001-01: reproduced', 'LAB X44-0001-01: not-reproduced'])
    cov, proc = world.coverage()
    assert (proc.returncode, lead(cov, 'X44-0001-01')['lab']) == (2, 'conflicting lab results')


def test_finished_redo_ledger_replaces_the_chunks_function_counts(world):
    cov, _ = world.coverage()
    assert cov['summary']['functions']['r44 G'] == {'clean': 5, 'lead': 7, 'unreachable': 1}


def test_leads_of_a_running_finder_stay_out(world):
    cov, _ = world.coverage()
    assert 'X43-0099-01' not in lead_ids(cov)


def test_one_go_ledgers_come_from_the_finished_verifiers_redo_rows(world):
    world.put(world.runs / 'XV-001B' / 'REDO.tsv', [
        HEADERS['REDO.tsv'], 'XF44-0002\t(LEDGER.times)\tledger written in one go: 2 rows at one time'])
    cov, _ = world.coverage()
    assert cov['summary']['per_class']['r44 G'].get('ledger written in one go') == 1


def test_calibration_chunk_and_leads_stay_out_of_the_wave_counts(world):
    cov, _ = world.coverage()
    calibration = cov['summary'].get('calibration', {})
    assert ('calib G' in cov['summary']['per_class'], calibration.get('chunks'), calibration.get('finder done'),
            [row['lead'] for row in calibration.get('leads', [])], cov['summary']['verdicts']['no verdict yet']) == (
        False, 1, 1, ['C-0001-01'], 2)


def test_leads_are_listed_in_lead_order(world):
    cov, _ = world.coverage()
    assert lead_ids(cov) == sorted(lead_ids(cov))


def test_markdown_escapes_a_pipe_in_a_cell(world):
    with open(world.runs / 'XV-002' / 'VARIANTS.md', 'a') as f:
        f.write('## LEAD V-002-0|2 | xen/common/d.c:402 | odd id\nVERDICT V-002-0|2: confirmed-source\n')
    world.coverage()
    row = next(line for line in (world.out / 'coverage.md').read_text().splitlines()
               if line.startswith('| V-002-0') and 'confirmed-source' in line)
    assert 'V-002-0\\|2' in row


def test_markdown_names_the_pending_second_passes(world):
    world.coverage()
    assert 'XV-001B, XV-002' in (world.out / 'coverage.md').read_text()


def test_blank_line_in_the_chunk_table_is_ignored(world):
    with open(world.here / 'xenwave-chunks.tsv', 'a') as f:
        f.write('\n')
    assert world.run().returncode == 0


def test_variant_takes_the_tree_and_class_of_its_verifiers_finder_lanes(world):
    cov, _ = world.coverage()
    assert (lead(cov, 'V-002-01')['tree'], lead(cov, 'V-002-01')['class']) == ('r44', 'G')


# Second review round: R1, R2 and N1 to N7 of coverage-fix2/REVIEW.md.

@pytest.mark.parametrize('line, result', [('## LAB X44-0001-01: not reproduced', 'not-reproduced'),
                                          ('## LAB X44-0001-01: reproduced.', 'reproduced')])
def test_lab_line_is_read_as_the_lab_brief_writes_it(world, line, result):
    world.lab('XL-001', LAB_DONE, [line])
    cov, proc = world.coverage()
    assert (proc.returncode, lead(cov, 'X44-0001-01')['lab']) == (0, result)


@pytest.mark.parametrize('text', ['refuted.', '**refuted**'])
def test_verdict_is_read_as_the_verifier_brief_writes_it(world, text):
    world.put(world.runs / 'XV-005' / 'VERIFY.md', [f'VERDICT X44-0044-01: {text}'])
    cov, proc = world.coverage()
    assert (proc.returncode, lead(cov, 'X44-0044-01')['verdict']) == (0, 'refuted')


def test_ledger_verdict_with_punctuation_counts_as_its_word(world):
    world.finder('XF44-0001', [('a1', 'clean,'), ('a2', 'lead')], [('X44-0001-01', 'xen/common/a.c:10', 'first lead')])
    cov, proc = world.coverage()
    assert (proc.returncode, cov['summary']['functions']['r44 G']) == (0, {'clean': 5, 'lead': 7, 'unreachable': 1})


def test_unknown_verdict_word_is_counted_as_unrecognized_and_reported(world):
    world.put(world.runs / 'XV-005' / 'VERIFY.md', ['VERDICT X44-0044-01: refutd'])
    cov, proc = world.coverage()
    assert (proc.returncode, lead(cov, 'X44-0044-01')['verdict']) == (2, 'unrecognized verdict')


def test_unknown_lab_word_is_counted_as_unrecognized_and_reported(world):
    world.lab('XL-001', LAB_DONE, ['## LAB X44-0001-01: inconclusive'])
    cov, proc = world.coverage()
    assert (proc.returncode, lead(cov, 'X44-0001-01')['lab']) == (2, 'unrecognized lab result')


def test_unknown_ledger_word_is_counted_as_unrecognized_and_reported(world):
    world.finder('XF44-0001', [('a1', 'maybe'), ('a2', 'lead')], [('X44-0001-01', 'xen/common/a.c:10', 'first lead')])
    cov, proc = world.coverage()
    assert (proc.returncode, cov['summary']['functions']['r44 G'].get('unrecognized verdict')) == (2, 1)


def test_spot_check_rows_with_a_verifier_word_or_punctuation_count(world):
    world.put(world.runs / 'XV-005' / 'SPOTCHECK.tsv', [
        HEADERS['SPOTCHECK.tsv'], 'XF44-0044\te1\tclean\tlead(code-note)\tindex unchecked',
        'XF44-0044\te2\tclean\tcode-note\tindex unchecked', 'XF44-0044\te3\tclean\tclean,\trow is right'])
    cov, proc = world.coverage()
    assert (proc.returncode, cov['summary']['spot_checks']) == (0, {'sampled': 7, 'agree': 5, 'disagree': 2})


def test_spot_check_rows_with_nothing_to_sample_give_no_problem(world):
    world.put(world.runs / 'XV-005' / 'SPOTCHECK.tsv', [
        HEADERS['SPOTCHECK.tsv'], 'XF44-0044\t(no clean rows)\tnone\tnone\t-',
        'XF44-0044\t(no clean or unreachable rows)\tlead 2, not-built 2\tnothing to sample\t-',
        'XF44-0044\te1\tclean\t-\tnot sampled'])
    assert world.run().returncode == 0


def test_repeated_bad_verdict_line_is_reported_once(world):
    world.put(world.runs / 'XV-005' / 'VERIFY.md', ['VERDICT X44-0044-01: refutd', '', 'VERDICT X44-0044-01: refutd'])
    cov, _ = world.coverage()
    assert len([p for p in cov['summary']['problems'] if 'X44-0044-01' in p]) == 1


def test_spot_check_row_with_an_unknown_verdict_is_reported(world):
    world.put(world.runs / 'XV-005' / 'SPOTCHECK.tsv',
              [HEADERS['SPOTCHECK.tsv'], 'XF44-0044\te1\tclean\tmaybe\tunsure'])
    cov, proc = world.coverage()
    assert proc.returncode == 2 and any('XF44-0044 e1' in p for p in cov['summary']['problems'])


def test_plain_file_named_like_a_lane_is_skipped(world):
    (world.runs / 'XV-notes.txt').write_text('notes\n')
    assert world.run().returncode == 0


def test_non_finder_lane_in_an_after_list_is_ignored(world):
    world.put(world.here / 'xenwave.queue',
              [line.replace('after=XF44-0011', 'after=XF44-0011,PREP-01') for line in QUEUE])
    cov, proc = world.coverage()
    assert (proc.returncode, lead(cov, 'V-002-01')['tree']) == (0, 'r44')


def test_second_different_lead_header_for_a_variant_is_reported(world):
    with open(world.runs / 'XV-002' / 'VARIANTS.md', 'a') as f:
        f.write('## LEAD V-002-01 | xen/common/d.c:999 | another place\n')
    cov, proc = world.coverage()
    assert (proc.returncode, lead(cov, 'V-002-01')['where']) == (2, 'xen/common/d.c:400')


@pytest.mark.parametrize('finished', [False, True], ids=['labs running', 'labs finished'])
def test_newest_lab_lane_is_picked_by_number(world, finished):
    for lab in ('XL-999', 'XL-1000'):
        world.lab_brief(lab, 'XV-001B', ['X44-0002-01'])
        if finished:
            world.lab(lab, 'done: 0 reproduced, 1 not reproduced, 0 blocked', ['LAB X44-0002-01: not-reproduced'])
    cov, _ = world.coverage()
    assert lead(cov, 'X44-0002-01')['lab_lane'] == 'XL-1000'


def test_first_of_three_passes_takes_the_queue_line_of_the_last(world):
    world.put(world.here / 'xenwave.queue', [line.replace('XV-005 ', 'XV-077C ') for line in QUEUE])
    world.state['second_pass'].update({'XV-077': 'XV-077B', 'XV-077B': 'XV-077C'})
    world.save_state()
    (world.runs / 'XV-005').rename(world.runs / 'XV-077')
    cov, proc = world.coverage()
    assert (proc.returncode, lead(cov, 'X44-0044-01')['verifier']) == (0, 'XV-077')


def test_loop_in_the_second_pass_state_is_reported(world):
    world.finish_second_pass()
    world.state['second_pass']['XV-002B'] = 'XV-002'
    world.save_state()
    cov, proc = world.coverage()
    assert proc.returncode == 2 and any('loop' in p for p in cov['summary']['problems'])


def test_temporary_file_left_by_another_run_does_not_stop_this_one(world):
    (world.out / 'coverage.json.tmp').mkdir(parents=True)
    assert world.run().returncode == 0


def test_lab_report_of_the_wrong_shape_fails_without_a_traceback(world, tmp_path):
    fake = tmp_path / 'bin' / 'bash'
    world.put(fake, ['#!/bin/sh', 'cat > /dev/null', "echo '[]'"])
    fake.chmod(0o755)
    proc = world.run(PATH=f'{fake.parent}:{os.environ["PATH"]}')
    assert (proc.returncode, 'Traceback' in proc.stderr, (world.out / 'coverage.json').exists()) == (1, False, False)


@pytest.mark.parametrize('reason, one_go', [
    ('row is right; ledger written in one go', 1),
    ("LEDGER.times in 8 batches, not one row per function; not in one go by the brief's test", 0)])
def test_one_go_ledger_noted_in_a_spot_check_reason_counts(world, reason, one_go):
    world.put(world.runs / 'XV-001B' / 'SPOTCHECK.tsv',
              [HEADERS['SPOTCHECK.tsv'], f'XF44-0002\tb1\tclean\tclean\t{reason}'])
    cov, _ = world.coverage()
    assert cov['summary']['per_class']['r44 G'].get('ledger written in one go', 0) == one_go


def test_redo_row_mentioning_one_go_without_the_briefs_words_is_no_one_go_flag(world):
    world.put(world.runs / 'XV-001B' / 'REDO.tsv', [
        HEADERS['REDO.tsv'], 'XF44-0002\tb1\tmarked clean although it misses the index check; not written in one go'])
    cov, _ = world.coverage()
    assert cov['summary']['per_class']['r44 G'].get('ledger written in one go', 0) == 0


# Third review round: B1 and N1 to N6 of coverage-fix3/REVIEW.md, and model records that aren't two whole numbers.

FILTERED = 'blocked: provider content filters on every family, no records; split into single-lead lanes'


def test_variant_of_a_replaced_pass_leaves_when_its_only_lab_lane_was_blocked(world):
    world.finish_second_pass()
    world.put(world.runs / 'XL-002' / 'STATUS', [FILTERED])
    cov, proc = world.coverage()
    assert (proc.returncode, 'V-002-01' in lead_ids(cov), lead(cov, 'X44-0011-02')['lab'],
            cov['summary']['needs_lab']) == (0, False, 'blocked', {'reproduced': 1, 'pending': 1, 'blocked': 1})


@pytest.mark.parametrize('replacement, result', [
    (None, None), (('blocked: hardware AMD Zen 4', []), 'blocked'),
    ((LAB_DONE, ['LAB X44-0011-02: reproduced']), 'reproduced')],
    ids=['replacement running', 'replacement blocked too', 'replacement reproduced'])
def test_lab_lane_briefed_after_a_blocked_one_decides_the_result(world, replacement, result):
    world.finish_second_pass()
    world.put(world.runs / 'XL-002' / 'STATUS', [FILTERED])
    world.lab_brief('XL-050', 'XV-002B', ['X44-0011-02'])
    if replacement:
        world.lab('XL-050', *replacement)
    cov, _ = world.coverage()
    assert (lead(cov, 'X44-0011-02')['lab_lane'], lead(cov, 'X44-0011-02')['lab']) == ('XL-050', result)


@pytest.mark.parametrize('after', ['', ' after=XV-001B,XV-005'], ids=['no after list', 'after list of verifiers'])
def test_variant_sweep_lane_counts_its_own_variants(world, after):
    world.put(world.here / 'xenwave.queue', [*QUEUE, f'XV-SW01 anthropic/claude-opus-5-5 max p.md writer{after}'])
    world.verifier('XV-SW01', 'done: 2 leads searched, 0 needs-lab, 0 redo',
                   variants=[('V-SW01-01', 'xen/common/f.c:10', 'the same pattern in another file', 'code-note')])
    cov, proc = world.coverage()
    assert (proc.returncode, lead(cov, 'V-SW01-01')['verdict']) == (0, 'code-note')


def test_lab_lane_named_without_a_number_is_read(world):
    world.lab_brief('XL-PILOT', 'XV-001B', ['X44-0002-01'])
    world.lab('XL-PILOT', 'done: 0 reproduced, 1 not reproduced, 0 blocked', ['LAB X44-0002-01: not-reproduced'])
    cov, proc = world.coverage()
    row = lead(cov, 'X44-0002-01')
    assert (proc.returncode, row['lab_lane'], row['lab']) == (0, 'XL-PILOT', 'not-reproduced')


@pytest.mark.parametrize('text, status, result', [('not  reproduced', 0, 'not-reproduced'),
                                                  ('reproduced2', 2, 'unrecognized lab result')])
def test_lab_word_is_read_whole(world, text, status, result):
    world.lab('XL-001', LAB_DONE, [f'## LAB X44-0001-01: {text}'])
    cov, proc = world.coverage()
    assert (proc.returncode, lead(cov, 'X44-0001-01')['lab']) == (status, result)


def test_negated_one_go_words_are_no_one_go_flag(world):
    world.put(world.runs / 'XV-001B' / 'SPOTCHECK.tsv',
              [HEADERS['SPOTCHECK.tsv'], 'XF44-0002\tb1\tclean\tclean\trow is right; not a ledger written in one go'])
    cov, _ = world.coverage()
    assert cov['summary']['per_class']['r44 G'].get('ledger written in one go', 0) == 0


def test_one_go_words_in_a_fourth_redo_column_count(world):
    world.put(world.runs / 'XV-001B' / 'REDO.tsv',
              [HEADERS['REDO.tsv'], 'XF44-0002\t(LEDGER.times)\t2 rows at one time\tledger written in one go'])
    cov, _ = world.coverage()
    assert cov['summary']['per_class']['r44 G'].get('ledger written in one go', 0) == 1


def test_variant_id_reused_by_the_second_pass_is_one_lead(world):
    world.finish_second_pass()
    with open(world.runs / 'XV-002B' / 'VARIANTS.md', 'a') as f:
        f.write('## LEAD V-002-01 | xen/common/d.c:400 | the first-pass variant, found again\n'
                'VERDICT V-002-01: needs-lab\n')
    world.lab('XL-002', LAB_DONE, ['## LAB X44-0011-02: reproduced', '## LAB V-002-01: reproduced'])
    cov, proc = world.coverage()
    row = lead(cov, 'V-002-01')
    assert (proc.returncode, row['verifier'], row['replaced_by'], row['lab']) == (0, 'XV-002B', None, 'reproduced')


def test_second_pass_outside_the_queue_takes_the_queue_line_of_the_pass_it_replaced(world):
    world.state['second_pass']['XV-005'] = 'XV-005-S2'
    world.save_state()
    world.verifier('XV-005-S2', DONE, verdicts=[('X44-0044-01', 'code-note')])
    cov, proc = world.coverage()
    assert (proc.returncode, lead(cov, 'X44-0044-01')['verifier']) == (0, 'XV-005-S2')


def test_lab_results_of_leads_with_another_verdict_are_counted_apart(world):
    world.lab_brief('XL-006', 'XV-002', ['X44-0011-01'])
    world.lab('XL-006', LAB_DONE, ['## LAB X44-0011-01: reproduced'])
    cov, proc = world.coverage()
    assert (proc.returncode, cov['summary']['needs_lab'], cov['summary'].get('lab_other_verdicts')) == (
        0, {'reproduced': 1, 'pending': 3}, {'reproduced': 1})


@pytest.mark.parametrize('record', [{'other': 182}, {'gemini': None, 'other': 182}, 'counted'],
                         ids=['no gemini count', 'gemini count not a number', 'not a record'])
def test_incomplete_model_record_is_family_unknown_and_reported(world, record):
    world.state['models']['XV-005'] = record
    world.save_state()
    cov, proc = world.coverage()
    assert (proc.returncode, lead(cov, 'X44-0044-01')['cross_family']) == (2, 'unknown')

"""Tests for `xenwave_prompts.py followups`, run on a copy of the script and its templates in a temporary directory.

Both hosts are `local`, the runs directory and the lane transcripts are fake trees under tmp_path, and a fake `ssh` on
PATH stands in for a host that fails or cuts its output short, so no test reads or writes anything outside tmp_path.
"""
import fcntl
import importlib.util
import json
import os
import pathlib
import select
import shutil
import subprocess
import sys

import pytest

LEDGER = pathlib.Path(__file__).resolve().parents[1] / 'ledger'
TEMPLATES = ['REMOTE-LANE-HEADER.md', 'XEN-FINDER.template.md', 'XEN-FINDER-D0.template.md',
             'XEN-VERIFIER-CC.template.md', 'XEN-LAB.template.md']
GEMINI = 'ai-gateway/gemini/gemini-4-neon xhigh'
CLAUDE = 'anthropic/claude-opus-5-5 max'
GROUP1 = [f'XF44-{n:04d}' for n in range(1, 7)] + ['XFC-0001']
GROUP2 = [f'XF44-{n:04d}' for n in range(7, 13)]
# What the world below queues: a lab lane for XV-001's new lead (X44-0001-01 already has XL-001), one for XV-002's lead
# although XV-002 fell back to Gemini (a live test is a check of its own), and a Claude-only second pass of XV-002.
BASE = ['XL-002', 'XL-003', 'XV-002S']
FAKE_SSH = '''#!/bin/bash
# FAKE_SSH=fail fails like a host that can't be reached; FAKE_SSH=truncate runs the command here and drops the last line
while [ "${1#-}" != "$1" ]; do [ "$1" = -o ] && shift; shift; done
shift
case "$FAKE_SSH" in
  fail) echo 'ssh: connect to host fakehost port 22: Connection refused' >&2; exit 255;;
  truncate) "$@" | head -n -1;;
esac
'''


def verifier_dir(runs, lane, verdicts):
    lane_dir = runs / lane
    lane_dir.mkdir(parents=True)
    (lane_dir / 'VERIFY.md').write_text(''.join(f'VERDICT {lead}: {verdict}\n' for lead, verdict in verdicts))
    (lane_dir / 'VARIANTS.md').write_text('')
    (lane_dir / 'REDO.tsv').write_text('lane\tfunction\treason\n')
    (lane_dir / 'SUMMARY.md').write_text('counts per verdict\n')
    (lane_dir / 'STATUS').write_text(f'done: {len(verdicts)} leads verified\n')


def transcript(path, *models):
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text(''.join(json.dumps({'type': 'message_end', 'message': {'role': 'assistant', 'model': model}}) + '\n'
                            for model in models))


@pytest.fixture
def world(tmp_path):
    ledger = tmp_path / 'ledger'
    (ledger / 'briefs').mkdir(parents=True)
    shutil.copy(LEDGER / 'xenwave_prompts.py', ledger)
    for name in TEMPLATES:
        shutil.copy(LEDGER / 'briefs' / name, ledger / 'briefs')
    rows = [f'X44-{n:04d}\tr44\tG\txen/common/f{n}.c:1-100\t3\t100\tG01 test' for n in range(1, 13)]
    rows.append('C-0001\tcalib\tG\tcalib/1/xen/arch/x86/irq.c:1-100\t3\t100\tCAL calibration')
    (ledger / 'xenwave-chunks.tsv').write_text(
        'chunk id\ttree\tclass\tfiles and line ranges\tfunctions\tlines\tpriority\n' + ''.join(f'{r}\n' for r in rows))
    wave = [f'{lane} {GEMINI} /briefs/{lane}.prompt.md' for lane in GROUP1]
    wave.append(f'XV-001 {CLAUDE} /briefs/XV-001.prompt.md after={",".join(GROUP1)}')
    wave += [f'{lane} {GEMINI} /briefs/{lane}.prompt.md' for lane in GROUP2]
    wave.append(f'XV-002 {CLAUDE} /briefs/XV-002.prompt.md after={",".join(GROUP2)}')
    (ledger / 'xenwave.queue').write_text(''.join(f'{line}\n' for line in wave))
    lab = subprocess.run([sys.executable, ledger / 'xenwave_prompts.py', 'lab', '1', 'XV-000', 'X44-0001-01'],
                         capture_output=True, text=True, check=True).stdout
    (ledger / 'xenlab.queue').write_text('# lab lanes\n' + lab)
    verifier_dir(tmp_path / 'runs', 'XV-001', [('X44-0001-01', 'needs-lab'), ('X44-0002-01', 'needs-lab'),
                                                ('X44-0003-01', 'refuted')])
    verifier_dir(tmp_path / 'runs', 'XV-002', [('X44-0007-01', 'needs-lab')])
    transcript(tmp_path / 'lanes' / 'XV-001' / 'out.jsonl', 'claude-opus-5-5', 'claude-opus-5-5')
    transcript(tmp_path / 'lanes' / 'XV-002' / 'out.jsonl', 'claude-opus-5-5')
    transcript(tmp_path / 'lanes' / 'XV-002' / 'attempt-1' / 'out.jsonl', 'gemini/gemini-4-neon', 'gemini/gemini-4-neon')
    (tmp_path / 'bin').mkdir()
    (tmp_path / 'bin' / 'ssh').write_text(FAKE_SSH)
    (tmp_path / 'bin' / 'ssh').chmod(0o755)
    return tmp_path


def command(world, *args):
    ledger = world / 'ledger'
    return [sys.executable, ledger / 'xenwave_prompts.py', 'followups', ledger / 'xenwave-chunks.tsv',
            ledger / 'xenlab.queue', ledger / 'xenwave.queue', *args]


def environment(world, **overrides):
    return {**os.environ, 'XENWAVE_LAB_HOST': 'local', 'XENWAVE_RUNNER_HOST': 'local',
            'XENWAVE_RUNS': str(world / 'runs'), 'XENWAVE_LANES': str(world / 'lanes'),
            'PATH': f'{world / "bin"}{os.pathsep}{os.environ["PATH"]}', **overrides}


def followups(world, *args, **overrides):
    return subprocess.run(command(world, *args), capture_output=True, text=True, env=environment(world, **overrides),
                          timeout=60)


def followup_lanes(output):
    return [line.split()[1] for line in output.splitlines() if line.startswith('FOLLOWUP ')]


def queue_lines(world, queue):
    return [line for line in (world / 'ledger' / queue).read_text().splitlines() if line.strip() and line[0] != '#']


def queued(world, queue):
    return [line.split()[0] for line in queue_lines(world, queue)]


def redo_tsv(world, *rows):
    (world / 'runs' / 'XV-001' / 'REDO.tsv').write_text('lane\tfunction\treason\n' + ''.join(f'{r}\n' for r in rows))


def age(world):
    """Date every file of the ledger far back, so that any write by the run under test shows in its mtime."""
    for path in (world / 'ledger').rglob('*'):
        os.utime(path, ns=(10**9, 10**9))
    return world


def snapshot(world):
    """Inode, mtime and bytes of every ledger file but the lock file, which a run creates empty on first use."""
    return {path: (path.stat().st_ino, path.stat().st_mtime_ns, path.read_bytes())
            for path in (world / 'ledger').rglob('*') if path.is_file() and path.name != 'xenwave-followups.lock'}


def test_runner_failure_writes_nothing_and_a_rerun_queues_the_same_lanes(world):
    before = snapshot(age(world))
    failed = followups(world, XENWAVE_RUNNER_HOST='fakehost', FAKE_SSH='fail')
    assert failed.returncode != 0 and 'Connection refused' in failed.stderr
    assert snapshot(world) == before
    rerun = followups(world)
    assert rerun.returncode == 0, rerun.stderr
    assert followup_lanes(rerun.stdout) == BASE


def test_blank_lines_and_comments_in_the_wave_queue(world):
    queue = world / 'ledger' / 'xenwave.queue'
    queue.write_text(queue.read_text().replace('\nXV-002 ', '\n\n# second group\n\nXV-002 ', 1))
    result = followups(world)
    assert result.returncode == 0, result.stderr
    assert queue_lines(world, 'xenwave.queue')[-1].endswith(' writer after=' + ','.join(GROUP2))


def test_finished_verifier_without_a_queue_line_gets_a_warning_and_no_second_pass(world):
    queue = world / 'ledger' / 'xenwave.queue'
    queue.write_text(''.join(line for line in queue.read_text().splitlines(True) if not line.startswith('XV-002 ')))
    result = followups(world)
    assert result.returncode == 0, result.stderr
    assert 'FOLLOWUP-WARNING XV-002:' in result.stderr
    assert followup_lanes(result.stdout) == ['XL-002', 'XL-003']
    assert json.loads((world / 'ledger' / 'xenwave-secondpass.json').read_text())['second_pass'] == {}


@pytest.mark.parametrize('function, reason, redone', [
    ('(whole ledger)', 'ledger_check.py failed: 5 missing functions', True),
    ('(LEDGER.times)', 'ledger written in one go: all 40 rows within 5 minutes', False),
    ('(all LEDGER.times rows)', 'ledger written in one go: all 44 rows in 44 s; ledger_check.py passes', False),
    ('svm_vcpu_destroy', 'marked clean, but it misses the unmap; the ledger was also written in one go', True),
    ('xen/common/f3.c:my_func', 'marked clean, but it misses a check (the ledger was written in one go)', True),
    ('my_func()', 'marked clean, but it misses a check; ledger written in one go', True),
    ('(whole ledger)', 'ledger_check.py reports 5 missing functions; ledger written in one go', True),
], ids=['ledger-check-failure', 'one-go-only', 'one-go-with-passing-ledger-check', 'wrong-clean-row-says-one-go',
        'path-and-function-says-one-go', 'function-with-parentheses-says-one-go', 'ledger-check-missing-says-one-go'])
def test_redo_row_is_redone_or_recorded_as_one_go(world, function, reason, redone):
    redo_tsv(world, f'XF44-0003\t{function}\t{reason}')
    result = followups(world)
    assert result.returncode == 0, result.stderr
    one_go = (world / 'ledger' / 'xenwave-onego.tsv').read_text()
    assert ('XF44-0003-R' in queued(world, 'xenwave.queue'), one_go) == (redone, '' if redone else 'XV-001\tXF44-0003\n')


def test_tab_only_redo_line_is_ignored(world):
    redo_tsv(world, '\t', 'XF44-0004\tdo_thing\tmarked clean, but it misses a bounds check')
    result = followups(world)
    assert result.returncode == 0, result.stderr
    assert followup_lanes(result.stdout) == ['XL-002', 'XL-003', 'XF44-0004-R', 'XV-R01', 'XV-002S']


def test_redo_of_a_calibration_lane(world):
    redo_tsv(world, 'XFC-0001\tcalib_func\tmarked clean, but it misses a bounds check')
    result = followups(world)
    assert result.returncode == 0, result.stderr
    assert queued(world, 'xenwave.queue')[-3:] == ['XFC-0001-R', 'XV-R01', 'XV-002S']
    assert queue_lines(world, 'xenwave.queue')[-2].endswith(' after=XFC-0001-R')


def test_redo_of_a_redo_lane_gets_lead_ids_of_its_own(world):
    redo_tsv(world, 'XF44-0003-R\tdo_thing\tmarked clean, but it misses a bounds check')
    result = followups(world)
    assert result.returncode == 0, result.stderr
    assert '## LEAD X44-0003R2-<nn>' in (world / 'ledger' / 'briefs' / 'XF44-0003-R2.prompt.md').read_text()


def test_queued_lab_prompt_without_a_lead_list_stops_the_run(world):
    (world / 'ledger' / 'briefs' / 'XL-001.prompt.md').write_text('TASK: a lab brief in some other wording\n')
    before = snapshot(age(world))
    result = followups(world)
    assert result.returncode != 0 and 'no lead list' in result.stderr
    assert snapshot(world) == before


def test_second_run_without_new_data_writes_no_file_and_queues_nothing(world):
    assert followups(world).returncode == 0
    before = snapshot(age(world))
    result = followups(world)
    assert result.returncode == 0, result.stderr
    assert (followup_lanes(result.stdout), snapshot(world)) == ([], before)


def test_report_without_end_line_changes_nothing(world):
    before = snapshot(age(world))
    result = followups(world, XENWAVE_LAB_HOST='fakehost', FAKE_SSH='truncate')
    assert result.returncode != 0 and 'no END line' in result.stderr
    assert snapshot(world) == before


def test_queue_files_without_a_trailing_newline(world):
    old = {}
    for name in ('xenlab.queue', 'xenwave.queue'):
        path = world / 'ledger' / name
        old[name] = path.read_text().rstrip('\n')
        path.write_text(old[name])
    result = followups(world)
    assert result.returncode == 0, result.stderr
    lab, wave = ((world / 'ledger' / name).read_text().splitlines() for name in old)
    assert (lab[:-2], wave[:-1]) == (old['xenlab.queue'].splitlines(), old['xenwave.queue'].splitlines())
    assert [line.split()[0] for line in lab[-2:] + wave[-1:]] == BASE


def test_concurrent_runs_wait_for_each_other_and_queue_each_lane_once(world):
    with open(world / 'ledger' / 'xenwave-followups.lock', 'a') as lock:
        fcntl.flock(lock, fcntl.LOCK_EX)
        runs = [subprocess.Popen(command(world), stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True,
                                 env=environment(world)) for _ in range(2)]
        for run in runs:
            assert select.select([run.stdout], [], [], 30)[0], 'a run did not say that it waits for the lock'
            assert run.stdout.readline().startswith('FOLLOWUP-WAIT ')
    outputs = [run.communicate(timeout=60)[0] for run in runs]
    assert [run.returncode for run in runs] == [0, 0], outputs
    assert sorted(lane for output in outputs for lane in followup_lanes(output)) == sorted(BASE)
    assert queued(world, 'xenlab.queue')[-2:] + queued(world, 'xenwave.queue')[-1:] == BASE


@pytest.mark.parametrize('missing', ['STATUS', 'SUMMARY.md'])
def test_verifier_is_processed_only_once_it_has_finished(world, missing):
    (world / 'runs' / 'XV-002' / missing).unlink()
    result = followups(world)
    assert result.returncode == 0, result.stderr
    assert followup_lanes(result.stdout) == ['XL-002']


def test_status_done_without_colon_counts_as_done(world):
    (world / 'runs' / 'XV-002' / 'STATUS').write_text('done\n')
    result = followups(world)
    assert result.returncode == 0, result.stderr
    assert followup_lanes(result.stdout) == BASE


def test_dry_run_prints_what_a_real_run_queues_and_writes_nothing(world):
    before = snapshot(age(world))
    result = followups(world, '--dry-run')
    assert result.returncode == 0, result.stderr
    assert (followup_lanes(result.stdout), snapshot(world)) == (BASE, before)
    assert not (world / 'ledger' / 'xenwave-followups.lock').exists()


def test_lab_prompt_a_stopped_run_never_queued_does_not_hide_its_leads(world):
    subprocess.run([sys.executable, world / 'ledger' / 'xenwave_prompts.py', 'lab', '5', 'XV-001', 'X44-0002-01'],
                   capture_output=True, check=True)
    result = followups(world)
    assert result.returncode == 0, result.stderr
    assert followup_lanes(result.stdout) == ['XL-006', 'XL-007', 'XV-002S']


def test_needs_lab_lead_on_the_first_line_of_variants_is_queued(world):
    verify = world / 'runs' / 'XV-001' / 'VERIFY.md'
    verify.write_text(verify.read_text().rstrip('\n'))
    (world / 'runs' / 'XV-001' / 'VARIANTS.md').write_text('VERDICT V-001-01: needs-lab\n')
    result = followups(world)
    assert result.returncode == 0, result.stderr
    assert 'X44-0002-01, V-001-01' in (world / 'ledger' / 'briefs' / 'XL-002.prompt.md').read_text()


def test_verifier_without_transcript_is_checked_again_next_run(world):
    shutil.rmtree(world / 'lanes' / 'XV-001')
    result = followups(world)
    assert result.returncode == 0, result.stderr
    assert sorted(json.loads((world / 'ledger' / 'xenwave-secondpass.json').read_text())['models']) == ['XV-002']


def test_second_pass_in_the_queue_but_not_in_the_state_is_not_queued_again(world):
    queue = world / 'ledger' / 'xenwave.queue'
    queue.write_text(queue.read_text() + f'XV-002S {CLAUDE} /briefs/XV-002S.prompt.md writer after={",".join(GROUP2)}\n')
    result = followups(world)
    assert result.returncode == 0, result.stderr
    assert queued(world, 'xenwave.queue').count('XV-002S') == 1


def test_summary_counts_second_passes_apart_and_one_go_lanes_left_out_of_redos(world):
    redo_tsv(world, 'XF44-0003\t(LEDGER.times)\tledger written in one go', 'XF44-0003\tdo_thing\tmarked clean, but no',
             'XF44-0004\t(LEDGER.times)\tledger written in one go')
    result = followups(world)
    assert result.returncode == 0, result.stderr
    assert result.stdout.splitlines()[-1] == 'FOLLOWUP-SUMMARY labs=2 redo=2 second-pass=1 one-go-not-redone=1'


def load_script(world):
    """The world's copy of xenwave_prompts.py as a module; it reads the XENWAVE_* variables when it is loaded."""
    spec = importlib.util.spec_from_file_location('xenwave_prompts_copy', world / 'ledger' / 'xenwave_prompts.py')
    script = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(script)
    return script


def test_lab_lanes_run_on_neon_and_the_other_follow_ups_keep_their_models(world):
    redo_tsv(world, 'XF44-0004\tdo_thing\tmarked clean, but it misses a bounds check')
    result = followups(world)
    assert result.returncode == 0, result.stderr
    lines = queue_lines(world, 'xenlab.queue') + queue_lines(world, 'xenwave.queue')[-3:]
    assert [(line.split()[0], ' '.join(line.split()[1:3])) for line in lines] == [
        ('XL-001', GEMINI), ('XL-002', GEMINI), ('XL-003', GEMINI),
        ('XF44-0004-R', GEMINI), ('XV-R01', CLAUDE), ('XV-002S', CLAUDE)]


def test_model_counts_without_end_line_change_nothing(world):
    before = snapshot(age(world))
    result = followups(world, XENWAVE_RUNNER_HOST='fakehost', FAKE_SSH='truncate')
    assert result.returncode != 0 and 'no END line' in result.stderr
    assert snapshot(world) == before


def test_lock_is_released_when_a_run_stops_while_its_error_is_kept(world, monkeypatch):
    for key, value in environment(world, XENWAVE_LAB_HOST='fakehost', FAKE_SSH='truncate').items():
        monkeypatch.setenv(key, value)
    script, ledger = load_script(world), world / 'ledger'
    with pytest.raises(SystemExit) as stopped:
        script.followups(ledger / 'xenwave-chunks.tsv', ledger / 'xenlab.queue', ledger / 'xenwave.queue')
    with open(ledger / 'xenwave-followups.lock', 'a') as lock:
        fcntl.flock(lock, fcntl.LOCK_EX | fcntl.LOCK_NB)  # stopped still holds the frames of the run here
    assert 'no END line' in str(stopped.value)


def test_run_closes_every_file_it_opens(world):
    result = followups(world, PYTHONWARNINGS='error::ResourceWarning')
    assert result.returncode == 0, result.stderr
    assert 'ResourceWarning' not in result.stderr


def test_second_pass_in_the_queue_but_lost_from_the_state_is_written_back(world):
    queue = world / 'ledger' / 'xenwave.queue'
    queue.write_text(queue.read_text() + f'XV-002S {CLAUDE} /briefs/XV-002S.prompt.md writer after={",".join(GROUP2)}\n')
    verifier_dir(world / 'runs', 'XV-002S', [])
    transcript(world / 'lanes' / 'XV-002S' / 'out.jsonl', 'claude-opus-5-5', 'gemini/gemini-4-neon')
    result = followups(world)
    assert result.returncode == 0, result.stderr
    state = json.loads((world / 'ledger' / 'xenwave-secondpass.json').read_text())
    assert (state['second_pass'], followup_lanes(result.stdout)) == ({'XV-002': 'XV-002S'}, ['XL-002', 'XL-003'])


def test_one_go_ledger_noted_only_in_spotcheck_is_recorded(world):
    (world / 'runs' / 'XV-001' / 'SPOTCHECK.tsv').write_text(
        'lane\tfunction\treviewer verdict\tyour verdict\treason\n'
        '# sample: shuf -n 3, and 3 more rows for ledgers written in one go\n'
        'XF44-0005\tdo_thing\tclean\tclean\tThe caller bounds the index. Ledger written in one go.\n'
        'XF44-0006\tdo_other\tclean\tclean\tThe caller bounds the index, so none goes past the end.\n')
    result = followups(world)
    assert result.returncode == 0, result.stderr
    assert (world / 'ledger' / 'xenwave-onego.tsv').read_text() == 'XV-001\tXF44-0005\n'


def test_one_go_lane_noted_by_two_verifiers_counts_once(world):
    redo_tsv(world, 'XF44-0003\t(LEDGER.times)\tledger written in one go')
    verifier_dir(world / 'runs', 'XV-001B', [])
    (world / 'runs' / 'XV-001B' / 'REDO.tsv').write_text(
        'lane\tfunction\treason\nXF44-0003\t(LEDGER.times)\tledger written in one go\n')
    result = followups(world)
    assert result.returncode == 0, result.stderr
    assert result.stdout.splitlines()[-1] == 'FOLLOWUP-SUMMARY labs=2 redo=0 second-pass=1 one-go-not-redone=1'


def test_failed_write_leaves_no_temporary_file(world):
    before = snapshot(world)
    with pytest.raises(UnicodeEncodeError):
        load_script(world).replace_file(world / 'ledger' / 'xenwave.queue', 'XV-001 \udc80\n')
    assert snapshot(world) == before


def test_negated_one_go_in_spotcheck_is_not_recorded(world):
    reasons = [
        ("extra sample (LEDGER.times written in 8 batches, not one row per function; not in one go by the brief's test): "
         'the caller bounds the index', False),
        ("LEDGER.times spreads over 40 minutes, so the ledger wasn't written in one go", False),
        ('ledger written in one go, no clean rows', True),
        ('No clean rows to sample (0 of 12), so every row was re-checked; ledger written in one go.', True),
        ('The index is not guest-controlled (ledger written in one go)', True),
    ]
    lanes = GROUP1[:len(reasons)]
    (world / 'runs' / 'XV-001' / 'SPOTCHECK.tsv').write_text(
        'lane\tfunction\treviewer verdict\tyour verdict\treason\n'
        + ''.join(f'{lane}\tdo_thing\tclean\tclean\t{reason}\n' for lane, (reason, _) in zip(lanes, reasons)))
    result = followups(world)
    assert result.returncode == 0, result.stderr
    assert (world / 'ledger' / 'xenwave-onego.tsv').read_text() == ''.join(
        f'XV-001\t{lane}\n' for lane, (_, one_go) in zip(lanes, reasons) if one_go)


def test_spotcheck_row_of_no_known_finder_lane_is_left_out_with_a_warning(world):
    (world / 'runs' / 'XV-001' / 'SPOTCHECK.tsv').write_text(
        'lane\tfunction\treviewer verdict\tyour verdict\treason\n'
        '# note\tcol2\tcol3\tcol4\ta comment about ledgers written in one go\n'
        'NOT-A-LANE\tdo_thing\tclean\tclean\tledger written in one go\n'
        'XF44-0099\tdo_thing\tclean\tclean\tledger written in one go\n'
        'XF44-0005\tdo_thing\tclean\tclean\tledger written in one go\n')
    result = followups(world)
    assert result.returncode == 0, result.stderr
    assert (world / 'ledger' / 'xenwave-onego.tsv').read_text() == 'XV-001\tXF44-0005\n'
    assert [line.split(':')[0] for line in result.stderr.splitlines()] == ['FOLLOWUP-WARNING XV-001'] * 3


def test_finders_closes_the_chunks_file(world):
    ledger = world / 'ledger'
    result = subprocess.run([sys.executable, ledger / 'xenwave_prompts.py', 'finders', ledger / 'xenwave-chunks.tsv',
                             '--ids', 'X44-0001'], capture_output=True, text=True,
                            env={**os.environ, 'PYTHONWARNINGS': 'error::ResourceWarning'})
    assert (result.returncode, result.stderr) == (0, '')
    assert result.stdout == f'XF44-0001 {GEMINI} {ledger / "briefs" / "XF44-0001.prompt.md"}\n'

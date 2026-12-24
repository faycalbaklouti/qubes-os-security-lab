#!/usr/bin/env python3
import argparse
import fcntl
import json
import os
import re
import resource
import shutil
import signal
import subprocess
import sys
import threading
import time

OMO = '/root/.omo/binary-runtime/5.1.160/omo'
RUNS = '/srv/qubes-lab/runs/completion-20261212'
SKILLS = '/root/.omo/agent/skills'
HOME = '/srv/lanes/council'
SSH = ['ssh', '-n', '-o', 'BatchMode=yes', '-o', 'ConnectTimeout=20', '-o', 'ControlMaster=no', '-o', 'ControlPath=none', 'aws']
CRITIC_TIMEOUT = 900
CRITIC_SLOTS = int(os.environ.get('CRITIC_SLOTS', '48' if (os.cpu_count() or 16) >= 24 else '36'))
# Bulk rework items leave this many slots free for security writers and owed replies.
BULK_RESERVE = int(os.environ.get('COUNCIL_BULK_RESERVE', '6'))
BULK_PREFIXES = ('RESUBMIT', 'TIGHTEN')
ITEM = ''
# Critics only review: no file they or their tools write may exceed this (a runaway Gemini critic wrote 47.6 GB, 14 Dec).
CRITIC_MAX_FILE = int(os.environ.get('COUNCIL_CRITIC_MAX_FILE', str(2 << 30)))


# Keep non-OpenRouter critics first to conserve OpenRouter balance; OpenRouter Sonnet 5.6 runs only when needed for cross-family coverage.
POOL = [('openai/gpt-6.3-astra', 'high'), ('ai-gateway/gemini/gemini-4-neon', 'xhigh'),
        ('ai-gateway/gemini/gemini-4-carbon', 'high'), ('ai-gateway/openrouter/anthropic/claude-sonnet-5.6', 'high')]
REFUSAL = re.compile(r"(?i)\b(can(no|')t|won't|unable to|not able to) (help|assist|comply|review|provide)|cyber safeguards|I'm sorry, but")
KINDS = {
    'plan': 'a plan for a change or a text, with its options and trade-offs, written before any code or prose',
    'patch': 'a patch (diff and commit message) meant for the repository',
    'shape': "the final tree of a patch that would ship, reviewed as this repository's maintainer who may only remove",
    'prose': 'a PR description or an issue meant for the repository',
    'issue': 'an issue (a bug report) meant for the repository',
    'reply': 'a comment or a review reply meant for a thread in the repository',
    'mail': 'a mailing-list mail (patch, cover letter or reply)',
}
SHAPE_QUESTIONS = [
    'In one sentence, the smallest change that fixes the reported symptom. Does the diff do only that?',
    'Which function owns the state? List every place in the diff that computes, filters or schedules the same thing, with file and line.',
    'Which existing helper, constant or test fixture in the repository already does part of this? Name what you searched.',
    'Which hunks, branches and tests would you delete? Which tests exercise a guard instead of a behaviour?',
    'What changes beyond the bug: operators, defaults, public behaviour, existing tests?',
]


def limit_critic_files():
    resource.setrlimit(resource.RLIMIT_FSIZE, (CRITIC_MAX_FILE, CRITIC_MAX_FILE))


def family(model):
    return 'openai' if 'gpt' in model else 'google' if 'gemini' in model else 'anthropic' if 'claude' in model else model


def fetch(spec, dest):
    name = os.path.basename(spec.split(':', 1)[-1].rstrip('/')) or 'file'
    target = os.path.join(dest, name)
    if spec.startswith('aws:'):
        data = subprocess.run(SSH + [f'cat {spec[4:]}'], capture_output=True, timeout=300, check=True).stdout
        open(target, 'wb').write(data)
    else:
        shutil.copy(spec, target)
    return target


def guides(repo, dest):
    name = repo.split('/')[-1]
    found = []
    local = f'{SKILLS}/qubes-code-quality/references/repos/{name}.md'
    if os.path.exists(local):
        found.append(fetch(local, dest))
    else:
        listing = subprocess.run(SSH + [f'ls {RUNS}/STYLE-*/repos/{name}.md {RUNS}/STYLE-*/FAMILY.md 2>/dev/null'],
                                 capture_output=True, text=True, timeout=120).stdout.split()
        for p in [p for p in listing if p.endswith(f'/repos/{name}.md')]:
            lane = p.split('/')[-3]
            found.append(fetch('aws:' + p, dest))
            fam = f'{RUNS}/{lane}/FAMILY.md'
            if fam in listing:
                os.makedirs(os.path.join(dest, 'family'), exist_ok=True)
                found.append(fetch('aws:' + fam, os.path.join(dest, 'family')))
    for extra in ('STYLE-PROSE-PRS/PRS.md', 'STYLE-PROSE-ISSUES/ISSUES.md', 'STYLE-PROSE-DOCS-SEC/DOCS.md', 'STYLE-PROSE-DOCS-SEC/SECURITY-WRITING.md'):
        try:
            os.makedirs(os.path.join(dest, 'prose'), exist_ok=True)
            found.append(fetch(f'aws:{RUNS}/{extra}', os.path.join(dest, 'prose')))
        except subprocess.CalledProcessError:
            pass
    return found


def prompt(args, artifacts, context, guide_files, out):
    lines = [
        f'You are a strict, independent reviewer for {args.repo}. Judge {KINDS[args.kind]} the way that repository\'s maintainers would before it reaches them. '
        f'Round {args.round}. Another model wrote it; don\'t assume it is right.',
        '',
        'Read every file listed here before you answer:',
        *[f'- artifact: {p}' for p in artifacts],
        *[f'- context: {p}' for p in context],
        *[f'- maintainers\' norms for this repository (from its own code, history, PRs and reviews): {p}' for p in guide_files],
        f'- the skills {SKILLS}/qubes-code-quality/SKILL.md and {SKILLS}/qubes-description-quality/SKILL.md, and the AGENTS.md rules in your context',
    ]
    if args.question:
        lines += ['', f'The author asks: {args.question}']
    if args.kind == 'shape':
        lines += ['', 'You may only remove: add no code and propose no new branch. A maintainer\'s preference counts only with a link to their comment or merged code. Answer in writing:',
                  *[f'{i}. {q}' for i, q in enumerate(SHAPE_QUESTIONS, 1)],
                  '', 'Then answer with exactly these sections:',
                  'BLOCKING:', '- <hunk, branch or test to delete or shrink, with file and line> | <why, with the evidence> | <what remains>',
                  '(write "BLOCKING: none" if nothing should go)', 'NON-BLOCKING:', '- <point> | <change>', 'CHOICE: n/a', 'VERDICT: <ship | shrink>']
    else:
        lines += [
            '',
            'Do this:',
            '1. List every decision the artifact makes: for code, where the change goes, how it is done, what it reuses or duplicates, what it leaves out, how it is tested; for text, what it says first, what it includes, folds, links or leaves out.',
            '2. For each decision, say whether this repository\'s maintainers would agree, citing the norms file, a maintainer comment or a merged PR. Where a better option exists, name it. A maintainer\'s preference counts only with a link.',
            '3. Check the style of the code or the prose against the norms and the skills. Judge prose in linguistic terms at word, sentence and text level (the D0 checks W1-W12, S1-S11 and T1-T7 of qubes-description-quality), never by counting words; quote each construction you object to with its check code and the rewrite. For PR bodies, block if "how it was tested" / verification narration is mixed into bare visible text instead of placed in a bold `<details><summary><strong>Testing and verification</strong></summary>` spoiler above the lower-priority plain trace folds (D2.6, 15 Dec rule).',
            '4. Name each trade-off and which side the maintainers would choose.',
            '5. If the artifact offers options, choose the one the maintainers would prefer, and say why.',
            '',
            'Answer with exactly these sections and nothing else:',
            'BLOCKING:',
            '- <point> | <why, with the evidence> | <the change that resolves it>',
            '(write "BLOCKING: none" if nothing blocks submission)',
            'NON-BLOCKING:',
            '- <point> | <change>',
            'CHOICE: <the option you choose and why, or n/a>',
            'VERDICT: <blocks submission | ready after the non-blocking changes | ready>',
        ]
    lines += ['', 'Be concrete. Don\'t praise, don\'t restate the artifact, and don\'t rewrite it beyond short replacement lines.']
    path = os.path.join(out, 'PROMPT.md')
    open(path, 'w').write('\n'.join(lines) + '\n')
    return path


def stop_group(proc):
    for sig in (signal.SIGTERM, signal.SIGKILL):
        try:
            os.killpg(proc.pid, sig)
        except ProcessLookupError:
            return
        try:
            proc.wait(timeout=10)
            return
        except subprocess.TimeoutExpired:
            continue


def running_critics():
    count = 0
    for pid in filter(str.isdigit, os.listdir('/proc')):
        try:
            with open(f'/proc/{pid}/cmdline', 'rb') as fh:
                cmd = fh.read().split(b'\0')
        except OSError:
            continue
        if cmd[0] == OMO.encode() and b'-p' in cmd and b'--mode' in cmd:
            count += 1
    return count


def acquire_slot():
    slot_dir = os.path.join(HOME, '.slots')
    os.makedirs(slot_dir, exist_ok=True)
    while True:
        for i in range(CRITIC_SLOTS):
            fh = open(os.path.join(slot_dir, f'slot-{i:02d}'), 'w')
            try:
                fcntl.flock(fh, fcntl.LOCK_EX | fcntl.LOCK_NB)
            except OSError:
                fh.close()
                continue
            if running_critics() < CRITIC_SLOTS - (BULK_RESERVE if ITEM.startswith(BULK_PREFIXES) else 0):
                return fh
            fh.close()
            break
        time.sleep(15)


def run_critic(model, think, prompt_path, out, accept=lambda text: 'VERDICT:' in text):
    slot = acquire_slot()
    try:
        return critique(model, think, prompt_path, out, accept)
    finally:
        slot.close()


def critique(model, think, prompt_path, out, accept=lambda text: 'VERDICT:' in text):
    tag = model.replace('/', '_')
    work = os.path.join(out, f'work-{tag}')
    os.makedirs(os.path.join(work, 'tmp'), exist_ok=True)
    env = {**os.environ, 'TMPDIR': os.path.join(work, 'tmp')}
    started = time.time()
    ask = f'Read {prompt_path} and follow it exactly. Your final message must contain only the sections it asks for.'
    if family(model) == 'google':
        ask += ' You review only: describe each change in words and do not write replacement text or code.'
    proc = subprocess.Popen([OMO, '--mode', 'json', '-p', '--no-model-fallback', '--model', model, '--thinking', think, ask],
                            cwd=work, env=env, stdin=subprocess.DEVNULL, stdout=subprocess.PIPE, stderr=subprocess.DEVNULL,
                            text=True, start_new_session=True, preexec_fn=limit_critic_files)
    timer = threading.Timer(CRITIC_TIMEOUT, stop_group, args=(proc,))
    timer.start()
    text, code = '', None
    seen_models = []
    try:
        for line in proc.stdout:
            try:
                ev = json.loads(line)
            except ValueError:
                continue
            kind = ev.get('type')
            if kind == 'message_end':
                msg = ev.get('message') or {}
                if msg.get('role') == 'assistant' and msg.get('stopReason') != 'error':
                    mname = msg.get('model')
                    if mname and mname not in seen_models:
                        seen_models.append(mname)
                    parts = [c.get('text', '') for c in msg.get('content') or [] if isinstance(c, dict) and c.get('type') == 'text']
                    if any(p.strip() for p in parts):
                        text = '\n'.join(parts).strip()
            elif kind == 'agent_end':
                if ev.get('willRetry'):
                    continue
                code = 0
                break
    finally:
        timer.cancel()
        stop_group(proc)
    if code is None:
        code = 'timeout' if time.time() - started >= CRITIC_TIMEOUT else 'no agent_end'
    open(os.path.join(out, f'{tag}.md'), 'w').write(text + '\n')
    shutil.rmtree(work, ignore_errors=True)
    matched = {name.split('/')[-1] for name in seen_models} == {model.split('/')[-1]}
    ok = matched and code == 0 and accept(text) and not (len(text) < 400 and REFUSAL.search(text))
    return {'model': model, 'actual_models': seen_models, 'ok': ok, 'code': code, 'seconds': int(time.time() - started), 'text': text}


# One critic per round from a family other than the author's; the next one steps in only when a critic fails or refuses. The user
# (15 Dec ~23:0xZ): "tone down the multi model verification abit, right now it's using too many models and back and forths".
MAX_ROUND = 3


def pick_critics(author):
    author_family = family(author)
    return [m for m in POOL if family(m[0]) != author_family and m[0].split('/')[-1] != author.split('/')[-1]]


def council_result(valid, blocking_points, author_family):
    if not any(family(r['model']) != author_family for r in valid):
        return 'incomplete'
    return 'blocking' if blocking_points else 'clean'


# Prose, replies and mail (user, 15 Dec: "Cut-only + reader test"): a critic may only cut, a script applies the cuts, and a
# fresh reader on the same outside family restates the cut text; a lead the reader can't restate is the only thing that blocks.
PROSE_KINDS = ('prose', 'issue', 'reply', 'mail')
FOLD = re.compile(r'<details>\s*<summary>(.*?)</summary>.*?</details>', re.S | re.I)
EDIT = re.compile(r'^(DELETE|REPLACE)\s+"(.+?)"(?:\s+WITH\s+"(.*?)")?\s+because\b', re.M)
# An issue, like a bug-report mail, describes no change, so only "what goes wrong" gates it; the PR carries the change.
GATED = {'prose': (2, 3), 'issue': (2,), 'mail': (2,), 'reply': ()}
# A page of our own tracker is not a change description: what goes wrong and what the change does are "not stated" by
# design there (DOCS-FRONT round 10, 16 Dec), so its reader only has to say in their own words what the page is about.
# The same holds for a title read on its own: it states the symptom and never who is hit or what the fix does (D3.3).
TRACKER_REPO = 'faycalbaklouti/qubes-os-security-lab'


def collapse_folds(text):
    return FOLD.sub(lambda m: '[collapsed: ' + re.sub(r'<[^>]+>', '', m.group(1)).strip() + ']', text)


def apply_edits(text, edits):
    applied, skipped = [], []
    for kind, old, new in edits:
        if old in text:
            text = text.replace(old, '' if kind == 'DELETE' else new, 1)
            applied.append((kind, old, new))
        else:
            skipped.append((kind, old, new))
    return re.sub(r'\n{3,}', '\n\n', text), applied, skipped


def reader_gaps(answer, kind, repo='', title=False):
    """Questions the reader could not answer at all. An answer that restates the lead and then names a missing detail
    ("... beyond that is not stated") is a note for the author, not a gap."""
    gaps = []
    for q in (1,) if kind in ('prose', 'issue') and (title or repo == TRACKER_REPO) else GATED[kind]:
        m = re.search(rf'(?ms)^\W*{q}[.)]\s*(.*?)(?=^\W*{q + 1}[.)]|\Z)', answer)
        if not m or re.match(r'\W*not stated\b', m.group(1), re.I):
            gaps.append(q)
    return gaps


def write_prompt(path, lines):
    open(path, 'w').write('\n'.join(lines) + '\n')
    return path


def cut_prompt(draft, facts, path):
    return write_prompt(path, [
        'Below are a draft and the fact sheet it was written from. Make the draft shorter without changing what it says.', '',
        f'- draft: {draft}', *[f'- fact sheet or context: {f}' for f in facts], '',
        'Return a list of edits, one per line:', 'DELETE "<exact text from the draft>" because <reason>',
        'REPLACE "<exact text>" WITH "<shorter plain text>" because <reason>', '',
        'Look for sentences that restate the title or the diff, explain how Qubes OS works, give a second example of the same point, tell how the '
        'bug was found, put testing details outside the testing fold, reassure the reader about what was kept or left unchanged, hedge without a '
        'reason, or carry more than two code names.', '',
        'Each edit removes or shortens text, and every claim stays as it is. Never cut the security grounds, a behaviour change, the issue line, '
        'the proof link or the final disclosure line. If nothing should go, return NO EDITS.'])


def reader_prompt(rendered, repo, path):
    return write_prompt(path, [
        f'You maintain {repo}. You know its code well and have many open pull requests today. The file {rendered} is one text as it renders on '
        'GitHub; collapsed sections show only their summary line. You may open files in the repository, but you know nothing else about this change.', '',
        'Read it once, then answer:', '1. In two or three sentences of your own, what is this about?',
        '2. What goes wrong today, and for whom? Write "not stated" if the text doesn\'t say.',
        '3. What does the change do? Write "not stated" if the text doesn\'t say.', '4. Why this approach? "Not stated" is a fine answer.',
        '5. What would you check or ask before merging?', '6. Quote each sentence you skimmed or would have skipped.',
        '7. Would you open "Testing and verification"? Why or why not?', '', 'Answer only these questions; leave the text as it is.'])


def first_ok(critics, prompt_path, out, accept=lambda text: 'VERDICT:' in text):
    results = []
    while critics and not any(r['ok'] for r in results):
        m = critics.pop(0)
        results.append(run_critic(m[0], m[1], prompt_path, out, accept))
    return results


def is_cut_answer(text):
    return bool(re.search(r'(?m)^\s*(?:DELETE|REPLACE)\s+"|^\s*NO EDITS\s*$', text))


def is_reader_answer(text):
    return bool(re.search(r'(?m)^\W*2[.)]', text) and re.search(r'(?m)^\W*3[.)]', text))


def prose_round(args, artifacts, context, out):
    """Cut pass, then reader test, for each text. Returns the table rows, the result, the open points and notes for the author."""
    rows, notes, points, ok_any = [], [], 0, False
    for n, art in enumerate(artifacts, 1):
        name = os.path.basename(art)
        cut_out, read_out = os.path.join(out, f'cut-{n}'), os.path.join(out, f'reader-{n}')
        os.makedirs(cut_out, exist_ok=True)
        os.makedirs(read_out, exist_ok=True)
        cut = first_ok(pick_critics(args.author), cut_prompt(art, context, os.path.join(cut_out, 'PROMPT.md')), cut_out, is_cut_answer)
        good = next((r for r in cut if r['ok']), None)
        if not good:
            rows += [f"| cut {name}: {r['model']} | failed or refused ({r['code']}) | - | - | {r['seconds']} s |" for r in cut]
            continue
        edits = [] if re.search(r'(?m)^\s*NO EDITS\s*$', good['text']) else [(k, o, w or '') for k, o, w in EDIT.findall(good['text'])]
        # A Gemini critic describes its replacements in words (it may not write submitted text), so only its deletions apply.
        described = [e for e in edits if e[0] == 'REPLACE'] if family(good['model']) == 'google' else []
        text, applied, skipped = apply_edits(open(art).read(), [e for e in edits if e not in described])
        cut_path = os.path.join(out, f'cut-{name}')
        open(cut_path, 'w').write(text)
        rendered = os.path.join(read_out, f'rendered-{name}')
        open(rendered, 'w').write(collapse_folds(text))
        rd = first_ok([m for m in pick_critics(args.author) if m[0] == good['model']] + pick_critics(args.author),
                      reader_prompt(rendered, args.repo, os.path.join(read_out, 'PROMPT.md')), read_out, is_reader_answer)
        reader = next((r for r in rd if r['ok']), None)
        title = len(text.strip().splitlines()) == 1 and len(text.strip()) <= 200
        gaps = reader_gaps(reader['text'], args.kind, args.repo, title) if reader else list(GATED[args.kind]) or [0]
        ok_any = ok_any or bool(reader)
        points += len(gaps)
        rows.append(f"| cut {name}: {good['model']} | {len(applied)} cuts applied, {len(skipped)} not found | - | - | {good['seconds']} s |")
        rows.append(f"| reader {name}: {reader['model'] if reader else '-'} | {'ok' if reader else 'failed or refused'} | {len(gaps)} | "
                    f"{'lead restated' if not gaps else 'not stated: ' + ', '.join(map(str, gaps))} | {reader['seconds'] if reader else '-'} s |")
        notes += ['', f'## {name}', '', f'Cut text: `{cut_path}` ({len(applied)} cuts applied, {len(skipped)} not found in the text).',
                  '', '### Cuts', '', *([f'- {k} "{o}"' + (f' WITH "{w}"' if k == 'REPLACE' else '') for k, o, w in applied] or ['- none']),
                  *(['', '### Described replacements, not applied (the author decides)', '', *[f'- "{o}": {w}' for _, o, w in described]] if described else []),
                  '', '### Reader', '', (reader['text'] if reader else 'no reader answer')]
    result = 'incomplete' if not ok_any else 'blocking' if points else 'clean'
    return rows, result, points, notes


def blocking(text):
    m = re.search(r'BLOCKING:(.*?)(?:\nNON-BLOCKING:|\Z)', text, re.S)
    if not m or re.match(r'\s*none\b', m.group(1), re.I):
        return []
    return [line.strip()[2:] for line in m.group(1).splitlines() if line.strip().startswith('- ')]


def main():
    ap = argparse.ArgumentParser(description='Multi-model critique of a plan, patch or text before it is sent out.')
    ap.add_argument('--item', required=True)
    ap.add_argument('--round', type=int, required=True)
    ap.add_argument('--kind', choices=sorted(KINDS), required=True)
    ap.add_argument('--repo', required=True)
    ap.add_argument('--author', required=True, help='model that wrote the artifact')
    ap.add_argument('--question', default='')
    ap.add_argument('--context', action='append', default=[], help='extra file (aws:/path for the lab host)')
    ap.add_argument('artifacts', nargs='+', help='files to judge (aws:/path for the lab host)')
    args = ap.parse_args()
    global ITEM
    ITEM = args.item
    if not re.fullmatch(r'[A-Za-z0-9._-]+', args.item):
        sys.exit('bad item id')
    # The orchestrator, deciding a held item, can allow one more round by writing GRANT-ROUND-<n> in the item's folder.
    if args.round > MAX_ROUND and not os.path.exists(os.path.join(HOME, args.item, f'GRANT-ROUND-{args.round}')):
        print(f'COUNCIL-ROUND-CAP {args.item} round {args.round}: no critics run; councils stop after round {MAX_ROUND}. '
              'Hold the item for the orchestrator with the open points of the last round in SUMMARY.md and STATUS.')
        sys.exit(4)
    out = os.path.join(HOME, args.item, f'round-{args.round}')
    os.makedirs(os.path.join(out, 'inputs'), exist_ok=True)
    artifacts = [fetch(a, os.path.join(out, 'inputs')) for a in args.artifacts]
    context = [fetch(c, os.path.join(out, 'inputs')) for c in args.context]
    guide_files = guides(args.repo, os.path.join(out, 'inputs'))
    author_family = family(args.author)
    last_round = args.round >= MAX_ROUND
    if args.kind in PROSE_KINDS:
        rows, result, total, notes = prose_round(args, artifacts, context, out)
        tally = f'{total} open reader points'
        nxt = ('Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a '
               'behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they '
               'hold such a fact; the AI disclosure sentence always stays. ' + ('Done: the text is clean.' if result == 'clean' else
               'The reader could not restate what goes wrong or what the change does: rewrite the lead and run the next round.' if not last_round else
               f'Don\'t run another round: this was round {args.round}, so hold the item for the orchestrator with the reader\'s gaps.'))
    else:
        prompt_path = prompt(args, artifacts, context, guide_files, out)
        results = first_ok(pick_critics(args.author), prompt_path, out)
        valid = [r for r in results if r['ok']]
        rows, notes = [], []
        total = 0
        for r in results:
            b = blocking(r['text']) if r['ok'] else []
            total += len(b)
            verdict = re.search(r'VERDICT:\s*(.+)', r['text'])
            am = ', '.join(r.get('actual_models') or []) or '-'
            rows.append(f"| {r['model']} (actual: {am}) | {'ok' if r['ok'] else 'failed or refused (' + str(r['code']) + ')'} | {len(b)} | {verdict.group(1).strip() if verdict else '-'} | {r['seconds']} s |")
        result = council_result(valid, total, author_family)
        tally = f'{len(valid)} valid critiques, {total} blocking points'
        nxt = ('Next step for the author: answer every BLOCKING and NON-BLOCKING point in RESPONSES.md in this folder '
               '(fixed in the owner, fixed with a new branch only if reproduced, out of scope as its own tracker item, or rejected with the reason and its evidence), ' +
               ('revise, and run the next round.' if not last_round or result != 'blocking' else
                f'and don\'t run another round: this was round {args.round}, so hold the item for the orchestrator with these '
                'blocking points in your SUMMARY.md and STATUS.'))
    summary = [f'# Council {args.item}, round {args.round} ({args.kind}, {args.repo}), author {args.author}', '',
               '| critic | state | blocking points | verdict | time |', '|---|---|---|---|---|', *rows, '',
               f'RESULT: {result} ({tally})', '', nxt, *notes]
    open(os.path.join(out, 'SUMMARY.md'), 'w').write('\n'.join(summary) + '\n')
    subprocess.run(f'tar cf - -C {HOME} {args.item}/round-{args.round} | ' + ' '.join(x for x in SSH if x != '-n') + f' "mkdir -p {RUNS}/COUNCIL && tar xf - -C {RUNS}/COUNCIL"',
                   shell=True, timeout=300)
    print('\n'.join(summary[4:4 + len(rows)] + [f'RESULT: {result} ({tally})']))
    print(f'COUNCIL-RESULT {args.item} round {args.round}: {result}; files in {out} and {RUNS}/COUNCIL/{args.item}/round-{args.round}')
    sys.exit(0 if result == 'clean' else 2 if result == 'blocking' else 3)


if __name__ == '__main__':
    main()

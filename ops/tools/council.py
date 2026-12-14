#!/usr/bin/env python3
import argparse
import concurrent.futures
import glob
import os
import re
import shutil
import subprocess
import sys
import time

OMO = '/root/.omo/binary-runtime/5.1.107/omo'
RUNS = '/srv/qubes-lab/runs/completion-20261212'
SKILLS = '/root/.omo/agent/skills'
HOME = '/srv/lanes/council'
SSH = ['ssh', '-n', '-o', 'BatchMode=yes', '-o', 'ConnectTimeout=20', '-o', 'ControlMaster=no', '-o', 'ControlPath=none', 'aws']
POOL = [('openai/gpt-6.3-astra', 'max'), ('ai-gateway/gemini/gemini-4-neon', 'xhigh'), ('anthropic/claude-opus-5-5', 'max'),
        ('anthropic/claude-fable-5-2', 'max'), ('ai-gateway/gemini/gemini-4-carbon', 'high')]
REFUSAL = re.compile(r"(?i)\b(can(no|')t|won't|unable to|not able to) (help|assist|comply|review|provide)|cyber safeguards|I'm sorry, but")
KINDS = {
    'plan': 'a plan for a change or a text, with its options and trade-offs, written before any code or prose',
    'patch': 'a patch (diff and commit message) meant for the repository',
    'prose': 'a PR description or an issue meant for the repository',
    'reply': 'a comment or a review reply meant for a thread in the repository',
    'mail': 'a mailing-list mail (patch, cover letter or reply)',
}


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
        own = [p for p in listing if p.endswith(f'/repos/{name}.md')]
        for p in own:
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
    lines += [
        '',
        'Do this:',
        '1. List every decision the artifact makes: for code, where the change goes, how it is done, what it reuses or duplicates, what it leaves out, how it is tested; for text, what it says first, what it includes, folds, links or leaves out.',
        '2. For each decision, say whether this repository\'s maintainers would agree, citing the norms file, a maintainer comment or a merged PR. Where a better option exists, name it.',
        '3. Check the style of the code or the prose against the norms and the skills. Judge prose in linguistic terms at word, sentence and text level (the D0 checks W1-W10, S1-S11 and T1-T7 of qubes-description-quality), never by counting words; quote each construction you object to with its check code and the rewrite.',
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
        '',
        'Be concrete. Don\'t praise, don\'t restate the artifact, and don\'t rewrite it beyond short replacement lines.',
    ]
    path = os.path.join(out, 'PROMPT.md')
    open(path, 'w').write('\n'.join(lines) + '\n')
    return path


def run_critic(model, think, prompt_path, out):
    tag = model.replace('/', '_')
    work = os.path.join(out, f'work-{tag}')
    os.makedirs(os.path.join(work, 'tmp'), exist_ok=True)
    env = {**os.environ, 'TMPDIR': os.path.join(work, 'tmp')}
    started = time.time()
    try:
        r = subprocess.run([OMO, '-p', '--model', model, '--thinking', think,
                            f'Read {prompt_path} and follow it exactly. Your final message must contain only the sections it asks for.'],
                           cwd=work, env=env, stdin=subprocess.DEVNULL, capture_output=True, text=True, timeout=2400)
        text, code = r.stdout.strip(), r.returncode
    except subprocess.TimeoutExpired:
        text, code = '', 'timeout'
    open(os.path.join(out, f'{tag}.md'), 'w').write(text + '\n')
    shutil.rmtree(work, ignore_errors=True)
    ok = bool(text) and 'VERDICT:' in text and not (len(text) < 400 and REFUSAL.search(text))
    return {'model': model, 'ok': ok, 'code': code, 'seconds': int(time.time() - started), 'text': text}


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
    if not re.fullmatch(r'[A-Za-z0-9._-]+', args.item):
        sys.exit('bad item id')
    out = os.path.join(HOME, args.item, f'round-{args.round}')
    os.makedirs(os.path.join(out, 'inputs'), exist_ok=True)
    artifacts = [fetch(a, os.path.join(out, 'inputs')) for a in args.artifacts]
    context = [fetch(c, os.path.join(out, 'inputs')) for c in args.context]
    guide_files = guides(args.repo, os.path.join(out, 'inputs'))
    prompt_path = prompt(args, artifacts, context, guide_files, out)
    author_family = family(args.author)
    queue = [m for m in POOL if m[0] != args.author]
    first = [m for m in queue if family(m[0]) != author_family][:2]
    first += [m for m in queue if family(m[0]) == 'anthropic' and m not in first][:1]
    spare = [m for m in queue if m not in first]
    results = []
    with concurrent.futures.ThreadPoolExecutor(max_workers=3) as ex:
        results = list(ex.map(lambda m: run_critic(m[0], m[1], prompt_path, out), first))
    while sum(r['ok'] for r in results) < 3 and spare:
        nxt = spare.pop(0)
        results.append(run_critic(nxt[0], nxt[1], prompt_path, out))
    valid = [r for r in results if r['ok']]
    families = {family(r['model']) for r in valid if family(r['model']) != author_family}
    rows = []
    total = 0
    for r in results:
        b = blocking(r['text']) if r['ok'] else []
        total += len(b)
        verdict = re.search(r'VERDICT:\s*(.+)', r['text'])
        rows.append(f"| {r['model']} | {'ok' if r['ok'] else 'failed or refused (' + str(r['code']) + ')'} | {len(b)} | {verdict.group(1).strip() if verdict else '-'} | {r['seconds']} s |")
    result = 'incomplete' if len(valid) < 2 or len(families) < 1 else 'blocking' if total else 'clean'
    summary = [f'# Council {args.item}, round {args.round} ({args.kind}, {args.repo}), author {args.author}', '',
               '| critic | state | blocking points | verdict | time |', '|---|---|---|---|---|', *rows, '',
               f'RESULT: {result} ({len(valid)} valid critiques, {total} blocking points)', '',
               'Next step for the author: answer every BLOCKING and NON-BLOCKING point in RESPONSES.md in this folder '
               '(accepted, with the change, or rejected, with the reason and its evidence), revise, and run the next round.']
    open(os.path.join(out, 'SUMMARY.md'), 'w').write('\n'.join(summary) + '\n')
    subprocess.run(f'tar cf - -C {HOME} {args.item}/round-{args.round} | ' + ' '.join(x for x in SSH if x != '-n') + f' "mkdir -p {RUNS}/COUNCIL && tar xf - -C {RUNS}/COUNCIL"',
                   shell=True, timeout=300)
    print('\n'.join(summary[4:4 + len(rows)] + [summary[-3]]))
    print(f'COUNCIL-RESULT {args.item} round {args.round}: {result}; files in {out} and {RUNS}/COUNCIL/{args.item}/round-{args.round}')
    sys.exit(0 if result == 'clean' else 2 if result == 'blocking' else 3)


if __name__ == '__main__':
    main()

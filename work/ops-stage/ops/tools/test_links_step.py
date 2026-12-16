import json
import subprocess
import sys

import links_step as ls


def queue(tmp_path):
    q = tmp_path / 'JUDGE-QUEUE'
    for d in ('items', 'done', 'held'):
        (q / d).mkdir(parents=True)
    return q


def add(q, tmp_path, item_id, text, **extra):
    body = tmp_path / f'{item_id}.md'
    body.write_text(text)
    (q / 'items' / f'{item_id}.json').write_text(json.dumps({'id': item_id, 'body_file': str(body), **extra}))
    return body


def run(q):
    return subprocess.run([sys.executable, '-', str(q)], input=ls.FILL, capture_output=True, text=True, check=True).stdout


def test_links_are_filled_once_every_named_item_is_posted(tmp_path):
    q = queue(tmp_path)
    (q / 'done' / 'XEN-PR.md').write_text('# XEN-PR: posted\n\n- result: https://github.com/QubesOS/qubes-vmm-xen/pull/9\n')
    body = add(q, tmp_path, 'STUBDOM-PR', 'Needs XEN_PR_URL first.\n', fill_links={'XEN_PR_URL': 'XEN-PR'}, body_sha256='old')
    waiting = add(q, tmp_path, 'REPLY', 'See XEN_PR_URL and STUBDOM_PR_URL.\n',
                  fill_links={'XEN_PR_URL': 'XEN-PR', 'STUBDOM_PR_URL': 'STUBDOM-PR'})
    out = run(q)
    assert out.split() == ['LINKS-FILLED', 'STUBDOM-PR', 'https://github.com/QubesOS/qubes-vmm-xen/pull/9']
    assert body.read_text() == 'Needs https://github.com/QubesOS/qubes-vmm-xen/pull/9 first.\n'
    item = json.loads((q / 'items' / 'STUBDOM-PR.json').read_text())
    assert item['fill_links'] == {} and item['links_filled'] == {'XEN_PR_URL': 'https://github.com/QubesOS/qubes-vmm-xen/pull/9'}
    assert item['body_sha256'] != 'old'
    assert waiting.read_text() == 'See XEN_PR_URL and STUBDOM_PR_URL.\n'
    assert json.loads((q / 'items' / 'REPLY.json').read_text())['fill_links']
    assert run(q) == ''


def test_a_held_item_is_left_alone(tmp_path):
    q = queue(tmp_path)
    (q / 'done' / 'A.md').write_text('- result: https://github.com/o/r/pull/1\n')
    body = add(q, tmp_path, 'B', 'A_URL\n', fill_links={'A_URL': 'A'})
    (q / 'held' / 'B.md').write_text('held\n')
    assert run(q) == ''
    assert body.read_text() == 'A_URL\n'

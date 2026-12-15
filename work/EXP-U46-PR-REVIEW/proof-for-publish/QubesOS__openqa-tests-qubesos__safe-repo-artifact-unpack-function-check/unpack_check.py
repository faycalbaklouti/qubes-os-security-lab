#!/usr/bin/python3
"""Run the stock unzip+rename code and the patched unpack_repo_artifact()
on the same archives; compare what is published and what changes outside."""

import ast
import hashlib
import io
import json
import os
import shutil
import stat
import subprocess
import sys
import tempfile
import zipfile
import zlib
from pathlib import PurePosixPath

PATCHED_SRC = sys.argv[1]
REAL_ZIPS = sys.argv[2:]
WORK = tempfile.mkdtemp(prefix='unpack-check-')


def load_patched_functions():
    src = open(PATCHED_SRC).read()
    tree = ast.parse(src)
    wanted = {'_resolve_repo_symlink', 'resolve_repo_symlink', 'unpack_repo_artifact'}
    chunks = [ast.get_source_segment(src, n) for n in tree.body
              if isinstance(n, ast.FunctionDef) and n.name in wanted]
    assert len(chunks) == 2, chunks
    ns = {'os': os, 'shutil': shutil, 'stat': stat, 'tempfile': tempfile,
          'zipfile': zipfile, 'zlib': zlib, 'PurePosixPath': PurePosixPath,
          'requests': FakeRequests(), 'TARGET_REPO_DIR': None}
    exec('\n\n'.join(chunks), ns)
    return ns


class FakeResp:
    def __init__(self, data):
        self.data = data

    def __enter__(self):
        return self

    def __exit__(self, *a):
        return False

    def raise_for_status(self):
        pass

    def iter_content(self, chunk_size):
        for i in range(0, len(self.data), chunk_size):
            yield self.data[i:i + chunk_size]


class FakeRequests:
    current = b''

    def get(self, url, stream=False):
        return FakeResp(FakeRequests.current)


def stock_unpack(zip_path, target, buildid):
    # verbatim logic of run_test_pr() on main 75ca7bdb
    repo_dir = target + '/' + buildid
    os.mkdir(repo_dir)
    subprocess.check_output(['unzip', '-q', zip_path, '-d', repo_dir],
                            stdin=subprocess.DEVNULL,
                            stderr=subprocess.STDOUT, timeout=120)
    for subdir in os.listdir(repo_dir + '/repo'):
        os.rename(repo_dir + '/repo/' + subdir, repo_dir + '/' + subdir)


def zinfo(name, mode):
    zi = zipfile.ZipInfo(name)
    zi.create_system = 3
    zi.external_attr = mode << 16
    return zi


def add_reg(z, name, data='x\n', mode=0o644):
    z.writestr(zinfo(name, stat.S_IFREG | mode), data)


def add_dir(z, name):
    z.writestr(zinfo(name, stat.S_IFDIR | 0o755), '')


def add_link(z, name, target):
    z.writestr(zinfo(name, stat.S_IFLNK | 0o777), target)


def add_without_unix_mode(z, name, data='nomode\n'):
    z.writestr(zipfile.ZipInfo(name), data)


def build(fn, compression=zipfile.ZIP_DEFLATED):
    buf = io.BytesIO()
    with zipfile.ZipFile(buf, 'w', compression) as z:
        fn(z)
    return buf.getvalue()


OUTSIDE = os.path.join(WORK, 'outside')


def reset_outside():
    shutil.rmtree(OUTSIDE, ignore_errors=True)
    os.makedirs(OUTSIDE + '/db')
    with open(OUTSIDE + '/db/api-command-x', 'w') as f:
        f.write('{"queued": 1}\n')
    with open(OUTSIDE + '/secret.txt', 'w') as f:
        f.write('SECRET\n')


def snapshot(root):
    out = {}
    if not os.path.lexists(root):
        return out
    for dirpath, dirnames, filenames in os.walk(root):
        for n in dirnames + filenames:
            p = os.path.join(dirpath, n)
            rel = os.path.relpath(p, root)
            st = os.lstat(p)
            if stat.S_ISLNK(st.st_mode):
                out[rel] = ('link', os.readlink(p))
            elif stat.S_ISDIR(st.st_mode):
                out[rel] = ('dir', oct(st.st_mode & 0o777))
            else:
                h = hashlib.sha256(open(p, 'rb').read()).hexdigest()[:12]
                out[rel] = ('file', oct(st.st_mode & 0o777), h)
    return out


def links_stay_inside(pub):
    bad = []
    real_pub = os.path.realpath(pub)
    for rel, info in snapshot(pub).items():
        if info[0] != 'link':
            continue
        p = os.path.join(pub, rel)
        r = os.path.realpath(p)
        if (os.path.commonpath([real_pub, r]) != real_pub
                or not os.path.isfile(p)):
            bad.append((rel, info[1], r))
    return bad


def run(label, data, pre_existing=False, umask=0o022):
    res = {'case': label}
    for impl in ('stock', 'patched'):
        reset_outside()
        outside_before = snapshot(OUTSIDE)
        target = os.path.join(WORK, impl + '-' + label.replace('/', '_'))
        shutil.rmtree(target, ignore_errors=True)
        os.makedirs(target)
        buildid = '202612141200-devel'
        if pre_existing:
            os.makedirs(os.path.join(target, buildid))
            open(os.path.join(target, buildid, 'old.txt'), 'w').close()
        old_umask = os.umask(umask)
        try:
            if impl == 'stock':
                with tempfile.NamedTemporaryFile() as f:
                    f.write(data)
                    f.flush()
                    stock_unpack(f.name, target, buildid)
                outcome = 'published'
            else:
                ns['TARGET_REPO_DIR'] = target
                FakeRequests.current = data
                ok = ns['unpack_repo_artifact']('http://gitlab.invalid/job/1',
                                                buildid)
                outcome = 'published' if ok else 'refused (400)'
        except subprocess.CalledProcessError as e:
            outcome = 'exception: unzip rc=%d' % e.returncode
        except Exception as e:
            outcome = 'exception: %s: %s' % (type(e).__name__,
                                             str(e)[:60])
        finally:
            os.umask(old_umask)
        pub = os.path.join(target, buildid)
        leftovers = sorted(n for n in os.listdir(target) if n != buildid)
        outside_after = snapshot(OUTSIDE)
        r = {
            'outcome': outcome,
            'published': sorted(snapshot(pub).keys())[:12],
            'n_published': len(snapshot(pub)),
            'leftovers': leftovers,
            'outside_changed': outside_before != outside_after,
            'links_escaping': links_stay_inside(pub) if os.path.isdir(pub) else [],
        }
        res[impl] = r
        res[impl + '_tree'] = snapshot(pub)
    s, p = res['stock_tree'], res['patched_tree']
    s_cmp = {k: v for k, v in s.items() if k != 'repo'}
    diffs = sorted(k for k in set(s_cmp) | set(p)
                   if s_cmp.get(k) != p.get(k))
    res['tree_diff_vs_stock'] = [(k, s_cmp.get(k), p.get(k)) for k in diffs[:10]]
    res['n_tree_diff'] = len(diffs)
    del res['stock_tree'], res['patched_tree']
    print(json.dumps(res))
    return res


ns = load_patched_functions()

for zpath in REAL_ZIPS:
    run('real:' + os.path.basename(zpath), open(zpath, 'rb').read())


def synth_benign(z):
    add_dir(z, 'repo/')
    add_reg(z, 'repo/key.pub', 'KEY\n')
    add_dir(z, 'repo/host/')
    add_reg(z, 'repo/host/repodata/repomd.xml', '<x/>\n')
    add_reg(z, 'repo/host/rpm/a.rpm', 'rpm\n', 0o755)
    add_without_unix_mode(z, 'repo/vm/README')
    add_reg(z, 'repo/vm/archlinux/pkgs/qubes-test.db.tar.gz', 'db\n')
    add_link(z, 'repo/vm/archlinux/pkgs/qubes-test.db', 'qubes-test.db.tar.gz')
    add_link(z, 'repo/vm/dot', './README')
    add_link(z, 'repo/vm/up', '../key.pub')
    add_reg(z, 'repo/inner.zip', build(lambda y: add_link(y, 'repo/l', '/etc/passwd')))


run('synthetic benign (Arch links, ./, ../ inside, no-mode entry, nested zip)',
    build(synth_benign))
run('synthetic benign with umask 077', build(synth_benign), umask=0o077)

cases = {
    'top-level repo -> outside dir (absolute)':
        lambda z: add_link(z, 'repo', OUTSIDE + '/db'),
    'top-level repo -> outside dir (relative)':
        lambda z: add_link(z, 'repo', '../../outside/db'),
    'file link -> outside secret (absolute)':
        lambda z: (add_reg(z, 'repo/key.pub'), add_link(z, 'repo/leak', OUTSIDE + '/secret.txt')),
    'file link -> outside secret (relative)':
        lambda z: (add_reg(z, 'repo/key.pub'), add_link(z, 'repo/leak', '../../../outside/secret.txt')),
    'link inside before flattening, outside after (repo/a/l -> ../../repo/key.pub)':
        lambda z: (add_reg(z, 'repo/key.pub'), add_link(z, 'repo/a/l', '../../repo/key.pub')),
    'link to in-tree directory':
        lambda z: (add_reg(z, 'repo/host/f'), add_link(z, 'repo/sub', 'host')),
    'chain, target listed first':
        lambda z: (add_reg(z, 'repo/key.pub'), add_link(z, 'repo/b', 'key.pub'), add_link(z, 'repo/a', 'b')),
    'chain, link listed first':
        lambda z: (add_reg(z, 'repo/key.pub'), add_link(z, 'repo/a', 'b'), add_link(z, 'repo/b', 'key.pub')),
    'link target with trailing slash':
        lambda z: (add_reg(z, 'repo/key.pub'), add_link(z, 'repo/x', 'key.pub/')),
    'link through a file as directory (key.pub/../key.pub)':
        lambda z: (add_reg(z, 'repo/key.pub'), add_link(z, 'repo/x', 'key.pub/../key.pub')),
    'link names with ./ and //':
        lambda z: (add_reg(z, 'repo/key.pub'), add_link(z, 'repo/./y', 'key.pub'), add_link(z, 'repo//z', 'key.pub')),
    'link name with trailing slash':
        lambda z: (add_reg(z, 'repo/key.pub'), add_link(z, 'repo/w/', 'key.pub')),
    'link targets "..", ".", "" and //etc/passwd':
        lambda z: (add_reg(z, 'repo/key.pub'), add_link(z, 'repo/p', '..'), add_link(z, 'repo/q', '.'),
                   add_link(z, 'repo/r', ''), add_link(z, 'repo/s', '//etc/passwd')),
    'regular entry ../x':
        lambda z: (add_reg(z, 'repo/key.pub'), add_reg(z, '../x')),
    'regular entry /abs/x':
        lambda z: (add_reg(z, 'repo/key.pub'), add_reg(z, '/abs/x')),
    'regular entry repo/../repo/x':
        lambda z: (add_reg(z, 'repo/key.pub'), add_reg(z, 'repo/../repo/x')),
    'regular entry C:/x and backslash name':
        lambda z: (add_reg(z, 'repo/key.pub'), add_reg(z, 'C:/x'), add_reg(z, 'repo\\..\\y')),
    'file then link with the same name':
        lambda z: (add_reg(z, 'repo/key.pub'), add_reg(z, 'repo/k'), add_link(z, 'repo/k', 'key.pub')),
    'link then regular file below it':
        lambda z: (add_reg(z, 'repo/key.pub'), add_link(z, 'repo/l', 'key.pub'), add_reg(z, 'repo/l/f')),
    'earlier bypass: top-level leak -> secret + leak/x':
        lambda z: (add_link(z, 'leak', OUTSIDE + '/secret.txt'), add_reg(z, 'leak/x'), add_reg(z, 'repo/key.pub')),
    'fifo entry':
        lambda z: (add_reg(z, 'repo/key.pub'), z.writestr(zinfo('repo/fifo', stat.S_IFIFO | 0o644), '')),
    'repo is a regular file':
        lambda z: add_reg(z, 'repo', 'not a dir\n'),
    'only an empty repo/ directory':
        lambda z: add_dir(z, 'repo/'),
    'missing repo/ (other top-level dir)':
        lambda z: add_reg(z, 'other/file'),
    'file and directory with the same name':
        lambda z: (add_reg(z, 'repo/k'), add_reg(z, 'repo/k/f')),
}
for label, fn in cases.items():
    run(label, build(fn))


def corrupt_crc():
    data = bytearray(build(lambda z: (add_reg(z, 'repo/key.pub', 'A' * 200),
                                      add_reg(z, 'repo/b.txt', 'B' * 200)),
                           compression=zipfile.ZIP_STORED))
    data[data.index(b'AAAA')] ^= 0xFF
    return bytes(data)


def encrypted_flag():
    data = bytearray(build(lambda z: (add_reg(z, 'repo/key.pub'),
                                      add_reg(z, 'repo/enc'))))
    for sig, flag_offset in ((b'PK\x03\x04', 6), (b'PK\x01\x02', 8)):
        pos = data.index(sig, data.index(sig) + 1)
        data[pos + flag_offset] |= 0x1
    return bytes(data)


run('corrupted member data', corrupt_crc())
run('member flagged as encrypted', encrypted_flag())
run('build directory already exists (same minute)',
    build(lambda z: add_reg(z, 'repo/key.pub')), pre_existing=True)

shutil.rmtree(WORK)

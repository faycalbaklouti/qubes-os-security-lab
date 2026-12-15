#!/usr/bin/python3
"""Compare how main and a patched api/gitlab_api.py unpack a repo artifact.

usage: unpack_check.py PATCHED_GITLAB_API_PY [REAL_ARTIFACT.zip ...]

For every archive the unzip + rename code of main (75ca7bdb, copied below)
and unpack_repo_artifact() taken unchanged from the patched file run in
fresh directories. Only the HTTP download is replaced. One JSON line per
archive goes to stdout, a summary and the failed expectations to stderr.
Run it as an unprivileged user: stored directory modes mean nothing to root.
"""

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

PATCHED_SRC = sys.argv[1]
REAL_ZIPS = sys.argv[2:]
WORK = tempfile.mkdtemp(prefix='unpack-check-')
OUTSIDE = os.path.join(WORK, 'outside')
BUILDID = '202612141200-devel'
OTHER_BUILD = '202612131200-devel'
cases = []
failures = []


class FakeResponse:
    def __init__(self, data):
        self.data = data

    def __enter__(self):
        return self

    def __exit__(self, *args):
        return False

    def raise_for_status(self):
        pass

    def iter_content(self, chunk_size):
        for i in range(0, len(self.data), chunk_size):
            yield self.data[i:i + chunk_size]


class FakeRequests:
    current = b''

    @staticmethod
    def get(url, stream=False):
        return FakeResponse(FakeRequests.current)


def load_patched():
    src = open(PATCHED_SRC).read()
    funcs = [ast.get_source_segment(src, node) for node in ast.parse(src).body
             if isinstance(node, ast.FunctionDef)
             and node.name == 'unpack_repo_artifact']
    assert len(funcs) == 1, 'unpack_repo_artifact() not found in ' + PATCHED_SRC
    namespace = {'os': os, 'stat': stat, 'tempfile': tempfile,
                 'zipfile': zipfile, 'shutil': shutil,
                 'subprocess': subprocess, 'requests': FakeRequests,
                 'TARGET_REPO_DIR': None}
    exec(funcs[0], namespace)
    return namespace


def main_unpack(zip_path, target, buildid):
    # api/gitlab_api.py lines 343-349 on main 75ca7bdb, in run_test() and
    # again in run_test_pr(); stdin is /dev/null as under systemd
    repo_dir = target + '/' + buildid
    os.mkdir(repo_dir)
    subprocess.check_output(['unzip', '-q', zip_path, '-d', repo_dir],
                            stdin=subprocess.DEVNULL,
                            stderr=subprocess.STDOUT, timeout=300)
    for subdir in os.listdir(repo_dir + '/repo'):
        os.rename(repo_dir + '/repo/' + subdir, repo_dir + '/' + subdir)


def entry(name, mode):
    info = zipfile.ZipInfo(name)
    info.create_system = 3
    info.external_attr = mode << 16
    return info


def reg(z, name, data='x\n', mode=0o644):
    z.writestr(entry(name, stat.S_IFREG | mode), data)


def directory(z, name, mode=0o755):
    z.writestr(entry(name, stat.S_IFDIR | mode), '')


def link(z, name, target):
    z.writestr(entry(name, stat.S_IFLNK | 0o777), target)


def build(fill, compression=zipfile.ZIP_DEFLATED):
    buf = io.BytesIO()
    with zipfile.ZipFile(buf, 'w', compression) as z:
        fill(z)
    return buf.getvalue()


def make_writable(root):
    for dirpath, dirnames, filenames in os.walk(root):
        os.chmod(dirpath, 0o700)
        for name in dirnames:
            path = os.path.join(dirpath, name)
            if not os.path.islink(path):
                os.chmod(path, 0o700)


def remove(root):
    if os.path.lexists(root):
        make_writable(root)
        shutil.rmtree(root)


def reset_outside():
    remove(OUTSIDE)
    os.makedirs(OUTSIDE + '/db')
    with open(OUTSIDE + '/db/api-command-x', 'w') as f:
        f.write('{"queued": 1}\n')
    with open(OUTSIDE + '/secret.txt', 'w') as f:
        f.write('SECRET\n')


def snapshot(root):
    """{relative path: (kind, ...)}; a directory that cannot be read is
    opened up after its mode was noted, so that the whole tree is seen"""
    out = {}
    if not os.path.lexists(root):
        return out
    out['.'] = ('dir', oct(os.lstat(root).st_mode & 0o7777))
    todo = [root]
    while todo:
        top = todo.pop()
        if not os.access(top, os.R_OK | os.X_OK):
            os.chmod(top, 0o700)
        for name in sorted(os.listdir(top)):
            path = os.path.join(top, name)
            rel = os.path.relpath(path, root)
            st = os.lstat(path)
            if stat.S_ISLNK(st.st_mode):
                out[rel] = ('link', os.readlink(path))
            elif stat.S_ISDIR(st.st_mode):
                out[rel] = ('dir', oct(st.st_mode & 0o7777))
                todo.append(path)
            else:
                with open(path, 'rb') as f:
                    digest = hashlib.sha256(f.read()).hexdigest()[:12]
                out[rel] = ('file', oct(st.st_mode & 0o7777), digest)
    return out


def links_leaving(pub, tree):
    """links in the published build that do not end at a regular file in
    their own directory"""
    bad = []
    for rel, info in tree.items():
        if info[0] != 'link':
            continue
        path = os.path.join(pub, rel)
        real = os.path.realpath(path)
        if ('/' in info[1] or not os.path.isfile(real)
                or os.path.dirname(real)
                != os.path.realpath(os.path.dirname(path))):
            bad.append([rel, info[1]])
    return bad


def run(label, data, expect, same_tree=False, setup=None, umask=0o022):
    """expect is what the patched code must do: 'publish' or 'refuse'"""
    res = {'case': label, 'expect_patched': expect}
    cases.append(label)
    trees = {}
    for impl in ('main', 'patched'):
        reset_outside()
        outside_before = snapshot(OUTSIDE)
        target = os.path.join(WORK, 'target-' + impl)
        remove(target)
        os.makedirs(target)
        if setup:
            setup(target)
        before = set(os.listdir(target))
        old_umask = os.umask(umask)
        try:
            if impl == 'main':
                with tempfile.NamedTemporaryFile() as f:
                    f.write(data)
                    f.flush()
                    main_unpack(f.name, target, BUILDID)
            else:
                patched['TARGET_REPO_DIR'] = target
                FakeRequests.current = data
                patched['unpack_repo_artifact']('http://gitlab.invalid/job/1',
                                                BUILDID)
            outcome = 'published'
        except subprocess.CalledProcessError as e:
            outcome = 'error: unzip exit status %d' % e.returncode
        except Exception as e:
            outcome = 'error: %s: %s' % (
                type(e).__name__, str(e).replace(WORK, '')[:90])
        finally:
            os.umask(old_umask)
        pub = os.path.join(target, BUILDID)
        pub_is_link = os.path.islink(pub)
        tree = snapshot(pub) if os.path.isdir(pub) and not pub_is_link else {}
        trees[impl] = tree
        res[impl] = {
            'outcome': outcome,
            'build_dir': ('link -> ' + os.readlink(pub) if pub_is_link
                          else 'dir' if os.path.isdir(pub)
                          else 'file' if os.path.lexists(pub) else 'absent'),
            'entries': max(len(tree) - 1, 0),
            'first_entries': sorted(tree)[:8],
            'left_behind': sorted(set(os.listdir(target)) - before - {BUILDID}),
            'outside_changed': outside_before != snapshot(OUTSIDE),
            'links_leaving_their_directory': links_leaving(pub, tree),
        }
    # main leaves an empty "repo" directory in every build it publishes
    main_tree = {k: v for k, v in trees['main'].items() if k != 'repo'}
    diff = sorted(k for k in set(main_tree) | set(trees['patched'])
                  if main_tree.get(k) != trees['patched'].get(k))
    res['tree_differences_from_main'] = len(diff)
    res['first_differences'] = [[k, main_tree.get(k), trees['patched'].get(k)]
                                for k in diff[:6]]

    p = res['patched']
    problems = []
    if p['outside_changed']:
        problems.append('changed files outside the target directory')
    if p['left_behind']:
        problems.append('left %r behind' % p['left_behind'])
    if p['links_leaving_their_directory']:
        problems.append('published links %r'
                        % p['links_leaving_their_directory'])
    if expect == 'publish' and (p['outcome'] != 'published'
                                or p['build_dir'] != 'dir'):
        problems.append('did not publish')
    if expect == 'refuse' and (p['outcome'] == 'published'
                               or p['build_dir'] != (
                                   'dir' if setup is existing_build
                                   else 'absent')):
        problems.append('did not refuse')
    if same_tree and diff:
        problems.append('tree differs from main')
    if setup is existing_build and 'old.txt' not in trees['patched']:
        problems.append('the existing build was changed')
    res['patched_as_expected'] = not problems
    if problems:
        failures.append((label, problems))
    print(json.dumps(res))


def existing_build(target):
    os.makedirs(os.path.join(target, BUILDID))
    open(os.path.join(target, BUILDID, 'old.txt'), 'w').close()


def other_build(target):
    os.makedirs(os.path.join(target, OTHER_BUILD))
    open(os.path.join(target, OTHER_BUILD, 'key.pub'), 'w').close()


def benign(z):
    directory(z, 'repo/')
    reg(z, 'repo/key.pub', 'KEY\n')
    directory(z, 'repo/host/')
    reg(z, 'repo/host/repodata/repomd.xml', '<x/>\n')
    z.writestr(zipfile.ZipInfo('repo/vm/README'), 'entry without unix mode\n')
    reg(z, 'repo/vm/archlinux/pkgs/qubes-test.db.tar.gz', 'db\n')
    link(z, 'repo/vm/archlinux/pkgs/qubes-test.db', 'qubes-test.db.tar.gz')
    reg(z, 'repo/vm/archlinux/pkgs/qubes-test.files.tar.gz', 'files\n')
    link(z, 'repo/vm/archlinux/pkgs/qubes-test.files',
         'qubes-test.files.tar.gz')
    reg(z, 'repo/inner.zip', build(lambda y: link(y, 'repo/l', '/etc/passwd')))


def corrupt_member():
    data = bytearray(build(lambda z: (reg(z, 'repo/key.pub', 'A' * 200),
                                      reg(z, 'repo/b.txt', 'B' * 200)),
                           compression=zipfile.ZIP_STORED))
    data[data.index(b'AAAA')] ^= 0xFF
    return bytes(data)


def encrypted_member():
    data = bytearray(build(lambda z: (reg(z, 'repo/key.pub'),
                                      reg(z, 'repo/enc'))))
    for signature, flag_offset in ((b'PK\x03\x04', 6), (b'PK\x01\x02', 8)):
        pos = data.index(signature, data.index(signature) + 1)
        data[pos + flag_offset] |= 0x1
    return bytes(data)


patched = load_patched()

for zip_path in REAL_ZIPS:
    with open(zip_path, 'rb') as f:
        run('real archive ' + os.path.basename(zip_path), f.read(),
            'publish', same_tree=True)

run('benign: Arch repo-add links, entry without mode, nested zip',
    build(benign), 'publish')
run('benign, service umask 077', build(benign), 'publish', umask=0o077)
run('benign with an executable file (stored mode 0755)',
    build(lambda z: (reg(z, 'repo/key.pub'), reg(z, 'repo/tool', mode=0o755))),
    'publish')
run('link to a file in the same directory, two levels down',
    build(lambda z: (reg(z, 'repo/a/b/f'), link(z, 'repo/a/b/l', 'f'))),
    'publish', same_tree=True)
run('entries outside repo/ next to a good repo/',
    build(lambda z: (reg(z, 'repo/key.pub'), reg(z, 'other/file'))), 'publish')
run('names ../x, /abs/x, repo/../repo/x, C:/x and a backslash name',
    build(lambda z: (reg(z, 'repo/key.pub'), reg(z, '../x'), reg(z, '/abs/x'),
                     reg(z, 'repo/../repo/y'), reg(z, 'C:/x'),
                     reg(z, 'repo\\..\\z'))), 'publish')
run('fifo entry', build(lambda z: (reg(z, 'repo/key.pub'), z.writestr(
    entry('repo/fifo', stat.S_IFIFO | 0o644), ''))), 'publish')
run('only an empty repo/ directory',
    build(lambda z: directory(z, 'repo/')), 'publish')

refused = {
    'top-level repo -> outside directory (absolute)':
        lambda z: link(z, 'repo', OUTSIDE + '/db'),
    'top-level repo -> outside directory (relative)':
        lambda z: link(z, 'repo', '../../outside/db'),
    'top-level repo -> file next to it':
        lambda z: (reg(z, 'x'), link(z, 'repo', 'x')),
    'link -> outside file (absolute)':
        lambda z: (reg(z, 'repo/key.pub'),
                   link(z, 'repo/leak', OUTSIDE + '/secret.txt')),
    'link -> outside file (relative)':
        lambda z: (reg(z, 'repo/key.pub'),
                   link(z, 'repo/leak', '../../../outside/secret.txt')),
    'link below a directory stored with mode 0311':
        lambda z: (reg(z, 'repo/key.pub'), directory(z, 'repo/x/', 0o311),
                   link(z, 'repo/x/leak', OUTSIDE + '/secret.txt')),
    'link below a directory stored with mode 0444':
        lambda z: (reg(z, 'repo/key.pub'), directory(z, 'repo/x/', 0o444),
                   link(z, 'repo/x/leak', OUTSIDE + '/secret.txt')),
    'link inside before the move, outside after (repo/a/l -> ../../repo/key.pub)':
        lambda z: (reg(z, 'repo/key.pub'),
                   link(z, 'repo/a/l', '../../repo/key.pub')),
    'link to a file in the parent directory (../key.pub)':
        lambda z: (reg(z, 'repo/key.pub'), reg(z, 'repo/vm/f'),
                   link(z, 'repo/vm/up', '../key.pub')),
    'link with ./ in the target (./key.pub)':
        lambda z: (reg(z, 'repo/key.pub'), link(z, 'repo/dot', './key.pub')),
    'link to a directory in the same directory':
        lambda z: (reg(z, 'repo/host/f'), link(z, 'repo/sub', 'host')),
    'link chain, link first (a -> b, b -> key.pub)':
        lambda z: (reg(z, 'repo/key.pub'), link(z, 'repo/a', 'b'),
                   link(z, 'repo/b', 'key.pub')),
    'link chain, target first (b -> key.pub, a -> b)':
        lambda z: (reg(z, 'repo/key.pub'), link(z, 'repo/b', 'key.pub'),
                   link(z, 'repo/a', 'b')),
    'file, then a link with the same name':
        lambda z: (reg(z, 'repo/key.pub'), reg(z, 'repo/k'),
                   link(z, 'repo/k', 'key.pub')),
    'link, then a file with the same name':
        lambda z: (reg(z, 'repo/key.pub'), link(z, 'repo/k', 'key.pub'),
                   reg(z, 'repo/k')),
    'two links with the same name':
        lambda z: (reg(z, 'repo/key.pub'), reg(z, 'repo/other'),
                   link(z, 'repo/k', 'key.pub'), link(z, 'repo/k', 'other')),
    'link name ../../evil (a file key.pub is next to where it would go)':
        lambda z: (reg(z, 'repo/key.pub'), reg(z, 'key.pub'),
                   link(z, '../../evil', 'key.pub')),
    'link name /abs/evil':
        lambda z: (reg(z, 'repo/key.pub'), reg(z, 'abs/key.pub'),
                   link(z, '/abs/evil', 'key.pub')),
    'link name repo/../x':
        lambda z: (reg(z, 'repo/key.pub'), reg(z, 'key.pub'),
                   link(z, 'repo/../x', 'key.pub')),
    'link name repo/./y':
        lambda z: (reg(z, 'repo/key.pub'), link(z, 'repo/./y', 'key.pub')),
    'link name repo//z':
        lambda z: (reg(z, 'repo/key.pub'), link(z, 'repo//z', 'key.pub')),
    'link outside repo/ to a file next to it (other/l -> f)':
        lambda z: (reg(z, 'repo/key.pub'), reg(z, 'other/f'),
                   link(z, 'other/l', 'f')),
    'link to itself':
        lambda z: (reg(z, 'repo/key.pub'), link(z, 'repo/a', 'a')),
    'link loop a -> b, b -> a':
        lambda z: (reg(z, 'repo/key.pub'), link(z, 'repo/a', 'b'),
                   link(z, 'repo/b', 'a')),
    'link to a missing file':
        lambda z: (reg(z, 'repo/key.pub'), link(z, 'repo/a', 'nothing')),
    'link target ..':
        lambda z: (reg(z, 'repo/key.pub'), link(z, 'repo/p', '..')),
    'link target .':
        lambda z: (reg(z, 'repo/key.pub'), link(z, 'repo/q', '.')),
    'link with an empty target':
        lambda z: (reg(z, 'repo/key.pub'), link(z, 'repo/r', '')),
    'link target of 300 bytes':
        lambda z: (reg(z, 'repo/key.pub'), link(z, 'repo/long', 'a' * 300)),
    'link target of 64 MiB':
        lambda z: (reg(z, 'repo/key.pub'),
                   link(z, 'repo/huge', 'a' * (64 * 1024 * 1024))),
    'link target with a NUL byte':
        lambda z: (reg(z, 'repo/key.pub'), link(z, 'repo/a', 'key.pub\0x')),
    'link target that is not UTF-8':
        lambda z: (reg(z, 'repo/key.pub'), link(z, 'repo/a', b'\xff\xfe')),
    'link target with a trailing slash (key.pub/)':
        lambda z: (reg(z, 'repo/key.pub'), link(z, 'repo/x', 'key.pub/')),
    'link name with a trailing slash':
        lambda z: (reg(z, 'repo/key.pub'), link(z, 'repo/w/', 'key.pub')),
    'link, then a file below it':
        lambda z: (reg(z, 'repo/key.pub'), link(z, 'repo/l', 'key.pub'),
                   reg(z, 'repo/l/f')),
    'unzip error after a link (leak -> outside file, then leak/x)':
        lambda z: (link(z, 'leak', OUTSIDE + '/secret.txt'), reg(z, 'leak/x'),
                   reg(z, 'repo/key.pub')),
    'file and directory with the same name':
        lambda z: (reg(z, 'repo/k'), reg(z, 'repo/k/f')),
    'no repo/ in the archive':
        lambda z: reg(z, 'other/file'),
}
for label, fill in refused.items():
    run(label, build(fill), 'refuse')

run('top-level repo -> another build (file with that name in the archive)',
    build(lambda z: (reg(z, OTHER_BUILD), link(z, 'repo', OTHER_BUILD))),
    'refuse', setup=other_build)
run('corrupted member data', corrupt_member(), 'refuse')
run('member flagged as encrypted', encrypted_member(), 'refuse')
run('not a zip file', b'this is not a zip archive\n' * 10, 'refuse')
run('build directory already exists and is not empty (same minute)',
    build(lambda z: reg(z, 'repo/key.pub')), 'refuse', setup=existing_build)
run('build directory already exists and is empty',
    build(lambda z: reg(z, 'repo/key.pub')), 'publish',
    setup=lambda target: os.makedirs(os.path.join(target, BUILDID)))
run('repo is a regular file',
    build(lambda z: reg(z, 'repo', 'not a directory\n')), 'refuse')

remove(WORK)
print('%d archives, %d not as expected with the patched code'
      % (len(cases), len(failures)), file=sys.stderr)
for label, problems in failures:
    print('NOT AS EXPECTED: %s: %s' % (label, '; '.join(problems)),
          file=sys.stderr)
sys.exit(1 if failures else 0)

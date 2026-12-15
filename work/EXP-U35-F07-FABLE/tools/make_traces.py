#!/usr/bin/env python3
"""Build the MR trace folds and the scrubbed public logs from a copy of the build host's run dir.

usage: make_traces.py <copied run dir> <out dir>
Writes <out>/traces.md (one <details> fold per run, with the complete output of that run) and <out>/logs/
(scrubbed copies of every log). Scrubbing removes only the build host's name, boot id, KSM state and kernel.
"""
import os
import re
import sys

RUN, OUT = sys.argv[1], sys.argv[2]
IMAGE = open(os.path.join(RUN, 'IMAGE')).read().strip()
HOSTLINE = re.compile(r' host=\S+ boot_id=\S+ ksm_run=\S+ kernel=\S+')
JOBS = (
    ('amdgpu', 'debian/x86_64_build_amdgpu', "EXTRA_OPTION='-D drm-renderers=amdgpu-experimental'"),
    ('check-meson', 'mesa check meson', "EXTRA_OPTION='-D werror=true' TEST_SUITE=make-check-meson CC=clang-19"),
    ('amdgpu-werror-tests', 'amdgpu renderer with -Werror, then meson test (not a CI job)',
     "EXTRA_OPTION='-D werror=true -D drm-renderers=amdgpu-experimental' TEST_SUITE=make-check-amdgpu CC=clang-19"),
    ('amdgpu-novrend-werror', 'amdgpu renderer alone with -Werror (not a CI job)',
     "EXTRA_OPTION='-D werror=true -D drm-renderers=amdgpu-experimental -D vrend=false -D tests=false' CC=clang-19"),
)


def scrub(text):
    text = HOSTLINE.sub('', text)
    return re.sub(r'ip-\d+-\d+-\d+-\d+', 'build-host', text)


def read(path):
    return scrub(open(path, errors='replace').read())


def fence(body):
    return '```\n' + body.rstrip('\n') + '\n```\n'


def fold(summary, body):
    return '<details><summary>%s</summary>\n\n%s\n</details>\n' % (summary, body)


def commit_of(tree):
    return open(os.path.join(RUN, 'src', tree + '.commit')).read().strip()


folds = []
harness_cmd = '$ podman run --rm --cap-add SYS_PTRACE -v "$PWD:/w" %s bash /w/run-harness.sh\n' % IMAGE
harness_note = '# one result line per case; the complete output of each case is in logs/harness/ of the proof folder\n'
folds.append(fold('Harness run on main, main + patch, the patch reverted, 1.3.0, 1.3.0 + patch, and the patch without '
                  'its free for the leak check (complete driver output)',
                  fence(harness_cmd + harness_note + read(os.path.join(RUN, 'logs', 'harness-run.log')))))

for tree, label in (('main', 'main'), ('patched', 'main + patch')):
    body = '# tree %s = %s\n' % (tree, commit_of(tree))
    body += '# each job runs .gitlab-ci/meson/build.sh in %s with FDO_CI_CONCURRENT=8\n' % IMAGE
    for job, name, env in JOBS:
        body += '\n# ===== %s\n$ %s .gitlab-ci/meson/build.sh\n' % (name, env)
        body += read(os.path.join(RUN, 'logs', 'ci-%s-%s.log' % (tree, job))).rstrip('\n') + '\n'
    if tree == 'patched':
        body += ('\n# ===== clang-format on the changed lines, with the repository\'s src/drm/.clang-format\n'
                 '$ clang-format-diff-19 -p1 < patched.diff\n')
        body += read(os.path.join(RUN, 'logs', 'ci-patched-fmt.log'))
    folds.append(fold('Builds and tests in the CI image on %s: two CI jobs and two extra -Werror builds '
                      '(complete output)' % label, fence(body)))

scripts = ''
for name in ('run-harness.sh', 'run-ci.sh'):
    scripts += '# ===== %s\n%s\n' % (name, read(os.path.join(RUN, name)).rstrip('\n'))
folds.append(fold('The scripts that ran inside the image: run-harness.sh and run-ci.sh', fence(scripts)))

os.makedirs(os.path.join(OUT, 'logs'), exist_ok=True)
with open(os.path.join(OUT, 'traces.md'), 'w') as f:
    f.write('\n'.join(folds))
for root, _dirs, files in os.walk(os.path.join(RUN, 'logs')):
    for name in files:
        src = os.path.join(root, name)
        dst = os.path.join(OUT, 'logs', os.path.relpath(src, os.path.join(RUN, 'logs')))
        os.makedirs(os.path.dirname(dst), exist_ok=True)
        with open(dst, 'w') as f:
            f.write(read(src))
print('folds:', len(folds), 'chars:', sum(len(x) for x in folds))

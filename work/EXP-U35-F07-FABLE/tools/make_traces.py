#!/usr/bin/env python3
"""Build the MR trace folds and the scrubbed public logs from a copy of the build host's run dir.

usage: make_traces.py <copied run dir> <out dir>
Writes <out>/traces.md with three <details> folds (the harness cases; LeakSanitizer and strace; the CI
jobs and clang-format), each opening with the commands that produced it, and <out>/logs/ with scrubbed
copies of every log. Scrubbing removes the build host's name, boot id, KSM state and kernel, and the
reference to our planning notes in one harness-only commit subject. Nothing else is removed.
"""
import os
import re
import sys

RUN, OUT = sys.argv[1], sys.argv[2]
IMAGE = open(os.path.join(RUN, 'IMAGE')).read().strip()
HOSTLINE = re.compile(r' host=\S+ boot_id=\S+ ksm_run=\S+ kernel=\S+')
JOBS = (
    ('amdgpu', 'debian/x86_64_build_amdgpu', "EXTRA_OPTION='-D drm-renderers=amdgpu-experimental'"),
    ('check-meson', 'mesa check meson',
     "EXTRA_OPTION='-D werror=true' TEST_SUITE=make-check-meson LLVM_VERSION=19 CC=clang-19"),
    ('amdgpu-werror-tests', 'amdgpu renderer with -Werror, then meson test (not a CI job)',
     "EXTRA_OPTION='-D werror=true -D drm-renderers=amdgpu-experimental' TEST_SUITE=make-check-amdgpu "
     "LLVM_VERSION=19 CC=clang-19"),
    ('amdgpu-novrend-werror', 'amdgpu build with vrend and the tests off, with -Werror (not a CI job)',
     "EXTRA_OPTION='-D werror=true -D drm-renderers=amdgpu-experimental -D vrend=false -D tests=false' "
     "LLVM_VERSION=19 CC=clang-19"),
)


def scrub(text):
    text = HOSTLINE.sub('', text)
    text = text.replace(' (option A of PLAN.md)', '')
    return re.sub(r'ip-\d+-\d+-\d+-\d+', 'build-host', text)


def read(path):
    return scrub(open(path, errors='replace').read())


def fence(body):
    return '```\n' + body.rstrip('\n') + '\n```\n'


def fold(summary, body):
    return '<details><summary>%s</summary>\n\n%s\n</details>\n' % (summary, body)


def commit_of(tree):
    return open(os.path.join(RUN, 'src', tree + '.commit')).read().strip()


harness = read(os.path.join(RUN, 'logs', 'harness-run.log'))
cut = harness.index('\n=== leak check')
cases, leak_strace = harness[:cut + 1], harness[cut + 1:]
command = '$ podman run --rm --cap-add SYS_PTRACE -v "$PWD:/w" %s bash /w/run-harness.sh\n' % IMAGE

folds = [fold(
    'Harness cases on main, main with the patch, the patch reverted, 1.3.0 and 1.3.0 with the patch '
    '(the fuzzer input faults only on 1.3.0)',
    fence(command +
          '# run-harness.sh builds src/libvirglrenderer.a with clang 19, ASan and UBSan and\n'
          '# -Ddrm-renderers=amdgpu-experimental for six trees: the five above, and draft-no-free (the\n'
          '# patch without its free), which only the leak check in the next fold uses. It links\n'
          '# harness/verify_virgl.c and the fuzzer target in harness/fuzz_drm.c against each build, and\n'
          '# runs every case on the five trees above, from /w/build, as\n'
          '#   ASAN_OPTIONS=detect_leaks=0:halt_on_error=1 UBSAN_OPTIONS=print_stacktrace=1:halt_on_error=1 \\\n'
          '#   FUZZ_DRM_DRIVER=amdgpu timeout 60 ./verify_<tree> <case>\n'
          '# and the fuzzer input as ./fuzz_<tree> /w/harness/fuzzer-input-blob-size.bin -runs=1.\n'
          '# Each line shows the exit code and the first result lines of one case. The complete output\n'
          '# of each case is logs/harness/<tree>-<case>.log in the proof folder.\n' + cases))]

folds.append(fold(
    'LeakSanitizer on two blobs the patch rejects, and strace of the GPU buffer mappings',
    fence('# Same run and builds as above. Leak check, per tree and case:\n'
          '#   ASAN_OPTIONS=detect_leaks=1 FUZZ_DRM_DRIVER=amdgpu timeout 60 ./verify_<tree> <case>\n'
          '# strace, per tree and case:\n'
          '#   ASAN_OPTIONS=detect_leaks=0 FUZZ_DRM_DRIVER=amdgpu timeout 60 \\\n'
          '#   strace -f -e trace=mmap,munmap -o strace-<tree>-<case>.txt ./verify_<tree> <case>\n'
          '# Shown: each MAP_SHARED mmap(), each munmap() of one of those addresses, SIGSEGV and exit\n'
          '# records. fd 6 is the 4 KiB shmem blob, which every case maps first. fd 7 is the GEM buffer.\n'
          '# A blob the patch rejects is never mapped, so the blocks of the patched trees have no fd 7 line.\n'
          '# The filter records a shared mapping only when its address is on the same line as mmap().\n'
          '# When calls from two threads overlap, strace -f writes a call on two lines ("<unfinished ...>"\n'
          '# and "<... mmap resumed>"). The address then comes on the later line, so the filter skips that\n'
          '# mmap() and its munmap(): that is why "patched undersize-map-fixed" and "reverted\n'
          '# oversize-unmap" have no fd 6 lines.\n'
          '# The complete strace output is logs/harness/strace-<tree>-<case>.txt in the proof folder.\n' +
          leak_strace)))

body = ''
for tree, label in (('main', 'main'), ('patched', 'main with the patch')):
    body += '# ===== tree %s (%s) = %s\n' % (tree, label, commit_of(tree))
    body += '# each job runs .gitlab-ci/meson/build.sh in %s with FDO_CI_CONCURRENT=8\n' % IMAGE
    for job, name, env in JOBS:
        body += '\n# ----- %s\n$ %s .gitlab-ci/meson/build.sh\n' % (name, env)
        body += read(os.path.join(RUN, 'logs', 'ci-%s-%s.log' % (tree, job))).rstrip('\n') + '\n'
    body += '\n'
body += ('# ===== clang-format on the changed lines of the patch, with src/drm/.clang-format\n'
         '$ clang-format-diff-19 -p1 < patched.diff\n')
body += read(os.path.join(RUN, 'logs', 'ci-patched-fmt.log'))
folds.append(fold(
    'Builds and tests in the CI image on main and on main with the patch: debian/x86_64_build_amdgpu, '
    'mesa check meson, two extra -Werror builds, and clang-format on the changed lines',
    fence(body)))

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

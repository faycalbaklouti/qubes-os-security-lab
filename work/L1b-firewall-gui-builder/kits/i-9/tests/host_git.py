#!/usr/bin/env python3
"""Which host-side git commands of qubes-builderv2 run a helper named in a
fetched repository's own .git/config?

Builds a source directory the way a fetch executor's copy_out leaves it
(a normal clone, owned by the builder user), adds one config-driven helper
to its .git/config (plus a .gitattributes line where the helper needs one),
then calls the real builderv2 code paths that run git on the host against
that directory. Each helper only creates a marker file.

usage: python3 host_git.py <qubes-builderv2 checkout> <workdir>
exit 1 if any helper ran.
"""
import shutil
import subprocess
import sys
from pathlib import Path
from types import SimpleNamespace

SRC = Path(sys.argv[1]).resolve()
WORK = Path(sys.argv[2]).resolve()
sys.path.insert(0, str(SRC))
from click.testing import CliRunner  # noqa: E402
from qubesbuilder.cli.cli_package import diff as qb_package_diff  # noqa: E402
from qubesbuilder.component import QubesComponent  # noqa: E402

HELPERS = {
    # name: (config key, value, .gitattributes line or None)
    'core.fsmonitor': ('core.fsmonitor', 'touch {marker}; false', None),
    'filter.clean': ('filter.x.clean', 'touch {marker}; cat', '* filter=x'),
    'diff.external': ('diff.external', 'touch {marker}; true', None),
    'diff.textconv': ('diff.x.textconv', 'touch {marker}; cat', '* diff=x'),
}

CALLS = {
    # QubesComponent.get_version(): "git describe" when there is no
    # "version" file in the source
    'get_version': lambda d: QubesComponent(source_dir=d).get_version(),
    # QubesComponent.get_source_commit_hash(), used by check_dependencies()
    'get_source_commit_hash':
        lambda d: QubesComponent(source_dir=d).get_source_commit_hash(),
    # "qb package diff": git status, then git diff piped to less
    'qb package diff': lambda d: CliRunner().invoke(
        qb_package_diff,
        obj=SimpleNamespace(components=[SimpleNamespace(source_dir=d)])),
}


def git(*args, cwd):
    subprocess.run(['git', '-c', 'user.name=t', '-c', 'user.email=t@t',
                    *args], cwd=cwd, check=True,
                   stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)


def make_source(name, key, value, attr):
    d = WORK / name
    shutil.rmtree(d, ignore_errors=True)
    d.mkdir(parents=True)
    git('init', '-q', cwd=d)
    (d / 'README').write_text('x\n')
    if attr:
        (d / '.gitattributes').write_text(attr + '\n')
    git('add', '.', cwd=d)
    git('commit', '-qm', 'c', cwd=d)
    git('tag', '-a', '-m', 't', 'v1.0-1', cwd=d)
    # a local change, as left by a fetch that is not clean
    (d / 'README').write_text('changed\n')
    marker = WORK / (name + '.ran')
    marker.unlink(missing_ok=True)
    git('config', key, value.format(marker=marker), cwd=d)
    return d, marker


def main():
    shutil.rmtree(WORK, ignore_errors=True)
    WORK.mkdir(parents=True)
    print(subprocess.run(['git', '--version'], capture_output=True,
                         text=True).stdout.strip())
    print('qubes-builderv2', subprocess.run(
        ['git', '-C', str(SRC), 'rev-parse', 'HEAD'],
        capture_output=True, text=True).stdout.strip())
    hits = 0
    for call_name, call in CALLS.items():
        for helper, (key, value, attr) in HELPERS.items():
            d, marker = make_source(
                '{}-{}'.format(call_name.replace(' ', '_'), helper),
                key, value, attr)
            try:
                call(d)
            except Exception as e:  # pylint: disable=broad-except
                print('   ({} raised {})'.format(call_name, type(e).__name__))
            ran = marker.exists()
            hits += ran
            print('{:24} {:16} helper ran on the host: {}'.format(
                call_name, helper, 'YES' if ran else 'no'))
    print('RESULT: {} host helper execution(s)'.format(hits))
    return 1 if hits else 0


if __name__ == '__main__':
    sys.exit(main())

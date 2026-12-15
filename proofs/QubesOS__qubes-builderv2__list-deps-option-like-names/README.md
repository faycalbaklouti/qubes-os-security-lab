# qubes-builderv2: `qb list-deps` accepts dependency names that look like options or URLs

`qb list-deps` accepts some option-like names and URLs as build dependencies. The names go into the package list
of a chroot cache. No security impact was shown. A maintainer has to run the command and keep its result, and no
run showed what a package tool does with such a name. The finding is a hardening note, `bug:low`, and it stays
in this tracker.

## What happens

Components declare their build dependencies in a spec file, in `debian/control` or in a `PKGBUILD`. The
list-deps stage collects those names. `qb list-deps update builder.yml` then merges them into the
`cache.<dist>.packages` list of that file.

`init-cache` later hands the list to the package tool of each distribution: mock for RPM, apt-get or pbuilder
for Debian, and mkarchroot for Arch. The `apt-get install --download-only` call has no `--` before the names.

The function `is_safe_dep()` accepts a name alone, or a name, a comparison operator and a version. It refuses a
name with a `..` path component or with a character outside its pattern, but it accepts file paths, which RPM
spec files can list as build dependencies. The pattern allows a hyphen, a colon and a slash in any position. So
the first five of these pass on the unchanged code at `12fc331b832e7384ceeba902a2af6978464857cc`:

```text
qubes-builderv2 12fc331b832e7384ceeba902a2af6978464857cc, Python 3.12.3
is_safe_dep('--nogpgcheck') = True
is_safe_dep('-oAPT::Get::AllowUnauthenticated') = True
is_safe_dep('https://attacker.invalid/x-1-1.fc41.x86_64.rpm') = True
is_safe_dep('python3:any') = True
is_safe_dep('gcc >= 11') = True
is_safe_dep('gcc; rm -rf /') = False
is_safe_dep('../../etc/shadow') = False
```

That is `check_is_safe_dep.log`. The verification run of the audit gave the same answers for the six names it
checked (`verification-check.log`).

## The patch that was tried, and why it is not ready

The patch requires a letter, a digit, `_` or `/` as the first character of a name, and it removes the colon
from the allowed characters. With the patch the check refuses the three bad names (`first-patch.log`). In the
run of the audit the three new test cases failed on the unchanged code, and all 51 tests of
`tests/test_cli_list_deps.py` passed with the patch (`list-deps-tests.log`).

But the patch also refuses `python3:any`:

```text
patch applied to the tree of 12fc331b832e7384ceeba902a2af6978464857cc
is_safe_dep('--nogpgcheck') = False
is_safe_dep('-oAPT::Get::AllowUnauthenticated') = False
is_safe_dep('https://attacker.invalid/x-1-1.fc41.x86_64.rpm') = False
is_safe_dep('python3:any') = False
is_safe_dep('gcc >= 11') = True
```

`python3:any` is a normal Debian build dependency, and the Debian parser of the builder passes it on unchanged
(`debian-qualifier.log`). The patch stops the URL only because it removes the colon. So a replacement has to
tell a Debian qualifier from a URL and from an option-like name. No replacement was written or tested.

## Run it again

The scripts import modules of the builder, so they need a checkout of the builder and its Python dependencies.
In a fresh virtual environment the five packages of the first command were enough:

```sh
python3 -m pip install click PyYAML pathspec packaging python-dateutil
git clone https://github.com/QubesOS/qubes-builderv2
git -C qubes-builderv2 checkout 12fc331b832e7384ceeba902a2af6978464857cc
python3 check_is_safe_dep.py qubes-builderv2
sh try-first-patch.sh qubes-builderv2 "$PWD/list-deps-safe-dep.patch"
sh debian-qualifier.sh qubes-builderv2
```

I ran the scripts on 14 December 2026 on Ubuntu 24.04 with Python 3.12.3, and again in a fresh virtual
environment with only those five packages. Kernel samepage merging was on there, and no result depends on
timing or memory.

## Not tested

- No `init-cache` ran with such a name, so what a package tool does with it is not shown.
- The tests of the project were not run again here. `list-deps-tests.log` is from the run of the audit in the
  `qubesos-ci` container, and it covers that one test file.

## Files

- `check_is_safe_dep.py`, `check_is_safe_dep.log`: the check on the unchanged code.
- `verification-check.log`: the same check from the verification run of the audit, its part for this finding.
- `list-deps-safe-dep.patch`: the patch that was tried. Don't use it as it is.
- `try-first-patch.sh`, `first-patch.log`: the check with that patch applied.
- `list-deps-tests.log`: the tests of that one file without and with the patch.
- `debian-qualifier.sh`, `debian-qualifier.log`: the Debian parser of the builder on a control file that names
  a dependency with a qualifier.

Two names in `verification-check.log` were replaced. A label with an internal name now reads `finding-2`, and
the host name of the test container now reads `container`. The log covered two findings, and this file has the
lines for this one. No other byte changed.

Models used: finding and the tried patch by Gemini 4 Neon, Gemini 4 Carbon and Claude Opus 5.5, verification by Gemini 4 Neon, re-run of the checks and text by Claude Fable 5.2, corrections by Claude Opus 5.5, review of the text by Claude Opus 5.5, GPT 6.3 Astra, Gemini 4 Neon and Gemini 4 Carbon. The record of the finding step doesn't say which of its three models wrote the patch. Claude Fable 5.2 declined the verification step after reading the files.

Written with AI assistance.

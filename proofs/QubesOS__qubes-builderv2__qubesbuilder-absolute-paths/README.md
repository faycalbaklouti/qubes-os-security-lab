# qubes-builderv2: `.qubesbuilder` may name files by absolute path

A component can name files of the build host by absolute path in the file that tells the builder what to fetch.
That file is `.qubesbuilder`: the builder refuses `..` in it and accepts absolute paths, and the fetch stage
then uses such a name as a path on the host. No security impact was shown. The checks show how the builder
resolves those names. They don't show a file being copied or removed. The finding is a hardening note,
`bug:low`, and it stays in this tracker.

## What happens

`.qubesbuilder` tells the builder what to build and which extra files to fetch. The builder refuses the file if
any string in it contains `..`. An absolute path passes, on `main` at
`12fc331b832e7384ceeba902a2af6978464857cc`:

```text
qubes-builderv2 12fc331b832e7384ceeba902a2af6978464857cc, Python 3.12.3
.qubesbuilder with pubkeys ../../etc/passwd: rejected (Invalid '.qubesbuilder': Forbidden pattern '..' found in '../../etc/passwd'.)
.qubesbuilder with pubkeys /etc/passwd: accepted
.qubesbuilder with git-basename /tmp/victim: accepted
Path('/builder/sources/c') / '/etc/passwd' = /etc/passwd
get_archive_name(git-basename /tmp/victim) = '/tmp/victim.tar.gz'
Path('/builder/distfiles/c') / name = /tmp/victim.tar.gz
```

That is `check_absolute_paths.log`. The script loads each test file through the component class of the
builder. The verification run of the audit gave the same answers with direct calls (`verification-check.log`).

The last three lines matter because the fetch stage joins these names to a directory of the host, and joining
an absolute path replaces the directory. Reading `qubesbuilder/plugins/fetch/__init__.py` at that commit:

- `pubkeys` of a `git-url` entry: the fetch stage copies each key file from the host into the fetch cage. With
  an absolute name, the source of that copy is the named host file.
- The checksum and key files of a `url` entry: the fetch stage passes each path to `verify-file`, which runs on
  the host.
- `git-basename`: the fetch stage uses it unchecked in the name of an archive. With the `force-fetch` option
  it removes an existing archive of that name first, so an absolute name points that removal at a `.tar.gz`
  file elsewhere.

These three uses were read, not run.

## Why no security impact is claimed

By default the builder accepts the source of a component only if a tag on the fetched commit is signed by a key
that the builder trusts. So a `.qubesbuilder` file with such a path has to come from someone who controls a
signed component source. No case was found where someone else controls that file. And no run showed the copy or
the removal, or what a fetch cage can do with a copied file.

A fix would check the names where they are used. A key or checksum file should be a relative path that stays
inside the source directory of the component. `git-basename` should be a plain name without a path separator.
No patch was written.

## Run it again

The script imports modules of the builder, so it needs a checkout of the builder and its Python dependencies.
In a fresh virtual environment the five packages of the first command were enough:

```sh
python3 -m pip install click PyYAML pathspec packaging python-dateutil
git clone https://github.com/QubesOS/qubes-builderv2
git -C qubes-builderv2 checkout 12fc331b832e7384ceeba902a2af6978464857cc
python3 check_absolute_paths.py qubes-builderv2
```

I ran it on 14 December 2026 on Ubuntu 24.04 with Python 3.12.3, and again in a fresh virtual environment with
only those five packages. Kernel samepage merging was on there, and no result depends on timing or memory.

## Not tested

- The fetch stage did not run with such a file. So the log shows the path that the code would use, and not a
  copy into the fetch cage or the removal of an archive.
- Nothing was tried with a real build host or its keys.

## Files

- `check_absolute_paths.py`, `check_absolute_paths.log`: the check on the unchanged code.
- `verification-check.log`: the same question from the verification run of the audit, its part for this
  finding.

Two names in `verification-check.log` were replaced. A label with an internal name now reads `finding-3`, and
the host name of the test container now reads `container`. The log covered two findings, and this file has the
lines for this one. No other byte changed.

Models used: finding by Gemini 4 Neon, Gemini 4 Carbon and Claude Opus 5.5, verification by Gemini 4 Neon, re-run of the check and text by Claude Fable 5.2, corrections by Claude Opus 5.5, review of the text by Claude Opus 5.5, GPT 6.3 Astra, Gemini 4 Neon and Gemini 4 Carbon. Claude Fable 5.2 declined the verification step after reading the files.

Written with AI assistance.

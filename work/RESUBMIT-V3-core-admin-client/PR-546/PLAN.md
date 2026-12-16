# Plan: QubesOS/qubes-core-admin-client#546, code and text

Written by Claude Opus 5.5 (the writer gate's choice while Fable is unavailable), 16 Dec 2026, lane RESUBMIT-V3-core-admin-client.

## Problem

`qvm-template install` unpacks a template package with `tar`; `truncate` and `qvm-template-postprocess` then use the extracted paths and follow symlinks. So a package can cut a dom0 user file to 512 bytes (`root.img.part.00` links to it) or get it copied into the new template's root volume (`root.img` links to it). The PR (head 1657a8a) refuses anything but regular files and directories with one `os.walk()` after extraction. But `os.walk()` skips directories it can't list, and `tar` run by a normal user keeps directory modes from the archive. A template directory with mode 0300 therefore hides a `root.img.part.00` link from the walk while `truncate` still reaches it. Reproduced on 16 Dec with GNU tar 1.35 as a non-root user: the walk refused nothing and the 1984-byte target was cut to 512 bytes. `qvm-template` runs as the dom0 user, so this is the normal case.

## Security grounds (kind and priority unchanged: sec:low)

The attacker is whoever produces a template package the user installs: one signed by an enabled template repository key, or a local package installed with `--nogpgcheck`. They control the package's file list (types, link targets, directory modes). `qvm-template` installs packages without running their scripts, so a package should not read or change dom0 files, yet the `root.img` link copies a dom0 user file into a qube's root volume. A compromised UpdateVM alone can't do it, because the signature is checked before extraction. Shown live on Qubes OS 4.3.2 (12 Dec). Priority stays low: it needs a signed package from an enabled repository, or an explicit `--nogpgcheck`.

## Owner note (C1.2)

1. Owner: `extract_rpm()` in `qubesadmin/tools/qvm_template.py`. It creates the files (`tar`) and is the first code that uses them by path (`truncate`, the `template.rpm` symlink). Its only caller, `install()`, turns `False` into `Failed to extract <name> template`.
2. Existing helper: none (`git grep -E 'os\.walk|scandir|os\.lstat|import stat' origin/main -- qubesadmin` finds nothing).
3. Sibling: `qvm-template-postprocess` reads the same directory afterwards. The legacy RPM `%post` path runs dom0's `rpm` as root with package scripts by design; it is out of scope.
4. Places this patch will change: `extract_rpm()` in the fix commit, `TC_00_qvm_template` in the test commit.

C3.7 counts: walks over `target`: 0 on base, 1 on head. Refusals (message on stderr, `return False`) after extraction: 1 on base (the `template.rpm` symlink), 3 on head (two new conditions with the same idiom).

## Options

A. Keep the PR's walk, collect listing errors with `os.walk(target, onerror=errors.append)`, and refuse the package when there is one. That adds about 5 lines to the PR head. Run as root, the walk lists the directory and refuses the link; run as the dom0 user, it refuses the unlistable directory. Both return `False`.
B. Let a listing error raise: `main()` prints it as `ERROR: ...` and the install stops too. But it needs a local function that re-raises, and `extract_rpm()` would then fail in two ways (an exception or `False`).
C. Check the header's file modes (`RPMTAG_FILEMODES`) before extraction. This doesn't depend on directory modes, but it checks what the header says instead of what `tar` created, and it moves the check away from the code that uses the files. About 20 install tests build headers as dicts without that tag.
D. Keep 1657a8a. It misses the non-root case it exists for.

## Trade-offs and what the maintainers would prefer

- A keeps one walk and the function's own refusal idiom: Marek's 7f8da8a ("Fix creating template.rpm symlink") prints `Failed to create {link_path} symlink: {e!s}` to stderr and returns `False`.
- No helper with one caller, and the smallest change that closes the gap (C3.1, C3.2).
- An `lstat()` error in a directory that can be listed but not searched still raises, as on the PR head. `main()` prints it and the install stops, so that case fails closed without a third branch.
- The messages print the package path and the entry with `!r`. The entry name comes from the package, and `repr()` prints a normal name exactly as the quotes did while escaping control characters.

## Commits (15 Dec standard), on `main` e0746d6, which already has our #540 in the same function

1. `qvm-template: accept only regular files in template packages`: the fix, author faycalbaklouti, no trailer. The PR's current subject has 62 characters, over the 61 that `style-check` allows for this repository. There is no issue line, because no qubes-issues issue exists.
2. `tests: refuse template packages with symlinks`: `test_012` in `TC_00_qvm_template` with `test_010`'s `Popen` mock. It runs one case per template directory mode (0o755 and 0o300) with `subTest`, as `test_011` does, and asserts `False` and that nothing ran after `tar`. It fails on base and with the fix reverted; the 0o300 case also fails on the PR head's code as a non-root user (CI runs as `gitlab-runner`).

Each commit must pass pylint and the CI test job on its own.

## Proof

- Unit: three arms in the `qubesos-ci` image, as a non-root user and as root; CI's pylint and test jobs on base and on each commit.
- Live: a Qubes OS 4.3.2 dom0 (standing lab, under `/root/e2e/LOCK`), as the dom0 user with `--nogpgcheck`, with canaries in a scratch directory. Arms: stock 4.3.36; the `PYTHONPATH` trees of `main` (fix absent), the PR head and this branch; RPMs built from `release4.3` plus the fix commit; then stock reinstalled (`rpm -V` clean). Packages: a `root.img.part.00` link, a `root.img` link, the link inside a 0300 directory, and normal split and unsplit packages. The regression check compares the root volume checksum with the built `root.img`.

## Text

The reader needs first what a template package can do to dom0 files, then the security grounds, then the cause and the fix in a few sentences, with no test narration in the visible part. The bold Testing and verification fold holds where it ran, before and after, the regression check, the untested scope and the proof link. Plain folds below it quote only the decisive lines (before, after, regression, unit). The last line is `Written with AI assistance: ...`. The title is the fix subject plus `[sec:low]`.

## Choice

A.

# Plan: revise QubesOS/qubes-core-admin-client#546 as its code author

Written by Claude Opus 5.5 (the writer gate's choice while Fable 5.2 is constrained), 15 Dec 2026.

## Problem

`qvm-template install` unpacks a template package with `tar` and then runs `truncate` on `root.img.part.00` and hands the directory to `qvm-template-postprocess`; both follow symlinks. So a malicious template package can cut a file the dom0 user can write to 512 bytes (`root.img.part.00` -> file), or have a dom0 file copied into the new template's root volume (`root.img` -> file). The attacker is whoever produces a package the user installs: one signed by an enabled template repository key, or a local package installed with `--nogpgcheck`; a compromised UpdateVM alone can't, because the signature is checked before extraction. #546 (head 1657a8a) refuses anything but regular files and directories after extraction, but its `os.walk()` ignores a directory it can't list: tar keeps directory modes from the package, so a template directory with mode 0300 hides a `root.img.part.00` symlink from the dom0 user, the check passes and `truncate` follows the link (reproduced as a non-root user with tar 1.35: 1984 bytes before, 512 after; root lists the directory and is refused).

## Owner of the state

Owner: `extract_rpm()` in `qubesadmin/tools/qvm_template.py`. It creates the files (tar) and is the first code that uses them by path (`truncate`, the `template.rpm` symlink). `install()` is its only caller and turns `False` into `Failed to extract <name> template`; `qvm-template-postprocess` then reads the same directory. Existing helper: none; `git grep -E "os\.walk|onerror|scandir|os\.lstat|S_ISREG|import stat" origin/main -- qubesadmin` finds nothing. Places this patch will change: `extract_rpm()` and the PR's own `test_012_extract_rpm_symlink`.

## Options

A. Keep the walk and make it fail closed: `os.walk(target, onerror=errors.append)`, and refuse the package (message on stderr, `return False`) when `errors` isn't empty. One walk, the function's existing refusal path, checked right after the walk and before the split-image step. About 6 code lines more than the PR head. As root, the check finds the symlink. As the dom0 user, it refuses the package because it can't list the directory. Both return `False`. An `lstat()` error still raises, as on the PR head, and `main()`'s `except Exception` prints it as `ERROR: ...`, which also stops the install.

B. Replace the walk with an `os.scandir()` stack and let a listing error propagate. About the same size and no `import stat`, but the function then fails by exception for an unlistable directory and by `False` for a symlink. `main()` prints both as `ERROR: ...`, yet the test would need `assertRaises` for a non-root run and `assertEqual(ret, False)` as root.

C. Check `package_hdr[rpm.RPMTAG_FILEMODES]` in `install()` before extraction. No dependence on directory modes, but it trusts that the archive `rpm2archive` writes matches the header instead of checking what tar created, moves the check away from the code that uses the files, and about 20 existing install tests build headers as dicts without that tag.

D. Keep 1657a8a. It misses the 0300 directory for the normal, non-root way of running `qvm-template`.

## Choice: A

- The function's own failure idiom is a message on stderr and `return False` (Marek's 7f8da8a, "Fix creating template.rpm symlink": `Failed to create {link_path} symlink: {e!s}`); A adds one more refusal of the same kind.
- A gives one result, `False`, for root and non-root runs, so one test assertion holds in both.
- No helper with one caller (qubes-code-quality C3.2); C3.7: one walk on the head and one in the revision.
- The two new messages print the package path and the offending entry with `!r` instead of `'{...}'`: the entry name comes from the package, and `repr()` prints a normal name exactly as the quotes did while escaping control characters.
- No maintainer has requested a code change on #546 (the only comments are marmarek's `PipelineRetry` and Codecov's report).

## Test

`test_012_extract_rpm_symlink` loops over the template directory's mode, 0o755 and 0o300, with `mock_popen.reset_mock()` and `self.subTest(...)` per case as `test_011_extract_rpm_fail` does. Each case creates what tar leaves (the template directory, a `root.img.part.00` symlink to the test's temporary file, then `chmod`) before calling `extract_rpm()`, and `subprocess.Popen` is set up with test_010's two lines, so there is no closure and no lint suppression. Asserts per case: `False`, and `rpm2archive` and `tar` were the only commands run (no `truncate`). Dropped from the PR head: the stderr text assert (message text, C4.5) and the size check of the file outside (it can't fail while `truncate` is mocked). 26 test lines instead of the PR head's 32. CI runs as `gitlab-runner`, so in CI the 0o300 case goes through the listing error; as root it goes through `lstat()`.

## Commit

One commit on `main` e0746d6 replacing 1657a8a; author faycalbaklouti, no `Co-authored-by` trailer, no issue line (there is no qubes-issues issue). Subject `qvm-template: accept only regular files in template packages` (60 characters): the PR head's subject is 62, and `style-check --kind commit-msg` fails it against this repository's limit of 61; the new one keeps its wording. Body: what tar recreates and what follows it; refuse anything but regular files and directories; refuse a directory that can't be listed too, and why.

## Proof

- Unit, in the CI image (`qubesos-ci` with the job's packages) as `gitlab-runner` and as root: the new test on base e0746d6 (fails), on the revision (passes), with the fix reverted (fails), and with the PR head's code (the 0o300 case fails as `gitlab-runner`). CI's commands (`python3 -m build --no-isolation`, `xvfb-run ./run-tests` with `ENABLE_SLOW_TESTS=1` and `USER=gitlab-runner`, pylint) on base and revision.
- Live, standing lab `aws3-lab-dom0` (Qubes OS 4.3.2, python3-qubesadmin 4.3.36) under `/root/e2e/LOCK`, as the dom0 user with `--nogpgcheck`, canaries in a scratch directory. Packages: A `root.img.part.00` -> file, B `root.img` -> file, C as A inside a 0300 template directory, a normal split-image package and a normal unsplit `root.img` package. Arms: stock 4.3.36; `PYTHONPATH` trees of `main` e0746d6, the PR head and the revision; the RPM of `release4.3` (v4.3.36) with the revision cherry-picked, installed with `rpm -U`; stock reinstalled (`rpm -V` clean). Recorded per run, with the canaries recreated before each: for A and C the canary's size and hash before and after (stock cuts it to 512 bytes); for B whether a qube is created and whether the first MiB of its root volume equals the canary; for the normal packages the qube's class, features and root-volume sha256 against the built image. Expected: stock and `main` damage the canaries with A, B and C, the PR head with C only; the revision, as a tree and as an RPM, refuses A, B and C before any qube exists; both normal packages install. Package freshness: the installed 4.3.36 is the newest `release4.3` tag; the `current-testing` and `security-testing` dom0 repositories are checked for a newer client before the run.
- `git diff --shortstat` against the base: PR head 2 files, 46 insertions; recorded again for the revision.

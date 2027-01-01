# Nine small fixes for the builder, rpm-oxide, YubiKey login and Thunderbird

These are nine reliability fixes in five Qubes OS repositories, in ten commits. `qubes-builderv2` also gets a commit with tests. None of the fixes is presented as a security fix. The patch series are in `patches/`, and `verify.sh` rebuilds and checks every tree.

| Repository | Base | Head | Tree |
|---|---|---|---|
| `QubesOS/qubes-builderv2` | `2dfa6e104f91eceb8e46bd37ed4d2a80be593f03` | `875da0efc401913575260b1251916e990d36f593` | `18e5841dd0e9b92b85a2ecf64adaa9390060bbfc` |
| `QubesOS/qubes-builderv2-github` | `6a1359f737eeb32bf8bd1365ffb5ce7e7d5fac7d` | `ab09bc871c66e27f01100a9b548214028d290017` | `4a566c44fe8ed22663bd98bfc8bf4903b8b9c985` |
| `QubesOS/qubes-rpm-oxide` | `7d453a288966e12e0fd174be0f2208efc1c2bb6b` | `17b209659ff2aded414b80945f15f9ded6173f9f` | `f804cedf9202400dfc214a0aedac44061438b6cc` |
| `QubesOS/qubes-app-yubikey` | `d823c88352a2c6be8dbbb4fc3996d1043e8a1db9` | `3765e106208968ae8c54f14ad14643e4a3ad4932` | `0455409cc7f113d8f17d7578a6753c7371475ce1` |
| `QubesOS/qubes-app-thunderbird` | `20cd3542d28ae970917cc0ef3d0143753572eabb` | `33da50797bd077980542337dac0168ce269ca8af` | `6283ab927676ed7be96faa5b9495ade006200aec` |

## What each fix changes

**qubes-builderv2**

- `umount-kill` dropped the first process that `lsof` listed, because it filtered the header line twice. One leftover process in a template chroot was never killed, and the mount went on to a lazy unmount. It now kills every listed process.
- `umount-kill` matched mounts by prefix, so unmounting one chroot also acted on a sibling chroot whose name starts the same way. It now matches the mount point and the mounts below it.
- `debian-quilt` lost the last entry of `series.conf` when the file had no final newline. It now keeps it.
- `download-file --uncompress` did not handle `.bz2`, although its usage text and the fetch plugin expect it. A `.bz2` download stayed compressed. It now runs `bunzip2`.
- A separate commit adds tests for these four fixes to `tests/test_scripts.py`.

**qubes-builderv2-github**

- The bot treated the URL of any GitHub repository after "Fixes" or "Closes" as a `qubes-issues` ticket, and commented on the ticket with the same number. It now accepts only `qubes-issues` URLs, as the neighbouring `issue_re` does.
- `action build-iso --final` never told the ISO action that the build is final, so the installer configuration said `is-final: false`. It now passes the flag on.

**qubes-rpm-oxide**

- The Debian package ships two compiled programs that link against librpm, but it declared `Architecture: all`. It is now `any`.

**qubes-app-yubikey**

- With the default empty login password, `yk-auth` never read the password that PAM writes to its standard input, and `qvm-run -p` forwarded that input to the USB qube. Both `qvm-run` calls now read from `/dev/null`.

**qubes-app-thunderbird**

- `qubes-attachment-host` kept the staged attachment in `/tmp` when it was stopped with SIGTERM while the attachment was open in a disposable qube. It now exits normally on SIGTERM and removes the directory.

## How it was checked

| Evidence | What ran | What it shows |
|---|---|---|
| Three arms per fix | Each fix has a test that fails on the base, passes with the fix, and fails again with the fix reverted | The tests exercise the changed lines |
| Normal use | Three tests for unchanged behaviour (a trailing slash keeping the mount, a valid `qubes-issues` reference, a normal attachment run) | They pass on the base and on the patched tree |
| Upstream test file | The new tests run inside `tests/test_scripts.py` of `qubes-builderv2` | The other tests of that file were not run, because they clone from GitHub |
| Harnesses | `harnesses/` holds one test file for each of the other four repositories | The changed scripts run on copies with stand-ins for the outside world |
| Lint | `shellcheck` and `bash -n` on the changed shell scripts, `py_compile` on the changed Python files | No new `shellcheck` findings |

Everything ran on plain Linux with Python 3.12.3, bash 5.2 and `pytest` 7.4. The tests replace every outside command and the GitHub library with stand-ins, so nothing is killed, unmounted, installed or sent anywhere. Each commit has the author and committer `faycalbaklouti`, equal dates, no trailers, and `git diff --check` reports nothing.

To check it yourself, run this with clones of the five repositories in one directory:

```sh
REPOS_DIR=<directory> bash verify.sh
```

The script exits 2 on a setup error and otherwise ends with `ALL CHECKS PASSED`. `verification.log` is the log of the run behind these results.

## What was not tested

- Nothing ran on Qubes OS. No template was built, no `.deb` was built, and no container or Qubes executor ran.
- `yk-auth` ran directly, not through `pam_exec` in a dom0 login. That PAM passes the password on standard input comes from the `pam_exec` documentation, and we did not observe it here. We claim no security impact.
- The thunderbird test sends SIGTERM to the host itself. We did not check that Thunderbird stops the host that way.
- The `qubes-builderv2-github` tests replace the GitHub library, because the upstream tests need PyGithub, live repositories and tokens. That repository therefore has no test commit, and the harness is the only test.
- The `rpm-oxide` check reads the two Debian packaging files and does not build the package.

## Left out

The audit reported twelve items, and some of them repeat earlier work or are not worth changing. Here is what was dropped and why.

- Earlier submissions already cover the copy-out, `.changes`, publishing, signing, issue-author and webhook items of the two builder repositories.
- Two split-gpg items are not changed. The secret key import needs a design decision, because GnuPG 2.4.4 has no import option that ignores secret keys. The option list only misparses a key value that starts with a dash.
- Two rpm-oxide parser items are not changed, because the parser rejects unknown subpackets on purpose.
- Four builder items need a larger change or a decision first: the Build-Depends parser, dots in component names, the FIFO check in the container copy-out, and the labels for final ISOs.

While testing `umount-kill` we saw that `read -r -a` takes only the first line of the mount list, so only the deepest of several nested mounts is unmounted. This is a separate defect and is not fixed here.

<details><summary>Commits</summary>

`QubesOS/qubes-builderv2`

- `72e6c00ba260e77bb0fea8e5112180b151905a2d` template: kill the first process holding a mount open
- `743e0197d6ca1c2703add5216b808ff9ae84efe7` template: leave sibling mounts alone in umount-kill
- `3a4626f5a41849fe1038543839c7c9444a54d774` debian: keep the last entry of series.conf without a newline
- `e91405e157294b1a7dab7e113a21f79bcefcb59e` fetch: uncompress bzip2 files in download-file
- `875da0efc401913575260b1251916e990d36f593` tests: cover umount-kill, debian-quilt and download-file fixes

`QubesOS/qubes-builderv2-github`

- `fd02c8ef19757cb72319894b64bc72cbf8ae7afd` notify_issues: close only qubes-issues tickets
- `ab09bc871c66e27f01100a9b548214028d290017` github-command: pass --final to the ISO build

`QubesOS/qubes-rpm-oxide`

- `17b209659ff2aded414b80945f15f9ded6173f9f` Make qubes-rpm-oxide architecture-specific

`QubesOS/qubes-app-yubikey`

- `3765e106208968ae8c54f14ad14643e4a3ad4932` Do not pass the login password to the USB qube

`QubesOS/qubes-app-thunderbird`

- `33da50797bd077980542337dac0168ce269ca8af` Remove the attachment directory when the host is terminated

</details>

<details><summary>Models used</summary>

| Step | Model |
|---|---|
| Finding the bugs | Gemini 4 Carbon |
| Patches, tests, harnesses and this text | Claude Sonnet 5.5 |
| Review of the patches, two rounds | Gemini 4 Neon |

</details>

Written with AI assistance: Gemini 4 Carbon found the bugs, Claude Sonnet 5.5 wrote the patches, tests and this text, and Gemini 4 Neon reviewed them in two rounds, with no step checked by hand.

# Defensive fixes for installer and openQA tooling

The openQA trigger service accepted every PR comment, because its check could match zero characters. The update helpers for the test runs turned package signature checks off or pointed them at the wrong key. The installer tooling treated a missing file as verified. In one case it kept USB controllers hidden from dom0. It also skipped the `qubes` group for users made in the text installer. This bundle fixes these in five repositories with small patches.

None of this is a security issue for an installed Qubes OS system. It concerns CI services, test runs, ISO composes and the first boot. The impact is weaker checks and broken defaults, so each patch stays minimal.

## What changes

In `openqa-tests-qubesos`, the comment check now uses `re.fullmatch()` with a non-empty character set, so a comment with other characters gets HTTP 400. The dot stays allowed for `VERSION=4.3`. The Fedora and CentOS `update-test` repositories now check signatures, and the key import no longer depends on a package query that could never match. `update2_xen.pm` saves the key where its repository reads it. The testing repositories use https, and template downloads use `curl -f`. `split_logs.py` can no longer write outside its output directory, no longer crashes on a failed `setUpClass`, and knows April. `convert_junit.py` accepts a class name without a dot or with a quote.

In the Salt formula for virtual machines, the USB keyboard state now finds `rd.qubes.hide_all_usb` right after an opening quote. Before, dom0 kept hiding the USB controllers in that case. When `sys-usb` and `sys-net` are one qube, the USB state now passes only the USB controllers with no-strict-reset. It also includes the `sys-net` state, which its requisite needs.

In the Anaconda patch queue, a new patch makes every created user a member of `qubes`, and the first user a member of `wheel`. This holds in the GUI, the text installer and kickstart installs. In initial setup, the existing patch that checks for configured users now requires all requested users and groups to exist. A partly configured system then gets the missing ones.

In the installer repository, `rpm_verify` fails on a missing file and reads the output of rpm 4.14 and later. It works with `NO_SIGN=1` under `/bin/sh`, and finds its keys when run through the top-level symlink. The online compose kickstart files use https for `yum.qubes-os.org`.

## Commits

| Repository | Commit | Tree | Change |
|---|---|---|---|
| `openqa-tests-qubesos` | `452cce66497e` | `50cb3d5eadab` | Reject PR comments with unexpected characters |
| `openqa-tests-qubesos` | `d65241d90d6a` | `aa98301efa6f` | Verify update repository signatures in the update helpers |
| `openqa-tests-qubesos` | `e9983dfd9f82` | `68be4a78feda` | Keep JUnit log splitting inside its output directory |
| `openqa-tests-qubesos` | `7e961889e2d7` | `40ae6bc9cab1` | Add tests for the PR comment check and the log tools |
| `qubes-mgmt-salt-dom0-virtual-machines` | `48a3596db269` | `b86907ef1d57` | Unhide USB controllers when the option starts a quoted value |
| `qubes-mgmt-salt-dom0-virtual-machines` | `1bc371de6b23` | `130e650aaa5c` | Scope PCI no-strict-reset to USB controllers in sys-usb |
| `qubes-anaconda` | `84f7b470831a` | `fd549f7a3ada` | Add created users to the qubes group |
| `qubes-initial-setup` | `e188bd69a362` | `410ccb500c72` | Skip user creation only if all requested users exist |
| `qubes-installer-qubes-os` | `abaf997df650` | `c6a79910b0d7` | rpm_verify: fail on missing files and read new rpm output |
| `qubes-installer-qubes-os` | `2dfcbc70d2e7` | `cfeee156ce35` | Use https for the online compose repositories |

Base revisions and full hashes are in `trees.json`. The patch files are in `patches/`, one folder per repository, made with `git format-patch`. Every commit is by `faycalbaklouti` and has no `Co-authored-by` line. The `qubes-anaconda` and `qubes-initial-setup` commits carry patch files, as these repositories do for upstream changes.

## Not changed

The report that `split_logs.py` stamps Xen console lines with the wrong time zone is not a defect. xenconsoled writes them in local time, so the script is right and stays as it is. The clock check of the GUI date spoke is not copied to the text installer. That installer cannot set the date, so a hard stop there would leave no way out. The `After=` line that orders `sys-net` after itself is left alone. No ordering cycle was shown, and the default `sys-usb` has the same line. `update_templates.pm` still installs locally supplied test packages with `--nogpgcheck`, as their signing key is not known here. Further input checks in the trigger service, the result parser and the guest console handling of one GUI test stay as follow-ups.

<details><summary><strong>Testing and verification</strong></summary>

Every check ran on copies of the repositories at their `main` revision, with the commits applied. `verify.sh` runs a before and an after phase for each repository and ends with a list of checks that must give the expected result. Its output is `verification.log`.

The openQA files and the Salt states were rendered and run with stubs. The Python tools ran for real. The anaconda and initial-setup changes ran against stubs of the installer modules, because the upstream test suite needs `blivet`, which is not available here. The shell script ran under `/bin/sh` with a fake `rpm` that prints the old and the new output formats.

Each patch was applied to its base revision with `git apply`. For anaconda, the new patch applies on the tree built from patches 0001 to 0047 and gives the tested file.

Not tested: a real openQA run, a Salt run on a dom0, an ISO build, and an installation with the changed packages. The new users group code and the changed `rpm_verify` have not run on a real installer system.

</details>

<details><summary>openqa-tests-qubesos, before and after</summary>

```
[before] metacharacter comment is refused with 400                  defect present
[after] metacharacter comment is refused with 400                  no defect
[before] Fedora update-test repository has gpgcheck=1               defect present
[after] Fedora update-test repository has gpgcheck=1               no defect
[before] update2_xen.pm saves the key where the repository reads it defect present
[after] update2_xen.pm saves the key where the repository reads it no defect
[before] split_logs.py writes outside the output directory          defect present
[after] split_logs.py writes outside the output directory          no defect
[before] split_logs.py survives a failed setUpClass entry           defect present
[after] split_logs.py survives a failed setUpClass entry           no defect
```

</details>

<details><summary>Salt states, before and after</summary>

```
[before] usb-keyboard unhides when the option follows the opening quote defect present
[after] usb-keyboard unhides when the option follows the opening quote no defect
[before] sys-usb in sys-net includes qvm.sys-net for its requisite  defect present
[after] sys-usb in sys-net includes qvm.sys-net for its requisite  no defect
[before] sys-usb in sys-net passes the NIC with no-strict-reset     defect present
[after] sys-usb in sys-net passes the NIC with no-strict-reset     no defect
```

</details>

<details><summary>Installer, anaconda and initial-setup, before and after</summary>

```
[before] missing file makes rpm_verify fail                         defect present
[after] missing file makes rpm_verify fail                         no defect
[before] NO_SIGN=1 accepts an unsigned package under /bin/sh        defect present
[after] NO_SIGN=1 accepts an unsigned package under /bin/sh        no defect
[before] top-level rpm_verify symlink imports keys from outside the checkout defect present
[after] top-level rpm_verify symlink imports keys from outside the checkout no defect
[before] first user gets wheel and qubes                            defect present
[after] first user gets wheel and qubes                            no defect
[before] partly present users are not treated as configured         defect present
[after] partly present users are not treated as configured         no defect
```

</details>

<details><summary>Regression checks</summary>

```
[after] valid comment (VERSION=4.3 TEST MACHINE FLAVOR) is accepted ok
[after] unsigned package is refused                                ok
[after] package signed per old rpm output passes (pgp)             ok
[after] requested groups are kept                                  ok
[after] all present groups and users are treated as configured     ok
[after] usb-keyboard unhides in the middle of the line             ok
```

</details>

<details><summary>Unit tests and syntax checks</summary>

```
tests alone on the base sources: 10 failed, 2 passed
tests with the fixes: 12 passed
perl -c tests/update2_xen.pm: syntax OK
perl -c tests/update_templates.pm: syntax OK
shellcheck scripts/rpm_verify: ok
sh -n and bash -n scripts/rpm_verify: ok
```

</details>

<details id="models-used"><summary>Models used</summary>

Gemini 4 Carbon found the defects and reviewed the findings. Claude Sonnet 5.5 wrote the patches, the tests, the harnesses and this text.

</details>

Written with AI assistance: Claude Sonnet 5.5 wrote patches and text, Gemini 4 Carbon found the defects, and scripted checks ran, none by hand.
